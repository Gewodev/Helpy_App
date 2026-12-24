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

const {
  default: worker,
  DailyBudget,
  normalizeGtin13,
  mod10Valid,
  gs1RegionForBarcode,
  atwaterCheck,
} = await import('./worker.mjs');

const jpegBytes = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
const pngBytes = new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10, 0, 0]);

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

  let res = await worker.fetch(new Request('https://example.com/other', { method: 'POST' }), env);
  assert.equal(res.status, 404);
  assert.equal(res.headers.get('Cache-Control'), 'no-store');

  res = await worker.fetch(new Request('https://example.com/estimate', { method: 'GET' }), env);
  assert.equal(res.status, 405);

  res = await worker.fetch(
    new Request('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/webp' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 415);
  assert.deepEqual(await res.json(), { error: 'invalid_image' });

  res = await worker.fetch(
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    noKey,
  );
  assert.equal(res.status, 503);

  const okLimit = createEnv({ dailyLimit: '200' }).env;
  assert.equal(okLimit.DAILY_PHOTO_LIMIT, '200');

  const badQuota = createEnv({ dailyLimit: '501' }).env;
  res = await worker.fetch(
    new Request('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    badQuota,
  );
  assert.equal(res.status, 503);

  const rateLimited = createEnv({ rateAllowed: false }).env;
  res = await worker.fetch(
    new Request('https://example.com/estimate', {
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
        new Request('https://example.com/estimate', {
          method: 'POST',
          headers: { 'Content-Type': 'image/jpeg; charset=binary' },
          body: jpegBytes,
        }),
        env,
      );
      assert.equal(res.status, 200);
    }

    const blocked = await worker.fetch(
      new Request('https://example.com/estimate', {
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
      new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/estimate', {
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
    new Request('https://example.com/health', { method: 'GET' }),
    createEnv({ dailyLimit: '200' }).env,
  );
  assert.equal(healthRes.status, 200);
  const health = await healthRes.json();
  assert.equal(health.ok, true);
  assert.equal(health.model, 'gemini-3.5-flash-lite');
  assert.equal(health.dailyLimit, 200);
  assert.equal(health.exercisesSize, 124);
  assert.equal(health.configured, true);
  assert.ok(health.catalogSize >= 225);

  let capturedUrl = '';
  let capturedInit;
  let calls = 0;
  globalThis.fetch = async (url, init) => {
    calls++;
    capturedUrl = String(url);
    capturedInit = init;
    if (calls === 1) {
      return new Response('busy', { status: 503 });
    }
    if (calls === 2) {
      return new Response('rate', { status: 429 });
    }
    return Response.json({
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
  };
  const vertexEnv = createEnv({ apiKey: 'AQ.fakeKey', dailyLimit: '200' }).env;
  const res = await worker.fetch(
    new Request('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    vertexEnv,
  );
  assert.equal(res.status, 200);
  assert.equal(calls, 3);
  assert.equal(
    capturedUrl,
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-lite:generateContent',
  );
  const sentBody = JSON.parse(capturedInit.body);
  assert.equal(sentBody.contents[0].role, 'user');
  assert.equal(sentBody.generationConfig.thinkingConfig.thinkingBudget, 0);
  assert.equal(sentBody.generationConfig.responseSchema.type, 'OBJECT');
  assert.equal(sentBody.generationConfig.responseSchema.properties.ingredients.items.properties.id.enum, undefined);
  assert.equal(capturedInit.headers['x-goog-api-key'], 'AQ.fakeKey');
  const data = await res.json();
  assert.equal(data.ingredients.length, 1);
  assert.equal(data.ingredients[0].id, 'rice');
  assert.equal(data.ingredients[0].grams, 150);
  assert.equal(data.ingredients[0].confidence, 0.8);

  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  identified: true,
                  name: 'Pecho y triceps',
                  location: 'Gimnasio',
                  days: [1, 4],
                  exercises: [
                    { id: 'Barbell_Bench_Press_-_Medium_Grip', sets: 4, reps: 10, loadKg: 60 },
                    { id: 'Pushups', sets: 3, reps: 15, loadKg: 0 },
                  ],
                }),
              },
            ],
          },
        },
      ],
    });
  const routineRes = await worker.fetch(
    new Request('https://example.com/routine', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ text: 'Lunes y Jueves press banca 4x10 y flexiones 3x15', weightKg: 72 }),
    }),
    createEnv({ dailyLimit: '100' }).env,
  );
  assert.equal(routineRes.status, 200);
  const routineData = await routineRes.json();
  assert.equal(routineData.name, 'Pecho y triceps');
  assert.equal(routineData.location, 'Gimnasio');
  assert.deepEqual(routineData.days, [1, 4]);
  assert.equal(routineData.exercises.length, 2);
  assert.equal(routineData.exercises[0].id, 'Barbell_Bench_Press_-_Medium_Grip');
});

