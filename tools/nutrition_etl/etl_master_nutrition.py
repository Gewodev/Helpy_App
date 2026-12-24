#!/usr/bin/env python3
"""Master Nutrition ETL: Helpy Catalog + Open Food Facts Parquet + USDA FDC (CC0).

Outputs normalized SQL upserts matching:
  supabase/migrations/20261219000001_nutrition_barcode_flywheel.sql

Usage:
  # Seed the 225 local Helpy/TPCA/USDA items right away (zero downloads):
  python tools/nutrition_etl/etl_master_nutrition.py --seed-local-catalog --out supabase/seed_catalog.sql

  # Ingest Open Food Facts Parquet (~7.78 GB from Hugging Face) via DuckDB:
  python tools/nutrition_etl/etl_master_nutrition.py --off-parquet data/food.parquet --limit 250000 --out out/off_pe.jsonl

  # Ingest USDA FoodData Central CSV directory (CC0):
  python tools/nutrition_etl/etl_master_nutrition.py --usda-dir data/fdc --limit 100000 --out out/usda.jsonl
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any, Optional

LATAM_SYNONYMS: dict[str, list[str]] = {
    "palta": ["aguacate", "avocado", "palta fuerte", "palta hass"],
    "choclo": ["maiz tierno", "elote", "mazorca", "choclo serrano"],
    "kion": ["jengibre", "ginger"],
    "culantro": ["cilantro", "coriander"],
    "camote": ["batata", "boniato", "sweet potato", "camote amarillo"],
    "papa": ["patata"],
    "quinua": ["quinoa", "quinua blanca", "quinua roja", "quinua negra"],
    "frejol": ["frijol", "poroto", "habichuela", "frejol canario"],
    "chicharron": ["cerdo frito", "chancho frito"],
    "pollo a la brasa": ["pollo rostizado peruano", "cuarto de pollo a la brasa"],
}

GS1_COUNTRY_MAP = {
    "775": "PE",
    "777": "BO",
    "778": "AR",
    "779": "AR",
    "780": "CL",
    "784": "PY",
    "786": "EC",
    "770": "CO",
    "771": "CO",
    "750": "MX",
    "840": "ES",
    "841": "ES",
    "842": "ES",
    "843": "ES",
}


def mod10_valid(digits: str) -> bool:
    if not digits.isdigit() or len(digits) not in (8, 12, 13, 14):
        return False
    body, check = digits[:-1], int(digits[-1])
    total = sum(int(d) * (3 if i % 2 == 0 else 1) for i, d in enumerate(reversed(body)))
    return ((10 - (total % 10)) % 10) == check


def expand_upce_to_upca(upce: str) -> Optional[str]:
    if len(upce) != 8 or not upce.isdigit() or upce[0] not in ("0", "1"):
        return None
    n, d1, d2, d3, d4, d5, d6, c = upce
    if d6 in "012":
        upca = f"{n}{d1}{d2}{d6}0000{d3}{d4}{d5}{c}"
    elif d6 == "3":
        upca = f"{n}{d1}{d2}{d3}00000{d4}{d5}{c}"
    elif d6 == "4":
        upca = f"{n}{d1}{d2}{d3}{d4}00000{d5}{c}"
    else:
        upca = f"{n}{d1}{d2}{d3}{d4}{d5}0000{d6}{c}"
    return upca if mod10_valid(upca) else None


def normalize_gtin13(raw_code: str, symbology: str = "AUTO") -> Optional[str]:
    clean = re.sub(r"\D", "", str(raw_code or ""))
    if not clean:
        return None
    if len(clean) == 14 and clean.startswith("0") and mod10_valid(clean[1:]):
        return clean[1:]
    if len(clean) == 13 and mod10_valid(clean):
        return clean
    if len(clean) == 12 and mod10_valid(clean):
        return "0" + clean
    if len(clean) == 8:
        if symbology.upper() == "UPCE":
            upca = expand_upce_to_upca(clean)
            return ("0" + upca) if upca else None
        if mod10_valid(clean):
            return "00000" + clean
        upca = expand_upce_to_upca(clean)
        if upca:
            return "0" + upca
    return None


def gs1_country_code(gtin13: str, fallback: str = "PE") -> str:
    return GS1_COUNTRY_MAP.get(gtin13[:3], fallback)


def atwater_ok(
    kcal: Optional[float],
    p: Optional[float],
    c: Optional[float],
    f: Optional[float],
    fiber: float = 0.0,
) -> bool:
    if any(x is None for x in (kcal, p, c, f)):
        return False
    e, prot, carb, fat = float(kcal), float(p), float(c), float(f)  # type: ignore[arg-type]
    if any(x < 0 for x in (e, prot, carb, fat)) or e > 950 or prot > 100 or carb > 100 or fat > 100:
        return False
    fib = max(0.0, float(fiber or 0.0))
    net_carbs = max(0.0, carb - fib)
    est = 4.0 * prot + 4.0 * net_carbs + 2.0 * fib + 9.0 * fat
    if e < 25 and est < 35:
        return True
    return abs(e - est) / max(e, 1.0) <= 0.25


def sql_str(value: Optional[str]) -> str:
    if value is None:
        return "null"
    escaped = value.replace("'", "''")
    return f"'{escaped}'"


def generate_local_catalog_sql(catalog_path: Path, out_path: Path) -> int:
    rows: list[dict[str, Any]] = json.loads(catalog_path.read_text(encoding="utf-8"))
    lines = [
        "-- Auto-generated seed from HelpyFlutter/assets/nutrition_catalog.json",
        "-- Strictly normalized per 100 g. Idempotent via (source_system, source_external_id).",
        "begin;",
    ]
    count = 0
    for item in rows:
        item_id = str(item["id"]).strip()
        name = str(item["name"]).strip()
        kcal = float(item["calories"])
        prot = float(item["protein"])
        carb = float(item["carbs"])
        fat = float(item["fat"])
        aliases = set(str(a).strip() for a in item.get("aliases", []) if str(a).strip())
        lower_all = " ".join([name.lower(), *[a.lower() for a in aliases]])
        for base, syns in LATAM_SYNONYMS.items():
            if base in lower_all:
                aliases.update(syns)

        lines.append(
            "insert into public.foods ("
            "canonical_name, food_type, food_form, base_unit, source_system, source_external_id, "
            "country_code, trust_tier, energy_kcal, protein_g, carbs_total_g, fat_total_g"
            ") values ("
            f"{sql_str(name)}, 'GENERIC', 'SOLID', 'g', 'TPCA_2023', {sql_str(item_id)}, "
            f"'PE', 'OFFICIAL_TABLE', {kcal:.2f}, {prot:.3f}, {carb:.3f}, {fat:.3f}"
            ") on conflict (source_system, source_external_id) where source_external_id is not null "
            "do update set canonical_name = excluded.canonical_name, "
            "energy_kcal = excluded.energy_kcal, protein_g = excluded.protein_g, "
            "carbs_total_g = excluded.carbs_total_g, fat_total_g = excluded.fat_total_g, updated_at = now();"
        )
        for alias in sorted(aliases):
            lines.append(
                "insert into public.food_aliases (food_id, alias_text, locale) "
                "select f.food_id, "
                f"{sql_str(alias)}, 'es-PE' from public.foods f "
                f"where f.source_system = 'TPCA_2023' and f.source_external_id = {sql_str(item_id)} "
                "and not exists (select 1 from public.food_aliases a where a.food_id = f.food_id and lower(a.alias_text) = lower("
                f"{sql_str(alias)}));"
            )
        count += 1
    lines.append("commit;")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return count


def extract_off_parquet(parquet_path: str, out_path: Path, limit_rows: int = 250_000) -> int:
    import duckdb  # type: ignore[import-not-found]

    con = duckdb.connect()
    query = f"""
    SELECT
        code AS raw_barcode,
        COALESCE(
            list_extract([x.text FOR x IN product_name WHERE x.lang IN ('es', 'main', 'en')], 1),
            'Producto sin nombre'
        ) AS canonical_name,
        brands AS brand_name,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'energy-kcal'], 1) AS energy_kcal,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'proteins'], 1) AS protein_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'carbohydrates'], 1) AS carbs_total_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'fiber'], 1) AS fiber_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'sugars'], 1) AS sugar_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'fat'], 1) AS fat_total_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'saturated-fat'], 1) AS fat_saturated_g,
        list_extract([n.100g FOR n IN nutriments WHERE n.name = 'sodium'], 1) * 1000.0 AS sodium_mg,
        serving_size
    FROM read_parquet('{parquet_path}')
    WHERE (
        list_contains(countries_tags, 'en:peru')
        OR starts_with(code, '775')
        OR list_contains(countries_tags, 'en:chile')
        OR list_contains(countries_tags, 'en:colombia')
        OR list_contains(countries_tags, 'en:mexico')
        OR list_contains(countries_tags, 'en:argentina')
        OR list_contains(countries_tags, 'en:spain')
        OR list_contains(countries_tags, 'en:united-states')
    )
    AND code IS NOT NULL
    LIMIT {int(limit_rows)}
    """
    cur = con.execute(query)
    cols = [d[0] for d in cur.description]
    seen: set[str] = set()
    written = 0
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as fh:
        for tup in cur.fetchall():
            row = dict(zip(cols, tup))
            gtin13 = normalize_gtin13(row.get("raw_barcode") or "")
            if not gtin13 or gtin13 in seen:
                continue
            if not atwater_ok(
                row.get("energy_kcal"),
                row.get("protein_g"),
                row.get("carbs_total_g"),
                row.get("fat_total_g"),
                row.get("fiber_g") or 0.0,
            ):
                continue
            seen.add(gtin13)
            row["gtin13"] = gtin13
            row["gs1_prefix"] = gtin13[:3]
            row["country_code"] = gs1_country_code(gtin13)
            row["source_system"] = "OFF_PARQUET"
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
            written += 1
    return written


def extract_usda_branded(fdc_dir: str, out_path: Path, limit_rows: int = 100_000) -> int:
    import duckdb  # type: ignore[import-not-found]

    con = duckdb.connect()
    cur = con.execute(f"""
        SELECT f.fdc_id, f.description AS canonical_name, b.brand_owner AS brand_name,
               b.gtin_upc AS raw_barcode, b.serving_size, b.serving_size_unit,
               MAX(CASE WHEN fn.nutrient_id = 1008 THEN fn.amount END) AS energy_kcal,
               MAX(CASE WHEN fn.nutrient_id = 1003 THEN fn.amount END) AS protein_g,
               MAX(CASE WHEN fn.nutrient_id = 1005 THEN fn.amount END) AS carbs_total_g,
               MAX(CASE WHEN fn.nutrient_id = 1079 THEN fn.amount END) AS fiber_g,
               MAX(CASE WHEN fn.nutrient_id = 1004 THEN fn.amount END) AS fat_total_g,
               MAX(CASE WHEN fn.nutrient_id = 1093 THEN fn.amount END) AS sodium_mg
        FROM read_csv_auto('{fdc_dir}/food.csv') f
        JOIN read_csv_auto('{fdc_dir}/branded_food.csv') b ON f.fdc_id = b.fdc_id
        JOIN read_csv_auto('{fdc_dir}/food_nutrient.csv') fn ON f.fdc_id = fn.fdc_id
        WHERE fn.nutrient_id IN (1008, 1003, 1005, 1079, 1004, 1093)
        GROUP BY 1,2,3,4,5,6
        LIMIT {int(limit_rows)}
    """)
    cols = [d[0] for d in cur.description]
    seen: set[str] = set()
    written = 0
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as fh:
        for tup in cur.fetchall():
            row = dict(zip(cols, tup))
            gtin13 = normalize_gtin13(row.get("raw_barcode") or "")
            if not gtin13 or gtin13 in seen:
                continue
            if not atwater_ok(
                row.get("energy_kcal"),
                row.get("protein_g"),
                row.get("carbs_total_g"),
                row.get("fat_total_g"),
                row.get("fiber_g") or 0.0,
            ):
                continue
            seen.add(gtin13)
            row["gtin13"] = gtin13
            row["gs1_prefix"] = gtin13[:3]
            row["country_code"] = gs1_country_code(gtin13, fallback="US")
            row["source_system"] = "USDA_FDC"
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
            written += 1
    return written


def main() -> None:
    parser = argparse.ArgumentParser(description="Helpy Master Nutrition ETL")
    parser.add_argument("--seed-local-catalog", action="store_true", help="Export Helpy 225-item catalog SQL seed")
    parser.add_argument("--catalog", default="HelpyFlutter/assets/nutrition_catalog.json")
    parser.add_argument("--off-parquet", help="Path to Open Food Facts food.parquet")
    parser.add_argument("--usda-dir", help="Path to USDA FDC CSV directory")
    parser.add_argument("--limit", type=int, default=250_000)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()

    out_path = Path(args.out)
    if args.seed_local_catalog:
        n = generate_local_catalog_sql(Path(args.catalog), out_path)
        print(f"Exported {n} curated foods + LATAM aliases to {out_path}")
    elif args.off_parquet:
        n = extract_off_parquet(args.off_parquet, out_path, args.limit)
        print(f"Exported {n} validated OFF products to {out_path}")
    elif args.usda_dir:
        n = extract_usda_branded(args.usda_dir, out_path, args.limit)
        print(f"Exported {n} validated USDA products to {out_path}")
    else:
        parser.error("Specify one of --seed-local-catalog, --off-parquet, or --usda-dir")


if __name__ == "__main__":
    main()
