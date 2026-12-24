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
      headers: { 'Content-Type': 'image/jpeg', 'Content-Length': '3000001' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 413);
  assert.deepEqual(await res.json(), { error: 'image_too_large' });

  // Stream larger than 3 MB without Content-Length header.
  const oversizedStream = new ReadableStream({
    start(controller) {
      controller.enqueue(new Uint8Array(1_600_000));
      controller.enqueue(new Uint8Array(1_500_000));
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

  const badQuota = createEnv({ dailyLimit: '1001' }).env;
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
    servingCount: 1,
    servingUnit: 'porcion',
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

test('keeps the rest of the meal when an ingredient is unknown and only offers known foods', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });
  let sent;
  const answer = (ingredients) => {
    globalThis.fetch = async (_url, init) => {
      sent = JSON.parse(init.body);
      const text = JSON.stringify({ identified: true, name: 'Almuerzo', ingredients });
      return Response.json({ candidates: [{ content: { parts: [{ text }] } }] });
    };
  };
  const estimate = (query, init = {}) =>
    worker.fetch(
      internalRequest(`https://example.com/estimate${query}`, {
        method: 'POST',
        headers: { 'Content-Type': 'image/jpeg' },
        body: jpegBytes,
        ...init,
      }),
      createEnv().env,
    );
  const systemText = () => sent.systemInstruction.parts[0].text;
  const catalog = JSON.parse(
    fs.readFileSync(new URL('../HelpyFlutter/assets/nutrition_catalog.json', import.meta.url), 'utf8'),
  );
  const offeredIds = () =>
    new Set([...systemText().split('CATÁLOGO VERIFICADO')[1].matchAll(/([a-z0-9_]+) \(/g)].map((m) => m[1]));

  // App nueva: lo desconocido vuelve con nombre y gramos.
  answer([
    { id: 'rice', name: 'Arroz', grams: 150, confidence: 0.9 },
    { id: '', name: 'Flor de loto', grams: 40, confidence: 0.6 },
    { id: 'aceite_vegetal', name: 'Aceite', grams: 10, confidence: 0.5 },
    { id: 'chicken', name: 'Pollo', grams: -3, confidence: 0.9 },
  ]);
  let res = await estimate('?catalog=2');
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), {
    name: 'Almuerzo',
    servingCount: 1,
    servingUnit: 'porcion',
    ingredients: [
      { id: 'rice', grams: 150, confidence: 0.9 },
      { id: 'aceite_vegetal', grams: 10, confidence: 0.5 },
    ],
    unresolved: [{ name: 'Flor de loto', grams: 40 }],
  });
  const current = offeredIds();
  for (const { id, same, serving } of catalog) {
    assert.equal(current.has(id), !same && serving !== 'porción', id);
  }

  // App anterior: solo alimentos que ya conoce.
  res = await estimate('');
  assert.equal(res.status, 200);
  assert.deepEqual((await res.json()).ingredients, [{ id: 'rice', grams: 150, confidence: 0.9 }]);
  const legacy = offeredIds();
  for (const { id, v, serving } of catalog) {
    assert.equal(legacy.has(id), v !== 2 && serving !== 'porción', id);
  }

  // Descripción escrita en lugar de foto.
  res = await estimate('?catalog=2', {
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ text: 'arroz con flor de loto' }),
  });
  assert.equal(res.status, 200);
  assert.match(sent.contents[0].parts[1].text, /flor de loto/);
  res = await estimate('?catalog=2', {
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ text: '' }),
  });
  assert.equal(res.status, 400);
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

