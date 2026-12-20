import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const catalogPath = path.join(root, 'HelpyFlutter', 'assets', 'nutrition_catalog.json');
const edgeCatalogPath = path.join(root, 'supabase', 'functions', 'analyze-food', 'catalog.json');
const ragPath = path.join(root, 'HelpyFlutter', 'lib', 'services', 'food_rag_engine.dart');
const exercisesDir = path.join(root, 'HelpyFlutter', 'assets', 'exercises');
const exercisesJsonPath = path.join(root, 'HelpyFlutter', 'assets', 'exercises.json');

const catalog = JSON.parse(fs.readFileSync(catalogPath, 'utf8'));
const edgeCatalog = JSON.parse(fs.readFileSync(edgeCatalogPath, 'utf8'));
const catalogIds = new Set(catalog.map((f) => f.id));

const ragSrc = fs.readFileSync(ragPath, 'utf8');
const dishMatches = [...ragSrc.matchAll(/\bid:\s*'([^']+)'/g)].map((m) => m[1]);
const foodIdMatches = [...ragSrc.matchAll(/foodId:\s*'([^']+)'/g)].map((m) => m[1]);
const missingFoodIds = [...new Set(foodIdMatches.filter((id) => !catalogIds.has(id)))];

// Check Atwater sanity on catalog (fiber-adjusted: 4P + 4*(C-F) + 2*F + 9G)
let atwaterOutliers = 0;
for (const item of catalog) {
  const fib = Number(item.fiber ?? 0);
  const netCarbs = Math.max(0, item.carbs - fib);
  const expected = item.protein * 4 + netCarbs * 4 + fib * 2 + item.fat * 9;
  if (
    item.calories > 40 &&
    !item.description?.includes('factores específicos USDA') &&
    Math.abs(item.calories - expected) / Math.max(item.calories, 1) > 0.25
  ) {
    atwaterOutliers++;
  }
}

// Check exercises
const webpFiles = fs.existsSync(exercisesDir)
  ? new Set(fs.readdirSync(exercisesDir).filter((f) => f.endsWith('.webp')))
  : new Set();

let exerciseCount = 0;
let missingWebp = [];
if (fs.existsSync(exercisesJsonPath)) {
  const exercises = JSON.parse(fs.readFileSync(exercisesJsonPath, 'utf8'));
  exerciseCount = exercises.length;
  for (const ex of exercises) {
    const id = ex.id;
    if (!webpFiles.has(`${id}-0.webp`)) {
      missingWebp.push(id);
    }
  }
} else {
  const trainingPath = path.join(root, 'HelpyFlutter', 'lib', 'models', 'training_set.dart');
  const tSrc = fs.readFileSync(trainingPath, 'utf8');
  const exIds = [...tSrc.matchAll(/Exercise\(\s*'([A-Za-z0-9_-]+)'/g)].map((m) => m[1]);
  exerciseCount = exIds.length;
  for (const id of exIds) {
    if (!webpFiles.has(`${id}-0.webp`)) {
      missingWebp.push(id);
    }
  }
}

// Check offline barcodes_pe.json (GS1 Mod-10 + Atwater + uniqueness)
const barcodesPath = path.join(root, 'HelpyFlutter', 'assets', 'barcodes_pe.json');
let barcodeCount = 0;
let invalidBarcodes = 0;
let barcodeAtwaterOutliers = 0;
let duplicateBarcodes = 0;
if (fs.existsSync(barcodesPath)) {
  const barcodes = JSON.parse(fs.readFileSync(barcodesPath, 'utf8'));
  const seen = new Set();
  barcodeCount = barcodes.length;
  for (const row of barcodes) {
    const code = String(row.code ?? '');
    if (seen.has(code)) duplicateBarcodes++;
    seen.add(code);
    if (!/^(?:\d{8}|\d{13})$/.test(code)) {
      invalidBarcodes++;
      continue;
    }
    let sum = 0;
    for (let i = 0; i < code.length; i++) {
      sum += (code.charCodeAt(i) - 48) * (((code.length - 1 - i) % 2 === 1) ? 3 : 1);
    }
    if (sum % 10 !== 0) invalidBarcodes++;
    const kcal = Number(row.kcal), p = Number(row.p), c = Number(row.c), f = Number(row.f);
    const est = 4 * p + 4 * c + 9 * f;
    if (!(kcal < 25 && est < 35) && Math.abs(kcal - est) / Math.max(1, kcal) > 0.25) {
      barcodeAtwaterOutliers++;
    }
  }
}

console.log(JSON.stringify({
  catalogCount: catalog.length,
  edgeCatalogCount: edgeCatalog.length,
  catalogSynced: catalog.length === edgeCatalog.length,
  atwaterOutliers,
  compoundDishCount: dishMatches.length,
  totalIngredientRefs: foodIdMatches.length,
  missingFoodIds,
  barcodeCount,
  invalidBarcodes,
  barcodeAtwaterOutliers,
  duplicateBarcodes,
  exerciseCount,
  webpFileCount: webpFiles.size,
  exercisesWithWebp: exerciseCount - missingWebp.length,
  missingWebpCount: missingWebp.length,
  missingWebpSample: missingWebp.slice(0, 10),
}, null, 2));
