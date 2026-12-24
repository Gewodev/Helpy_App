# Helpy Edge API (IA + Cascada de Códigos de Barras + Búsqueda)

Worker de Cloudflare (`helpy-photo`) desplegado en `https://helpy-photo.maxcerronbarrial.workers.dev` con presupuesto diario atómico (`DailyBudget` Durable Object) y rate-limit por IP (`CLIENT_RATE`).

## Endpoints activos

- `GET /health` — Estado, modelo (`gemini-3.5-flash-lite`), tamaño de catálogos (`225` alimentos / `124` ejercicios), cupo diario (`200`) y estado de conexiones (`supabaseConfigured`, `fatsecretConfigured`, `usdaConfigured`).
- `GET /barcode/:code?symbology=AUTO&region=PE` — Cascada industrial de 5 capas:
  - Normalización GTIN-13 + expansión UPC-E + validación dígito **GS1 Mod-10** + enrutamiento regional (`775` → `PE`).
  - **L1**: Cloudflare Edge Cache (`caches.default`, TTL 24 h).
  - **L2**: Supabase PostgreSQL (`rpc/resolve_barcode_l2`).
  - **L3**: Open Food Facts API v2 (`world` → `pe` → `es`) + validación **Atwater** (fibra 2 kcal/g).
  - **L4**: FatSecret Barcode API v3 (`region=PE&language=es`, caché máx. 24 h por ToS; requiere secrets).
  - **L5**: Miss → devuelve `actionRequired: "TRIGGER_LABEL_OCR"` (+ prefill opcional de UPCitemdb).
- `GET /foods/search?q=...&region=PE&limit=15` — Búsqueda unificada (catálogo curado local + sinónimos LatAm + Supabase L2 `search_foods_l2` + USDA FoodData Central si hay `USDA_FDC_API_KEY`).
- `POST /estimate` — Estima ingredientes desde foto de plato (JPEG/PNG ≤ 1,5 MB) usando exclusivamente IDs del catálogo Helpy.
- `POST /label` — Flywheel **Scan-to-Add OCR**: lee tablas nutricionales (incl. etiquetas `"por porción"` normalizadas a 100 g/ml) y devuelve semáforo Atwater.
- `POST /routine` — Importa rutinas desde foto o texto al catálogo de 124 ejercicios.

## Pruebas y despliegue

```powershell
node --check photo-api/worker.mjs; node --test photo-api/worker.test.mjs
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml
```

## Secretos opcionales (`wrangler secret put <NOMBRE> --config photo-api/wrangler.toml`)

- `GEMINI_API_KEY` *(activo en producción)*
- `FATSECRET_CLIENT_ID` y `FATSECRET_CLIENT_SECRET` *(activa capa L4 FatSecret v3)*
- `USDA_FDC_API_KEY` *(enriquece `/foods/search` con USDA FoodData Central CC0)*
- `UPCITEMDB_API_KEY` *(prefill de nombre/marca en L5 miss antes del OCR)*
