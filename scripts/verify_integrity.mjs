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

// Check Atwater sanity on catalog
let atwaterOutliers = 0;
for (const item of catalog) {
  const expected = item.protein * 4 + item.carbs * 4 + item.fat * 9;
  if (item.calories > 20 && Math.abs(item.calories - expected) / Math.max(item.calories, 1) > 0.25) {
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
  const exIds = [...tSrc.matchAll(/id:\s*'([A-Za-z0-9_]+)'/g)].map((m) => m[1]);
  exerciseCount = exIds.length;
  for (const id of exIds) {
    if (!webpFiles.has(`${id}-0.webp`)) {
      missingWebp.push(id);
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
  exerciseCount,
  webpFileCount: webpFiles.size,
  exercisesWithWebp: exerciseCount - missingWebp.length,
  missingWebpCount: missingWebp.length,
  missingWebpSample: missingWebp.slice(0, 10),
}, null, 2));
