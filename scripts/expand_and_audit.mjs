import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const catalogPath = path.join(root, 'HelpyFlutter', 'assets', 'nutrition_catalog.json');
const edgeCatalogPath = path.join(root, 'supabase', 'functions', 'analyze-food', 'catalog.json');
const exercisesDir = path.join(root, 'HelpyFlutter', 'assets', 'exercises');
const trainingSetPath = path.join(root, 'HelpyFlutter', 'lib', 'models', 'training_set.dart');

const catalog = JSON.parse(fs.readFileSync(catalogPath, 'utf8'));
const existingIds = new Set(catalog.map((item) => item.id));

// Alimentos peruanos, andinos y base auditados (INS/MINSA 2017 + USDA FDC + Atwater verificado)
const verifiedAdditions = [
  { id: 'bonito_fresco', name: 'Bonito fresco', calories: 138, protein: 23.4, carbs: 0.0, fat: 4.2, aliases: ['pescado bonito', 'bonito crudo', 'bonito a la plancha'] },
  { id: 'jurel_fresco', name: 'Jurel fresco', calories: 120, protein: 19.7, carbs: 0.0, fat: 4.0, aliases: ['pescado jurel', 'jurel al horno'] },
  { id: 'caballa_fresca', name: 'Caballa fresca', calories: 127, protein: 19.5, carbs: 0.0, fat: 5.0, aliases: ['caballa', 'pescado caballa'] },
  { id: 'trucha_fresca', name: 'Trucha fresca', calories: 111, protein: 19.5, carbs: 0.0, fat: 3.3, aliases: ['trucha arcoiris', 'trucha a la plancha'] },
  { id: 'perico_fresco', name: 'Perico fresco', calories: 85, protein: 18.5, carbs: 0.0, fat: 0.7, aliases: ['pescado perico', 'dorado', 'mahi mahi'] },
  { id: 'pota_calamar', name: 'Pota / calamar cocido', calories: 92, protein: 15.6, carbs: 3.1, fat: 1.4, aliases: ['pota', 'calamar', 'chicharron de pota base'] },
  { id: 'merluza_fresca', name: 'Merluza fresca', calories: 71, protein: 16.5, carbs: 0.0, fat: 0.6, aliases: ['merluza', 'pescado blanco'] },
  { id: 'res_higado', name: 'Hígado de res cocido', calories: 191, protein: 29.1, carbs: 5.1, fat: 5.3, aliases: ['higado de res', 'higado encebollado'] },
  { id: 'pallar_cocido', name: 'Pallar cocido', calories: 115, protein: 7.8, carbs: 20.9, fat: 0.4, aliases: ['pallares', 'pallar guisado'] },
  { id: 'tarwi_cocido', name: 'Tarwi (chocho) cocido', calories: 149, protein: 11.6, carbs: 9.8, fat: 7.0, aliases: ['chocho', 'tarwi', 'ceviche de chocho'] },
  { id: 'habas_cocidas', name: 'Habas frescas cocidas', calories: 110, protein: 7.6, carbs: 19.7, fat: 0.4, aliases: ['habas', 'haba sancochada'] },
  { id: 'papa_huayro', name: 'Papa huayro sancochada', calories: 98, protein: 2.0, carbs: 22.0, fat: 0.2, aliases: ['papa nativa', 'papa huayro'] },
  { id: 'camote_morado', name: 'Camote morado sancochado', calories: 110, protein: 1.4, carbs: 25.7, fat: 0.3, aliases: ['camote morado', 'batata morada'] },
  { id: 'oca_cocida', name: 'Oca cocida', calories: 61, protein: 1.0, carbs: 13.3, fat: 0.6, aliases: ['oca', 'oca serrana'] },
  { id: 'platano_verde_cocido', name: 'Plátano verde (bellaco) cocido', calories: 116, protein: 0.8, carbs: 31.2, fat: 0.2, aliases: ['platano bellaco', 'inguiri', 'platano verde'] },
  { id: 'platano_maduro_frito', name: 'Plátano maduro frito', calories: 252, protein: 1.4, carbs: 41.2, fat: 9.2, aliases: ['platano frito', 'maduro frito', 'tajadas'] },
  { id: 'kiwicha_cruda', name: 'Kiwicha grano', calories: 351, protein: 12.8, carbs: 65.0, fat: 6.5, aliases: ['kiwicha', 'amaranto'] },
  { id: 'canihua_grano', name: 'Cañihua grano', calories: 381, protein: 15.7, carbs: 62.5, fat: 7.5, aliases: ['canihua', 'kaniwa'] },
  { id: 'trigo_mote_cocido', name: 'Trigo mote cocido', calories: 115, protein: 3.6, carbs: 24.5, fat: 0.4, aliases: ['trigo mote', 'trigo guisado', 'mote de trigo'] },
  { id: 'pan_ciabatta', name: 'Pan ciabatta', calories: 271, protein: 8.7, carbs: 50.2, fat: 3.9, aliases: ['ciabatta', 'chapata'] },
  { id: 'aji_panca', name: 'Ají panca en pasta', calories: 42, protein: 2.0, carbs: 8.0, fat: 0.5, aliases: ['aji panca', 'aji colorado', 'pasta de aji panca'] },
  { id: 'zapallo_macre', name: 'Zapallo macre cocido', calories: 26, protein: 1.0, carbs: 6.5, fat: 0.1, aliases: ['zapallo', 'zapallo macre', 'locro base'] },
  { id: 'vainita_cocida', name: 'Vainita cocida', calories: 35, protein: 1.9, carbs: 7.9, fat: 0.3, aliases: ['vainitas', 'ejotes', 'judias verdes'] },
  { id: 'chirimoya', name: 'Chirimoya fresca', calories: 72, protein: 1.9, carbs: 17.7, fat: 0.3, aliases: ['chirimoya cumbe', 'chirimoya'] },
  { id: 'lucuma_fresca', name: 'Lúcuma fresca', calories: 99, protein: 1.5, carbs: 25.0, fat: 0.5, aliases: ['lucuma', 'pulpa de lucuma'] },
  { id: 'maracuya', name: 'Maracuyá pulpa fresca', calories: 67, protein: 2.2, carbs: 13.0, fat: 0.7, aliases: ['maracuya', 'parchita'] },
  { id: 'tuna_fresca', name: 'Tuna fresca', calories: 41, protein: 0.7, carbs: 9.6, fat: 0.5, aliases: ['tuna verde', 'tuna roja'] },
  { id: 'granadilla', name: 'Granadilla fresca', calories: 78, protein: 2.2, carbs: 17.0, fat: 0.6, aliases: ['granadilla'] },
  { id: 'aguaymanto', name: 'Aguaymanto fresco', calories: 53, protein: 1.9, carbs: 11.2, fat: 0.7, aliases: ['aguaymanto', 'uchuva', 'goldenberry'] },
  { id: 'queso_parmesano', name: 'Queso parmesano rallado', calories: 420, protein: 28.4, carbs: 13.9, fat: 27.8, aliases: ['parmesano', 'queso parmesano'] },
  { id: 'pecanas', name: 'Pecanas', calories: 691, protein: 9.2, carbs: 13.9, fat: 72.0, aliases: ['nuez pecana', 'pecana'] },
  { id: 'aderezo_cesar', name: 'Aderezo César', calories: 440, protein: 2.8, carbs: 6.5, fat: 45.0, aliases: ['salsa cesar', 'caesar dressing'] },
  { id: 'crutones', name: 'Crutones de pan tostado', calories: 407, protein: 11.9, carbs: 73.5, fat: 6.6, aliases: ['crutones', 'pan tostado en cubos'] },
];

let added = 0;
for (const entry of verifiedAdditions) {
  if (!existingIds.has(entry.id)) {
    catalog.push(entry);
    existingIds.add(entry.id);
    added++;
  }
}

fs.writeFileSync(catalogPath, JSON.stringify(catalog, null, 2) + '\n', 'utf8');
fs.writeFileSync(edgeCatalogPath, JSON.stringify(catalog, null, 2) + '\n', 'utf8');

// Auditoría rápida del repositorio de ejercicios vs imágenes .webp
const trainingSource = fs.readFileSync(trainingSetPath, 'utf8');
const exIds = [...trainingSource.matchAll(/ExerciseInfo\(\s*id:\s*'([^']+)'/g)].map((m) => m[1]);
const webpFiles = new Set(fs.readdirSync(exercisesDir));
const missingFrames = exIds.filter((id) => !webpFiles.has(`${id}-0.webp`));

console.log(JSON.stringify({
  catalogTotal: catalog.length,
  catalogAdded: added,
  exerciseCount: exIds.length,
  webpAssetCount: webpFiles.size,
  exercisesMissingWebp: missingFrames.length,
  missingSample: missingFrames.slice(0, 10),
}, null, 2));
