import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const catalogPath = path.join(root, 'HelpyFlutter', 'assets', 'nutrition_catalog.json');
const catalogCopies = [
  path.join(root, 'supabase', 'functions', 'analyze-food', 'catalog.json'),
  path.join(root, 'photo-api', 'catalog.json'),
];
const dishesPath = path.join(root, 'HelpyFlutter', 'assets', 'nutrition_dishes.json');
const exercisesDir = path.join(root, 'HelpyFlutter', 'assets', 'exercises');
const exercisesJsonPath = path.join(root, 'HelpyFlutter', 'assets', 'exercises.json');

// El catálogo de la app es el original: con --sync se copia a los servidores.
const catalogText = fs.readFileSync(catalogPath, 'utf8');
if (process.argv.includes('--sync')) {
  for (const copy of catalogCopies) fs.writeFileSync(copy, catalogText);
}
const catalogSynced = catalogCopies.every((copy) => fs.readFileSync(copy, 'utf8') === catalogText);
const catalog = JSON.parse(catalogText);
const byId = new Map(catalog.map((f) => [f.id, f]));
const dishes = JSON.parse(fs.readFileSync(dishesPath, 'utf8'));
const dishIds = new Set(dishes.map((d) => d.id));

// Cada plato usa alimentos visibles con peso, y cada repetido apunta a uno real.
const missingFoodIds = new Set();
for (const dish of dishes) {
  for (const [id, grams] of Object.entries(dish.ingredients)) {
    const food = byId.get(id);
    if (!food || food.same || food.serving === 'porción' || !(grams > 0)) {
      missingFoodIds.add(`${dish.id}: ${id}`);
    }
  }
}
for (const { id, same } of catalog) {
  if (!same) continue;
  const target = byId.get(same);
  if (same.startsWith('dish:') ? !dishIds.has(same.slice(5)) : !target || target.same) {
    missingFoodIds.add(`${id}: ${same}`);
  }
}

// Un mismo nombre no puede llevar a dos alimentos.
const owners = new Map();
const repeatedNames = [];
const norm = (s) =>
  s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
for (const item of [...catalog.filter((f) => !f.same), ...dishes.map((d) => ({ ...d, id: `dish:${d.id}` }))]) {
  for (const name of [item.name, ...item.aliases]) {
    const key = norm(name);
    if (owners.has(key) && owners.get(key) !== item.id) repeatedNames.push(`${name}: ${owners.get(key)}, ${item.id}`);
    else owners.set(key, item.id);
  }
}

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
  visibleFoodCount: catalog.filter((f) => !f.same).length,
  catalogSynced,
  atwaterOutliers,
  dishCount: dishes.length,
  missingFoodIds: [...missingFoodIds],
  repeatedNames,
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

if (
  !catalogSynced ||
  missingFoodIds.size > 0 ||
  repeatedNames.length > 0 ||
  invalidBarcodes > 0 ||
  duplicateBarcodes > 0
) {
  process.exitCode = 1;
}
