import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import fs from 'node:fs';

registerHooks({
  resolve(specifier, context, nextResolve) {
    if (specifier === 'cloudflare:workers') {
      return { url: 'cloudflare-workers-mock://index.mjs', shortCircuit: true };
    }
    return nextResolve(specifier, context);
  },
  load(url, context, nextLoad) {
    if (url === 'cloudflare-workers-mock://index.mjs') {
      return {
        format: 'module',
        source: 'export class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }',
        shortCircuit: true,
      };
    }
    if (url.endsWith('.json')) {
      const text = fs.readFileSync(new URL(url), 'utf8');
      return {
        format: 'module',
        source: `export default ${text};`,
        shortCircuit: true,
      };
    }
    return nextLoad(url, context);
  },
});

const { default: worker, DailyBudget } = await import('./worker.mjs');

const jpegBytes = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
const pngBytes = new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10, 0, 0]);

const internalToken = 'test-credential-long-enough-for-local-tests';

function internalRequest(url, init = {}) {
  const headers = new Headers(init.headers);
  headers.set('Authorization', `Bearer ${internalToken}`);
  return new Request(url, { ...init, headers });
}

test('rejects anonymous photos and stops after the configured 100 requests', async () => {
  const { env, budgetStore } = createEnv({ dailyLimit: '100' });
  const response = await worker.fetch(new Request('https://example.com/estimate', {
    method: 'POST', headers: { 'Content-Type': 'image/jpeg' }, body: jpegBytes,
  }), env);
  assert.equal(response.status, 401);
  assert.equal(budgetStore.size, 0);

  const budget = env.DAILY_BUDGET.getByName('photo-requests');
  for (let index = 0; index < 100; index++) assert.equal(await budget.take(100), true);
  assert.equal(await budget.take(100), false);
});

function createEnv({
  apiKey = 'test-fake-key',
  dailyLimit = '12',
  rateAllowed = true,
} = {}) {
  const store = new Map();
  const ctx = {
    storage: {
      async transaction(fn) {
        const txn = {
          get: async (key) => store.get(key),
          put: async (key, val) => {
            store.set(key, val);
          },
        };
        return fn(txn);
      },
    },
  };
  const budget = new DailyBudget(ctx, {});
  return {
    env: {
      GEMINI_API_KEY: apiKey,
      INTERNAL_PHOTO_TOKEN: internalToken,
      DAILY_PHOTO_LIMIT: dailyLimit,
      CLIENT_RATE: {
        limit: async () => ({ success: rateAllowed }),
      },
      DAILY_BUDGET: {
        getByName: () => budget,
      },
    },
    budgetStore: store,
  };
}

test('rejects invalid path, method, media type, magic bytes, and payload limits', async () => {
  const { env } = createEnv();

  let res = await worker.fetch(internalRequest('https://example.com/other', { method: 'POST' }), env);
  assert.equal(res.status, 404);
  assert.equal(res.headers.get('Cache-Control'), 'no-store');

  res = await worker.fetch(internalRequest('https://example.com/estimate', { method: 'GET' }), env);
  assert.equal(res.status, 405);

  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/webp' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 415);
  assert.deepEqual(await res.json(), { error: 'invalid_image' });

  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg', 'Content-Length': '1500001' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 413);
  assert.deepEqual(await res.json(), { error: 'image_too_large' });

  // Stream larger than 1.5 MB without Content-Length header.
  const oversizedStream = new ReadableStream({
    start(controller) {
      controller.enqueue(new Uint8Array(900_000));
      controller.enqueue(new Uint8Array(700_000));
      controller.close();
    },
  });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: oversizedStream,
      duplex: 'half',
    }),
    env,
  );
  assert.equal(res.status, 413);

  // Invalid magic bytes for declared MIME.
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/png' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 415);
  assert.deepEqual(await res.json(), { error: 'invalid_image' });
});

test('returns 503 when key or quota config is missing/invalid and 429 on CLIENT_RATE limit', async () => {
  const noKey = createEnv({ apiKey: '' }).env;
  let res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    noKey,
  );
  assert.equal(res.status, 503);

  const badQuota = createEnv({ dailyLimit: '101' }).env;
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    badQuota,
  );
  assert.equal(res.status, 503);

  const rateLimited = createEnv({ rateAllowed: false }).env;
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    rateLimited,
  );
  assert.equal(res.status, 429);
  assert.deepEqual(await res.json(), { error: 'rate_limited' });
});