test('GTIN-13 normalization, GS1 Mod-10, region routing, and Atwater fiber check', () => {
  assert.equal(mod10Valid('7750243000109'), true);
  assert.equal(mod10Valid('7750243000100'), false);
  // UPC-A (12 digits) pads leading 0 to GTIN-13.
  assert.equal(normalizeGtin13('012345678905'), '0012345678905');
  // UPC-E expands to UPC-A then GTIN-13.
  assert.equal(normalizeGtin13('04252614', 'UPCE'), '0042100005264');
  assert.equal(gs1RegionForBarcode('7750243000109'), 'PE');
  assert.equal(gs1RegionForBarcode('7801234567895'), 'CL');
  assert.equal(gs1RegionForBarcode('7861234567893'), 'EC');

  // High-fiber bar: 4*10 + 4*(25-10) + 2*10 + 9*5 = 40+60+20+45 = 165 kcal
  assert.equal(atwaterCheck(165, 10, 25, 5, 10).ok, true);
  assert.equal(atwaterCheck(500, 10, 10, 5, 0).ok, false);
});

test('GET /barcode cascade resolves L2 Supabase, L3 OFF, L4 FatSecret, and L5 miss', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });

  // Invalid Mod-10 -> 422
  let res = await worker.fetch(
    new Request('https://example.com/barcode/7750243000100'),
    createEnv().env,
  );
  assert.equal(res.status, 422);

  // L2 Supabase hit
  globalThis.fetch = async (url) => {
    if (String(url).includes('/rpc/resolve_barcode_l2')) {
      return Response.json({
        gtin13: '7750243000109',
        canonical_name: 'Leche Gloria Evaporada',
        brand_name: 'Gloria',
        base_unit: 'ml',
        trust_tier: 'COMMUNITY_VERIFIED',
        per_100g: { energy_kcal: 134, protein_g: 6.8, carbs_g: 10, fat_g: 7.6 },
        servings: [],
      });
    }
    throw new Error('Unexpected fetch ' + url);
  };
  const l2Env = {
    ...createEnv().env,
    SUPABASE_URL: 'https://supa.example.com',
    SUPABASE_PUBLISHABLE_KEY: 'sb_pub_test',
  };
  res = await worker.fetch(new Request('https://example.com/barcode/7750243000109'), l2Env);
  assert.equal(res.status, 200);
  let body = await res.json();
  assert.equal(body.found, true);
  assert.equal(body.sourceLayer, 'L2_SUPABASE');
  assert.equal(body.region, 'PE');

  // L3 OFF hit when L2 returns null
  globalThis.fetch = async (url) => {
    if (String(url).includes('world.openfoodfacts.org')) {
      return Response.json({
        status: 1,
        product: {
          product_name_es: 'Avena integral',
          brands: 'Quaker',
          serving_size: '40 g',
          nutriments: {
            'energy-kcal_100g': 375,
            proteins_100g: 13,
            carbohydrates_100g: 66,
            fiber_100g: 9,
            fat_100g: 7,
            sodium_100g: 0.01,
          },
        },
      });
    }
    return new Response('not found', { status: 404 });
  };
  res = await worker.fetch(new Request('https://example.com/barcode/7750243000109'), createEnv().env);
  assert.equal(res.status, 200);
  body = await res.json();
  assert.equal(body.found, true);
  assert.equal(body.sourceLayer, 'L3_OFF_LIVE');
  assert.equal(body.per100g.sodiumMg, 10);
  assert.equal(body.atwaterOk, true);

  // L4 FatSecret hit when OFF misses
  globalThis.fetch = async (url) => {
    const s = String(url);
    if (s.includes('oauth.fatsecret.com')) {
      return Response.json({ access_token: 'fs_tok', expires_in: 3600 });
    }
    if (s.includes('platform.fatsecret.com')) {
      assert.ok(s.includes('region=PE'));
      assert.ok(s.includes('language=es'));
      return Response.json({
        food: {
          food_name: 'Galleta Soda',
          brand_name: 'Field',
          servings: {
            serving: {
              metric_serving_amount: '25',
              metric_serving_unit: 'g',
              serving_description: '1 paquete',
              calories: '110',
              protein: '2.5',
              carbohydrate: '18',
              fat: '3',
            },
          },
        },
      });
    }
    return new Response('not found', { status: 404 });
  };
  const fsEnv = {
    ...createEnv().env,
    FATSECRET_CLIENT_ID: 'id',
    FATSECRET_CLIENT_SECRET: 'sec',
  };
  res = await worker.fetch(new Request('https://example.com/barcode/7750243000109'), fsEnv);
  assert.equal(res.status, 200);
  body = await res.json();
  assert.equal(body.found, true);
  assert.equal(body.sourceLayer, 'L4_FATSECRET_V3');
  assert.equal(body.per100g.energyKcal, 440);

  // L5 miss triggers Scan-to-Add OCR
  globalThis.fetch = async () => new Response('not found', { status: 404 });
  res = await worker.fetch(new Request('https://example.com/barcode/7750243000109'), createEnv().env);
  assert.equal(res.status, 200);
  body = await res.json();
  assert.equal(body.found, false);
  assert.equal(body.sourceLayer, 'L5_MISS');
  assert.equal(body.actionRequired, 'TRIGGER_LABEL_OCR');
});

