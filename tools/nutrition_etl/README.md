# Helpy Nutrition ETL & Composite Meal Generator

Pipeline local para alimentar el espejo PostgreSQL/Supabase (`supabase/migrations/20261219000001_nutrition_barcode_flywheel.sql`) con:

1. **Catálogo curado local (225 ingredientes TPCA/USDA)** → SQL idempotente con alias regionales (`palta/aguacate`, `choclo/elote`, `kion/jengibre`, etc.).
2. **Open Food Facts Parquet** (4.87M+ productos en Hugging Face) filtrado con DuckDB para PE/LatAm/ES/US + validación GS1 Mod-10 y Atwater (fibra 2 kcal/g).
3. **USDA FoodData Central** (CC0, CSV mensual Foundation + Branded).
4. **Generador paramétrico de platos compuestos peruanos** con factores de rendimiento FAO/Bognár (`Fit`, `Casero`, `Restaurante`).

## Comandos con `uv` o Python

```powershell
# Semilla SQL inmediata desde el catálogo curado de Helpy (sin descargas):
python tools/nutrition_etl/etl_master_nutrition.py --seed-local-catalog --out supabase/seed_catalog.sql

# Generar platos compuestos auditados:
python tools/nutrition_etl/composite_meal_generator.py --out tools/nutrition_etl/out/composite_meals.json

# Ingestar volcado Parquet oficial de Open Food Facts (requiere duckdb):
uv run --with duckdb python tools/nutrition_etl/etl_master_nutrition.py --off-parquet data/food.parquet --limit 250000 --out tools/nutrition_etl/out/off_pe.jsonl

# Ingestar USDA FoodData Central CSV (CC0):
uv run --with duckdb python tools/nutrition_etl/etl_master_nutrition.py --usda-dir data/fdc --limit 100000 --out tools/nutrition_etl/out/usda.jsonl
```