test('cascades Gemini model on 404/429 and serves barcode/search/label/routine routes', async (t) => {
  const originalFetch = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = originalFetch;
  });

  // 1. Model cascade: first model returns 404, second returns valid food JSON.
  const calledUrls = [];
  globalThis.fetch = async (url) => {
    calledUrls.push(String(url));
    if (calledUrls.length === 1) return new Response('not found', { status: 404 });
    return Response.json({
      candidates: [{
        content: {
          parts: [{
            text: JSON.stringify({
              identified: true,
              name: 'Ceviche',
              ingredients: [{ id: 'white_fish', grams: 160, confidence: 0.9 }],
            }),
          }],
        },
      }],
    });
  };
  const { env } = createEnv({ dailyLimit: '300' });
  let res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 200);
  assert.ok(calledUrls.length >= 2);
  assert.equal((await res.json()).name, 'Ceviche');

  // 2. /foods/search resolves local catalog with LATAM synonyms.
  res = await worker.fetch(
    internalRequest('https://example.com/foods/search?q=aguacate', { method: 'GET' }),
    env,
  );
  assert.equal(res.status, 200);
  const searchBody = await res.json();
  assert.ok(searchBody.results.length >= 1);

  // 3. /barcode validates Mod-10 and rejects invalid check digit.
  res = await worker.fetch(
    internalRequest('https://example.com/barcode/7751271021970', { method: 'GET' }),
    env,
  );
  assert.equal(res.status, 422);

  // 4. /label normalizes per-serving values to 100 g.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [{
        content: {
          parts: [{
            text: JSON.stringify({
              identified: true,
              name: 'Yogurt natural',
              basis: 'serving',
              servingSize: 200,
              servingUnit: 'g',
              energyKcal: 120,
              proteinG: 10,
              carbsG: 12,
              fatG: 4,
            }),
          }],
        },
      }],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/label', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 200);
  const label = await res.json();
  assert.equal(label.per100g.energyKcal, 60);
  assert.equal(label.per100g.proteinG, 5);
  assert.equal(label.atwaterOk, true);

  // 5. /routine accepts text JSON and maps known exercise IDs.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [{
        content: {
          parts: [{
            text: JSON.stringify({
              identified: true,
              name: 'Fuerza en casa',
              location: 'En casa',
              days: [1, 3, 5],
              exercises: [{ id: 'Pushups', sets: 3, reps: 12, loadKg: 0 }],
            }),
          }],
        },
      }],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/routine', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ text: 'flexiones 3x12 lunes miercoles viernes' }),
    }),
    env,
  );
  assert.equal(res.status, 200);
  const routine = await res.json();
  assert.equal(routine.location, 'En casa');
  assert.deepEqual(routine.days, [1, 3, 5]);
  assert.equal(routine.exercises[0].id, 'Pushups');

  // 6. Fuzzy catalog ID snapping resolves minor VLM typos deterministically.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [{
        content: {
          parts: [{
            text: JSON.stringify({
              identified: true,
              name: 'Plato con pechuga y arroz',
              ingredients: [
                { id: 'pechuga_pollo', grams: 150, confidence: 0.9 },
                { id: 'arroz_blanco_cocid', grams: 120, confidence: 0.85 },
              ],
            }),
          }],
        },
      }],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 200);
  const snapped = await res.json();
  assert.equal(snapped.ingredients.length, 2);
  assert.ok(snapped.ingredients.some((i) => i.id === 'chicken' || i.id === 'turkey_breast'));

  // 7. OPTIONS CORS preflight succeeds with Access-Control headers.
  res = await worker.fetch(
    new Request('https://example.com/estimate', { method: 'OPTIONS' }),
    env,
  );
  assert.equal(res.status, 204);
  assert.equal(res.headers.get('Access-Control-Allow-Origin'), '*');

  // 8. Partial-ingredient resilience drops isolated unknown garnishes while keeping valid foods.
  globalThis.fetch = async () =>
    Response.json({
      candidates: [{
        content: {
          parts: [{
            text: JSON.stringify({
              identified: true,
              name: 'Pollo con guarnición',
              ingredients: [
                { id: 'chicken', grams: 160, confidence: 0.9 },
                { id: 'zzz_unknown_garnish_xyz', grams: 10, confidence: 0.4 },
              ],
            }),
          }],
        },
      }],
    });
  res = await worker.fetch(
    internalRequest('https://example.com/estimate', {
      method: 'POST',
      headers: { 'Content-Type': 'image/jpeg' },
      body: jpegBytes,
    }),
    env,
  );
  assert.equal(res.status, 200);
  const resilient = await res.json();
  assert.deepEqual(resilient.ingredients, [
    { id: 'chicken', grams: 160, confidence: 0.9 },
  ]);

  // 9. L2 Supabase verified_barcodes table lookup normalizes barcode response.
  const l2Env = {
    ...env,
    SUPABASE_URL: 'https://supa.example.co',
    SUPABASE_PUBLISHABLE_KEY: 'sb_publishable_test',
  };
  globalThis.fetch = async (url) => {
    const u = String(url);
    if (u.includes('/rest/v1/verified_barcodes?')) {
      return Response.json([
        {
          gtin13: '7750243043182',
          name: 'Leche entera Gloria',
          brand: 'Gloria',
          serving: '100 ml',
          calories: 61,
          protein: 3.1,
          carbs: 4.8,
          fat: 3.3,
          source: 'Comunidad verificada',
        },
      ]);
    }
    return new Response('not found', { status: 404 });
  };
  res = await worker.fetch(
    new Request('https://example.com/barcode/7750243043182', { method: 'GET' }),
    l2Env,
  );
  assert.equal(res.status, 200);
  const l2Body = await res.json();
  assert.equal(l2Body.sourceLayer, 'L2_SUPABASE');
  assert.equal(l2Body.productName, 'Leche entera Gloria');
  assert.equal(l2Body.baseUnit, 'ml');
  assert.equal(l2Body.atwaterOk, true);

  // 10. L3.5 USDA FoodData Central Branded Foods lookup matches exact GTIN when API key is configured.
  const usdaEnv = {
    ...env,
    USDA_FDC_API_KEY: 'test-usda-key',
  };
  globalThis.fetch = async (url) => {
    const u = String(url);
    if (u.includes('api.nal.usda.gov/fdc/v1/foods/search')) {
      return Response.json({
        foods: [
          {
            gtinUpc: '7750243043182',
            description: 'Yogurt Griego Natural',
            brandOwner: 'Helpy Dairy',
            servingSize: 100,
            servingSizeUnit: 'g',
            foodNutrients: [
              { nutrientId: 1008, value: 97 },
              { nutrientId: 1003, value: 9 },
              { nutrientId: 1005, value: 4 },
              { nutrientId: 1004, value: 5 },
            ],
          },
        ],
      });
    }
    return Response.json({ status: 0 });
  };
  res = await worker.fetch(
    new Request('https://example.com/barcode/7750243043182', { method: 'GET' }),
    usdaEnv,
  );
  assert.equal(res.status, 200);
  const usdaBody = await res.json();
  assert.equal(usdaBody.sourceLayer, 'L35_USDA_BRANDED');
  assert.equal(usdaBody.productName, 'Yogurt Griego Natural');
  assert.equal(usdaBody.per100g.energyKcal, 97);
  assert.equal(usdaBody.atwaterOk, true);
});