test('POST /label normalizes per-serving values to 100g and GET /foods/search resolves LATAM synonyms', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });

  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  identified: true,
                  name: 'Yogurt griego',
                  brand: 'Gloria',
                  basis: 'serving',
                  servingSize: 125,
                  servingUnit: 'g',
                  energyKcal: 100,
                  proteinG: 10,
                  carbsG: 6,
                  fiberG: 0,
                  fatG: 4,
                  sodiumMg: 50,
                }),
              },
            ],
          },
        },
      ],
    });

  const labelRes = await worker.fetch(
    new Request('https://example.com/label', {
      method: 'POST',
      headers: {
        'Content-Type': 'image/jpeg',
        'X-Helpy-GTIN13': '7750243000109',
      },
      body: jpegBytes,
    }),
    createEnv().env,
  );
  assert.equal(labelRes.status, 200);
  const label = await labelRes.json();
  assert.equal(label.sourceLayer, 'L5_GEMINI_OCR');
  assert.equal(label.gtin13, '7750243000109');
  assert.equal(label.per100g.energyKcal, 80);
  assert.equal(label.per100g.proteinG, 8);
  assert.equal(label.atwaterOk, true);

  const searchRes = await worker.fetch(
    new Request('https://example.com/foods/search?q=aguacate&region=PE'),
    createEnv().env,
  );
  assert.equal(searchRes.status, 200);
  const search = await searchRes.json();
  assert.ok(search.results.some((r) => r.id === 'avocado' || r.name.toLowerCase().includes('palta')));
});
