#!/usr/bin/env python3
"""Parametric Composite Meal Generator for Peruvian & LatAm dishes (FAO/Bognár yield factors).

Reads verified base ingredients from HelpyFlutter/assets/nutrition_catalog.json and expands
matrix templates across 3 cooking profiles (Fit / Casero / Restaurante) x side variants.

Usage:
  python tools/nutrition_etl/composite_meal_generator.py --out tools/nutrition_etl/out/composite_meals.json
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

PREP_PROFILES: dict[str, dict[str, float]] = {
    "Fit / Bajo en aceite": {"oil_mult": 0.35, "dairy_mult": 0.50, "carb_mult": 0.75},
    "Casero tradicional": {"oil_mult": 1.00, "dairy_mult": 1.00, "carb_mult": 1.00},
    "Restaurante / Menú": {"oil_mult": 1.65, "dairy_mult": 1.25, "carb_mult": 1.30},
}

# Every ingredient id maps directly to HelpyFlutter/assets/nutrition_catalog.json
DISH_TEMPLATES: list[dict[str, Any]] = [
    {
        "slug": "aji_de_gallina",
        "name": "Ají de gallina",
        "yield_factor": 0.86,
        "core": [
            ("chicken", 120, "protein"),
            ("leche_evaporada", 45, "dairy"),
            ("galleta_soda", 25, "carb"),
            ("aji_amarillo", 35, "sauce"),
            ("olive_oil", 10, "oil"),
            ("egg", 28, "protein"),
            ("aceituna", 12, "fat"),
        ],
        "side_variants": {
            "con arroz blanco y papa amarilla": [("rice", 140), ("papa_amarilla", 90)],
            "solo con papa amarilla (sin arroz)": [("papa_amarilla", 140)],
            "con doble arroz y papa": [("rice", 220), ("papa_amarilla", 90)],
        },
    },
    {
        "slug": "lomo_saltado",
        "name": "Lomo saltado peruano",
        "yield_factor": 0.90,
        "core": [
            ("beef_lean", 150, "protein"),
            ("tomato", 60, "veg"),
            ("onion", 50, "veg"),
            ("salsa_soya", 15, "sauce"),
            ("olive_oil", 14, "oil"),
        ],
        "side_variants": {
            "con arroz blanco y papas fritas": [("rice", 150), ("papa_frita", 120)],
            "con arroz y papa sancochada": [("rice", 120), ("papa_amarilla", 120)],
            "sin arroz (solo papas fritas)": [("papa_frita", 140)],
        },
    },
    {
        "slug": "ceviche_clasico",
        "name": "Ceviche clásico de pescado",
        "yield_factor": 0.98,
        "core": [
            ("white_fish", 180, "protein"),
            ("onion", 50, "veg"),
            ("lemon_juice", 45, "sauce"),
        ],
        "side_variants": {
            "con camote, choclo y cancha": [("sweet_potato", 90), ("corn", 70), ("cancha_serrana", 30)],
            "solo con choclo (bajo en carbos)": [("corn", 60)],
            "con doble camote y choclo": [("sweet_potato", 160), ("corn", 90)],
        },
    },
    {
        "slug": "arroz_con_pollo",
        "name": "Arroz con pollo verde",
        "yield_factor": 0.92,
        "core": [
            ("chicken_thigh", 150, "protein"),
            ("culantro", 20, "sauce"),
            ("carrot", 35, "veg"),
            ("olive_oil", 10, "oil"),
        ],
        "side_variants": {
            "con arroz y palta": [("rice", 170), ("corn", 35), ("avocado", 50)],
            "con arroz y salsa criolla": [("rice", 160), ("onion", 45)],
            "porción doble con palta": [("rice", 240), ("avocado", 65)],
        },
    },
    {
        "slug": "seco_con_frejoles",
        "name": "Seco de res",
        "yield_factor": 0.88,
        "core": [
            ("beef_lean", 150, "protein"),
            ("culantro", 20, "sauce"),
            ("onion", 40, "veg"),
            ("olive_oil", 10, "oil"),
        ],
        "side_variants": {
            "con frejoles y arroz": [("frejol_canario", 150), ("rice", 140)],
            "solo con frejoles (sin arroz)": [("frejol_canario", 190)],
            "con yuca y arroz": [("cassava", 130), ("rice", 130)],
        },
    },
    {
        "slug": "pollo_a_la_brasa",
        "name": "Cuarto de pollo a la brasa",
        "yield_factor": 0.95,
        "core": [
            ("pollo_brasa", 210, "protein"),
            ("lettuce", 60, "veg"),
            ("tomato", 50, "veg"),
            ("mayonesa_ligera", 20, "sauce"),
        ],
        "side_variants": {
            "con papas fritas y ensalada": [("papa_frita", 150)],
            "con papa sancochada y ensalada": [("potato", 160)],
            "con arroz chaufa y papas": [("rice", 130), ("papa_frita", 120)],
        },
    },
    {
        "slug": "arroz_chaufa",
        "name": "Arroz chaufa",
        "yield_factor": 0.94,
        "core": [
            ("chicken", 130, "protein"),
            ("egg_scrambled", 55, "protein"),
            ("salsa_soya", 20, "sauce"),
            ("kion", 6, "sauce"),
            ("olive_oil", 12, "oil"),
        ],
        "side_variants": {
            "clásico de pollo": [("rice", 200)],
            "con plátano frito": [("rice", 190), ("plantain_cooked", 80)],
            "porción generosa": [("rice", 280)],
        },
    },
    {
        "slug": "tallarines_verdes",
        "name": "Tallarines verdes con bistec",
        "yield_factor": 0.91,
        "core": [
            ("beef_lean", 130, "protein"),
            ("spinach", 50, "veg"),
            ("albahaca", 25, "sauce"),
            ("fresh_cheese", 35, "dairy"),
            ("leche_evaporada", 35, "dairy"),
            ("olive_oil", 10, "oil"),
        ],
        "side_variants": {
            "porción estándar": [("pasta", 190)],
            "con papa a la huancaína": [("pasta", 170), ("papa_amarilla", 100)],
            "porción ligera": [("pasta", 130)],
        },
    },
    {
        "slug": "causa_limena",
        "name": "Causa limeña de pollo",
        "yield_factor": 0.97,
        "core": [
            ("chicken", 110, "protein"),
            ("avocado", 60, "fat"),
            ("mayonesa_ligera", 25, "sauce"),
            ("aji_amarillo", 20, "sauce"),
            ("lemon_juice", 15, "sauce"),
        ],
        "side_variants": {
            "porción clásica": [("papa_amarilla", 200)],
            "con huevo duro": [("papa_amarilla", 180), ("egg", 55)],
            "porción ligera": [("papa_amarilla", 140)],
        },
    },
    {
        "slug": "tacu_tacu",
        "name": "Tacu tacu criollo",
        "yield_factor": 0.89,
        "core": [
            ("frejol_canario", 150, "carb"),
            ("rice", 140, "carb"),
            ("olive_oil", 12, "oil"),
        ],
        "side_variants": {
            "con huevo frito y plátano": [("egg_fried", 55), ("plantain_cooked", 90)],
            "con bistec y huevo": [("beef_lean", 130), ("egg_fried", 55)],
            "con pollo a la plancha": [("chicken", 140)],
        },
    },
]


def generate_composites(catalog_path: Path) -> list[dict[str, Any]]:
    raw_catalog: list[dict[str, Any]] = json.loads(catalog_path.read_text(encoding="utf-8"))
    base_db = {item["id"]: item for item in raw_catalog}
    generated: list[dict[str, Any]] = []

    for dish in DISH_TEMPLATES:
        yield_factor = float(dish["yield_factor"])
        for side_label, sides in dish["side_variants"].items():
            for prep_label, mods in PREP_PROFILES.items():
                raw_weight = 0.0
                kcal = prot = carb = fat = 0.0
                components: list[dict[str, Any]] = []
                for ing_id, grams, role in dish["core"]:
                    if ing_id not in base_db:
                        raise KeyError(f"Missing catalog ingredient '{ing_id}' in {dish['slug']}")
                    mult = mods["oil_mult"] if role == "oil" else mods["dairy_mult"] if role == "dairy" else 1.0
                    g = grams * mult
                    ref = base_db[ing_id]
                    raw_weight += g
                    kcal += ref["calories"] * g / 100.0
                    prot += ref["protein"] * g / 100.0
                    carb += ref["carbs"] * g / 100.0
                    fat += ref["fat"] * g / 100.0
                    components.append({"ingredient_id": ing_id, "raw_weight_g": round(g, 1), "is_occluded": role in ("oil", "dairy")})
                for ing_id, grams in sides:
                    if ing_id not in base_db:
                        raise KeyError(f"Missing side ingredient '{ing_id}' in {dish['slug']}")
                    g = grams * mods["carb_mult"]
                    ref = base_db[ing_id]
                    raw_weight += g
                    kcal += ref["calories"] * g / 100.0
                    prot += ref["protein"] * g / 100.0
                    carb += ref["carbs"] * g / 100.0
                    fat += ref["fat"] * g / 100.0
                    components.append({"ingredient_id": ing_id, "raw_weight_g": round(g, 1), "is_occluded": False})

                cooked_weight = raw_weight * yield_factor
                factor_100g = 100.0 / cooked_weight
                generated.append(
                    {
                        "id": f"{dish['slug']}__{len(generated) + 1}",
                        "canonical_name": f"{dish['name']} {side_label} ({prep_label})",
                        "food_type": "COMPOSITE_RECIPE",
                        "trust_tier": "CURATED_RECIPE",
                        "yield_factor": yield_factor,
                        "default_portion_g": round(cooked_weight, 1),
                        "per_100g": {
                            "energy_kcal": round(kcal * factor_100g, 1),
                            "protein_g": round(prot * factor_100g, 2),
                            "carbs_g": round(carb * factor_100g, 2),
                            "fat_g": round(fat * factor_100g, 2),
                        },
                        "portion_totals": {
                            "energy_kcal": round(kcal, 1),
                            "protein_g": round(prot, 1),
                            "carbs_g": round(carb, 1),
                            "fat_g": round(fat, 1),
                        },
                        "components": components,
                    }
                )
    return generated


def main() -> None:
    parser = argparse.ArgumentParser(description="Helpy Composite Meal Generator (FAO/Bognár)")
    parser.add_argument("--catalog", default="HelpyFlutter/assets/nutrition_catalog.json")
    parser.add_argument("--out", default="tools/nutrition_etl/out/composite_meals.json")
    args = parser.parse_args()

    meals = generate_composites(Path(args.catalog))
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(meals, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Generated {len(meals)} audited composite dishes -> {out_path}")


if __name__ == "__main__":
    main()