test('POST /plan synthesizes personalized plan with deterministic guardrails and fallback', async () => {
  const { env } = createEnv({ apiKey: '' });
  const payload = {
    sex: 'M',
    age: 22,
    heightCm: 175,
    weightKg: 74,
    targetWeightKg: 68,
    weeklyRateKg: 0.5,
    mainGoal: 'Bajar grasa corporal',
    activityLevel: 'Activo moderado',
    weeklyDays: 4,
    dietType: 'alta_proteina',
    obstacles: ['Falta de tiempo'],
    secondaryGoals: ['Más energía'],
    allergies: [],
    bmr: 1720,
    tdee: 2660,
    targetCalories: 2110,
    proteinG: 148,
    carbsG: 230,
    fatG: 66,
  };
  let res = await worker.fetch(
    internalRequest('https://example.com/plan', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    }),
    env,
  );
  assert.equal(res.status, 200);
  const det = await res.json();
  assert.equal(det.source, 'helpy_deterministic');
  assert.equal(det.keyTips.length, 3);
  assert.equal(det.calories, 2110);
  assert.ok(det.proteinG >= Math.round(74 * 1.2));

  // With Gemini returning wildly unsafe numbers, guardrails clamp to ±8% and safe floor.
  const aiEnv = createEnv({ apiKey: 'test-fake-key' }).env;
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () =>
    Response.json({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  headline: 'Plan sostenible de corte',
                  summary: 'Helpy ajustó tu meta para proteger músculo y energía.',
                  keyTips: ['Tip 1', 'Tip 2', 'Tip 3'],
                  rhythmNote: 'Ritmo ~0.5 kg/sem.',
                  nutritionFocus: 'Alta proteína.',
                  trainingFocus: 'Torso/Pierna 4 días.',
                  adjustedCalories: 800,
                  adjustedProtein: 40,
                  adjustedCarbs: 90,
                  adjustedFat: 25,
                }),
              },
            ],
          },
        },
      ],
    });
  try {
    res = await worker.fetch(
      internalRequest('https://example.com/plan', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      }),
      aiEnv,
    );
    assert.equal(res.status, 200);
    const ai = await res.json();
    assert.equal(ai.source, 'helpy_ai');
    assert.ok(ai.calories >= Math.round(2110 * 0.92), `calories clamped: ${ai.calories}`);
    assert.ok(ai.proteinG >= Math.round(148 * 0.92), `protein clamped: ${ai.proteinG}`);
  } finally {
    globalThis.fetch = originalFetch;
  }
});
