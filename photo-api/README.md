# Worker de estimación, búsqueda y códigos (`helpy-photo`)

Cloudflare Worker que respalda a Helpy sin exponer API keys en el cliente móvil o web:

- **`POST /estimate`**: recibe JPEG o PNG (`≤ 1,5 MB`), consulta Gemini (`3.5 Flash-Lite` con fallback en cascada) usando el catálogo oficial de **436 alimentos** (TPCA Perú / USDA) con fuzzy snapping por trigramas y tolerancia ante guarniciones aisladas no reconocidas. El cliente calcula calorías y macros deterministas.
- **`POST /label`**: OCR estructurado de tablas nutricionales con normalización a `100 g / 100 ml` y validación Atwater.
- **`POST /routine`**: mapeo de rutinas en texto o imagen sobre **166 ejercicios** verificados.
- **`GET /barcode/:code`**: validación GS1 Mod-10 y cascada `L1 Edge Cache → L2 Supabase (verified_barcodes / RPC) → L3 Open Food Facts → L3.5 USDA Branded (GTIN) → L4 FatSecret v3 → L5 OCR / prefill`.
- **`GET /foods/search?q=...`**: búsqueda en catálogo local (`436` ítems + sinónimos LATAM), Supabase L2 y USDA FoodData Central.
- **`GET /health`**: estado público sin secretos (`model`, `catalogSize`, `exercisesSize`, `dailyLimit`, integraciones activas).
- **CORS**: respuestas `GET`/`POST`/`OPTIONS` habilitadas para la app web en GitHub Pages.

## Verificación y despliegue

```powershell
node --check photo-api/worker.mjs
node --test photo-api/worker.test.mjs
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml --dry-run
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml
```

## Secretos y variables

Configura los secretos fuera del repositorio:

```powershell
pnpm dlx wrangler@4.173.1 secret put GEMINI_API_KEY --config photo-api/wrangler.toml
pnpm dlx wrangler@4.173.1 secret put USDA_FDC_API_KEY --config photo-api/wrangler.toml
```

Variables opcionales en Wrangler: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `FATSECRET_CLIENT_ID`, `FATSECRET_CLIENT_SECRET`, `INTERNAL_PHOTO_TOKEN` (`≥ 32` caracteres), `UPCITEMDB_API_KEY`.

La cuota diaria configurada en `wrangler.toml` es **`DAILY_PHOTO_LIMIT = "300"`** (UTC, contador atómico `DailyBudget` Durable Object) con límite por IP (`CLIENT_RATE`: 15 req/min). La cuota efectiva depende de tu cuenta de Gemini API. [Límites de Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)