test('DailyBudget enforces daily quota atomically and resets on new UTC date', async () => {
  const { env, budgetStore } = createEnv({ dailyLimit: '2' });
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  identified: true,
                  name: 'Arroz con pollo',
                  ingredients: [{ id: 'rice', grams: 150, confidence: 0.9 }],
                }),
              },
            ],
          },
        },
      ],
    });

  try {
    for (let i = 0; i < 2; i++) {
      const res = await worker.fetch(
        internalRequest('https://example.com/estimate', {
          method: 'POST',
          headers: { 'Content-Type': 'image/jpeg; charset=binary' },
          body: jpegBytes,
        }),
        env,
      );
      assert.equal(res.status, 200);
    }

    const blocked = await worker.fetch(
      internalRequest('https://example.com/estimate', {
        method: 'POST',
        headers: { 'Content-Type': 'image/png' },
        body: pngBytes,
      }),
      env,
    );
    assert.equal(blocked.status, 429);
    assert.deepEqual(await blocked.json(), { error: 'daily_limit' });

    // Simulate previous UTC day usage: counter should reset for today.
    budgetStore.set('usage', { date: '2020-01-01', count: 2 });
    const nextDay = await worker.fetch(
      internalRequest('https://example.com/estimate', {
        method: 'POST',
        headers: { 'Content-Type': 'image/png' },
        body: pngBytes,
      }),
      env,
    );
    assert.equal(nextDay.status, 200);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test('sanitizes valid Gemini output and maps invalid/malformed/provider errors safely', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });

  // 1. Valid output with extra properties stripped.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              { thought: true, text: 'reasoning...' },
              {
                text: JSON.stringify({
                  identified: true,
                  name: '  Pollo con arroz  ',
                  extraField: 'should-drop',
                  ingredients: [
                    { id: 'chicken', grams: 160, confidence: 0.92, extra: 1 },
                    { id: 'rice', grams: 140, confidence: 0.88 },
                  ],
                }),
              },
            ],
          },
        },
      ],
    });
  let res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), {
    name: 'Pollo con arroz',
    ingredients: [
      { id: 'chicken', grams: 160, confidence: 0.92 },
      { id: 'rice', grams: 140, confidence: 0.88 },
    ],
  });

  // 2. Malformed JSON text from model -> 422 (not 502).
  globalThis.fetch = async () =>
    Response.json({
      candidates: [{ content: { parts: [{ text: '{not-valid-json' }] } }],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 422);
  assert.deepEqual(await res.json(), { error: 'unidentified_food' });

  // 3. Unknown catalog id or total > 1500g -> 422.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  identified: true,
                  name: 'Plato',
                  ingredients: [{ id: 'unknown_id', grams: 100, confidence: 0.9 }],
                }),
              },
            ],
          },
        },
      ],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 422);

  // 4. Provider 429 -> 429 provider_rate_limit; provider 500 -> 502 unavailable.
  globalThis.fetch = async () => new Response('quota', { status: 429 });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 429);
  assert.deepEqual(await res.json(), { error: 'provider_rate_limit' });

  globalThis.fetch = async () => new Response('down', { status: 500 });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 502);
  assert.deepEqual(await res.json(), { error: 'unavailable' });
});

test('exposes GET /health status without secrets and merges duplicate catalog ingredients', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });

  const healthRes = await worker.fetch(
    internalRequest('https://example.com/health', { method: 'GET' }),
    createEnv().env,
  );
  assert.equal(healthRes.status, 200);
  const health = await healthRes.json();
  assert.equal(health.ok, true);
  assert.equal(health.model, 'gemini-3.5-flash-lite');
  assert.equal(health.configured, true);
  assert.ok(health.catalogSize >= 60);

  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  identified: true,
                  name: 'Bowl mixto',
                  ingredients: [
                    { id: 'rice', grams: 100, confidence: 0.9 },
                    { id: 'rice', grams: 50, confidence: 0.6 },
                  ],
                }),
              },
            ],
          },
        },
      ],
    });
  const res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.ingredients.length, 1);
  assert.equal(data.ingredients[0].id, 'rice');
  assert.equal(data.ingredients[0].grams, 150);
  assert.equal(data.ingredients[0].confidence, 0.8);
});
