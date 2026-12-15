"""Fill or refresh catalog nutrients from a FoodData Central CSV archive."""

import argparse
import csv
import io
import json
import math
from pathlib import Path
import re
from tempfile import NamedTemporaryFile
from zipfile import ZipFile


CATALOG = Path(__file__).resolve().parents[1] / "assets" / "nutrition_catalog.json"
FDC_URL = re.compile(r"https://fdc\.nal\.usda\.gov/food-details/(\d+)/nutrients")
NUTRIENTS = {"1008": "calories", "1003": "protein", "1005": "carbs", "1004": "fat"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="FDC SR Legacy CSV zip")
    args = parser.parse_args()

    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))
    rows_by_fdc_id = {}
    for row in catalog:
        match = FDC_URL.fullmatch(row.get("sourceUrl", ""))
        if match:
            if row.get("serving", "100 g") != "100 g":
                raise ValueError(f"USDA row {row['id']} must use a 100 g reference")
            rows_by_fdc_id.setdefault(match[1], []).append(row)

    values = {fdc_id: {} for fdc_id in rows_by_fdc_id}
    with ZipFile(args.archive) as archive:
        nutrient_file = next(
            name for name in archive.namelist() if Path(name).name == "food_nutrient.csv"
        )
        with archive.open(nutrient_file) as raw:
            nutrients = csv.DictReader(io.TextIOWrapper(raw, encoding="utf-8-sig"))
            for nutrient in nutrients:
                food = values.get(nutrient["fdc_id"])
                field = NUTRIENTS.get(nutrient["nutrient_id"])
                if food is None or field is None or not nutrient["amount"]:
                    continue
                value = float(nutrient["amount"])
                if not math.isfinite(value) or value < 0 or food.get(field, value) != value:
                    raise ValueError(f"Invalid or contradictory nutrient for {nutrient['fdc_id']}")
                food[field] = int(value) if value.is_integer() else value

    for fdc_id, rows in rows_by_fdc_id.items():
        if set(values[fdc_id]) != set(NUTRIENTS.values()):
            raise ValueError(f"FDC {fdc_id} lacks one or more required nutrients")
        for row in rows:
            row.update(values[fdc_id])

    content = json.dumps(catalog, ensure_ascii=False, indent=2) + "\n"
    target = NamedTemporaryFile(
        mode="w", encoding="utf-8", newline="\n", dir=CATALOG.parent, delete=False
    )
    temporary = Path(target.name)
    try:
        with target:
            target.write(content)
        temporary.replace(CATALOG)
    finally:
        temporary.unlink(missing_ok=True)
    print(f"Refreshed {len(rows_by_fdc_id)} USDA foods in {CATALOG.name}.")


if __name__ == "__main__":
    main()
