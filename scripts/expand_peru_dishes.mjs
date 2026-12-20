import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const catalogPath = path.join(root, 'HelpyFlutter', 'assets', 'nutrition_catalog.json');
const edgeCatalogPath = path.join(root, 'supabase', 'functions', 'analyze-food', 'catalog.json');

const catalog = JSON.parse(fs.readFileSync(catalogPath, 'utf8'));
const existingIds = new Set(catalog.map((f) => f.id));

const newPeruvianFoods = [
  { id: 'sopa_verde', name: 'Sopa verde (caldo verde cajamarquino)', category: 'Platos peruanos', calories: 85, protein: 4.8, carbs: 7.5, fat: 3.8, servingGrams: 350, servingLabel: '1 plato (350 g)', aliases: ['caldo verde', 'chupe verde', 'sopa verde peruana', 'caldo de paico'] },
  { id: 'paico_hierbas_verdes', name: 'Hierbas verdes (paico, huacatay, perejil)', category: 'Verduras', calories: 36, protein: 3.0, carbs: 6.3, fat: 0.6, servingGrams: 25, servingLabel: '1/2 taza (25 g)', aliases: ['paico', 'huacatay', 'muna', 'hierbas verdes'] },
  { id: 'caldo_gallina', name: 'Caldo de gallina con fideos y huevo', category: 'Platos peruanos', calories: 72, protein: 5.4, carbs: 7.8, fat: 2.1, servingGrams: 400, servingLabel: '1 plato (400 g)', aliases: ['caldo de gallina', 'sopa de gallina'] },
  { id: 'patasca', name: 'Patasca (sopa de mote serrana)', category: 'Platos peruanos', calories: 92, protein: 6.5, carbs: 11.2, fat: 2.4, servingGrams: 380, servingLabel: '1 plato (380 g)', aliases: ['patasca', 'sopa de mote', 'mondongo serrano'] },
  { id: 'chupe_camarones', name: 'Chupe de camarones arequipeño', category: 'Platos peruanos', calories: 108, protein: 6.8, carbs: 11.0, fat: 4.1, servingGrams: 380, servingLabel: '1 plato (380 g)', aliases: ['chupe de camarones', 'chupe arequipeno'] },
  { id: 'parihuela', name: 'Parihuela de pescado y mariscos', category: 'Platos peruanos', calories: 95, protein: 11.4, carbs: 5.2, fat: 3.1, servingGrams: 380, servingLabel: '1 plato (380 g)', aliases: ['parihuela', 'sopa de mariscos'] },
  { id: 'pachamanca', name: 'Pachamanca tradicional (carnes, papa, habas y choclo)', category: 'Platos peruanos', calories: 162, protein: 11.2, carbs: 17.5, fat: 5.2, servingGrams: 400, servingLabel: '1 plato (400 g)', aliases: ['pachamanca', 'pachamanca a la olla'] },
  { id: 'juane_pollo', name: 'Juane amazónico de gallina', category: 'Platos peruanos', calories: 178, protein: 8.6, carbs: 24.5, fat: 5.0, servingGrams: 320, servingLabel: '1 juane (320 g)', aliases: ['juane', 'juane de pollo', 'juane de gallina'] },
  { id: 'tacacho_cecina', name: 'Tacacho con cecina amazónica', category: 'Platos peruanos', calories: 215, protein: 10.4, carbs: 24.0, fat: 8.6, servingGrams: 300, servingLabel: '1 plato (300 g)', aliases: ['tacacho con cecina', 'tacacho', 'cecina'] },
  { id: 'cuy_chactado', name: 'Cuy chactado con papa y mote', category: 'Platos peruanos', calories: 195, protein: 16.5, carbs: 14.0, fat: 8.2, servingGrams: 300, servingLabel: '1/2 cuy con guarnición (300 g)', aliases: ['cuy chactado', 'cuy frito'] },
  { id: 'pollo_brasa', name: 'Pollo a la brasa peruano', category: 'Proteínas', calories: 185, protein: 21.5, carbs: 1.2, fat: 10.4, servingGrams: 220, servingLabel: '1/4 de pollo (220 g)', aliases: ['pollo a la brasa', 'cuarto de pollo'] },
  { id: 'anticuchos_corazon', name: 'Anticuchos de corazón de res', category: 'Proteínas', calories: 158, protein: 23.0, carbs: 2.0, fat: 6.4, servingGrams: 180, servingLabel: '2 palitos (180 g)', aliases: ['anticuchos', 'anticucho de corazon'] },
  { id: 'papa_rellena', name: 'Papa rellena de carne', category: 'Platos peruanos', calories: 176, protein: 6.4, carbs: 23.2, fat: 6.4, servingGrams: 220, servingLabel: '1 unidad (220 g)', aliases: ['papa rellena', 'papas rellenas'] },
  { id: 'tamal_criollo', name: 'Tamal criollo de pollo o cerdo', category: 'Platos peruanos', calories: 185, protein: 5.8, carbs: 24.0, fat: 7.3, servingGrams: 200, servingLabel: '1 tamal (200 g)', aliases: ['tamal', 'tamal criollo', 'tamal de pollo'] },
  { id: 'humita_salada', name: 'Humita serrana de choclo y queso', category: 'Platos peruanos', calories: 168, protein: 5.4, carbs: 25.0, fat: 5.2, servingGrams: 180, servingLabel: '1 humita (180 g)', aliases: ['humita', 'humita salada', 'humita dulce'] },
  { id: 'chicharron_cerdo', name: 'Chicharrón de cerdo peruano', category: 'Proteínas', calories: 285, protein: 24.0, carbs: 1.5, fat: 20.3, servingGrams: 150, servingLabel: '1 porción (150 g)', aliases: ['chicharron', 'chicharron de chancho', 'pan con chicharron'] },
  { id: 'chicha_morada', name: 'Chicha morada natural', category: 'Bebidas', calories: 44, protein: 0.2, carbs: 10.8, fat: 0.0, servingGrams: 250, servingLabel: '1 vaso (250 ml)', aliases: ['chicha morada', 'chicha'] },
  { id: 'emoliente', name: 'Emoliente peruano tradicional', category: 'Bebidas', calories: 32, protein: 0.4, carbs: 7.5, fat: 0.1, servingGrams: 250, servingLabel: '1 vaso (250 ml)', aliases: ['emoliente', 'emoliente caliente'] },
  { id: 'mazamorra_morada', name: 'Mazamorra morada', category: 'Postres', calories: 112, protein: 0.5, carbs: 27.2, fat: 0.1, servingGrams: 180, servingLabel: '1 porción (180 g)', aliases: ['mazamorra morada', 'combinado'] },
  { id: 'arroz_con_leche', name: 'Arroz con leche peruano', category: 'Postres', calories: 132, protein: 3.4, carbs: 24.0, fat: 2.5, servingGrams: 180, servingLabel: '1 porción (180 g)', aliases: ['arroz con leche'] },
  { id: 'picarones', name: 'Picarones con miel de chancaca', category: 'Postres', calories: 265, protein: 3.4, carbs: 44.5, fat: 8.2, servingGrams: 160, servingLabel: '1 porción (160 g)', aliases: ['picarones', 'picaron'] },
  { id: 'quinua_manzana', name: 'Quinua con manzana y canela (desayuno)', category: 'Bebidas', calories: 64, protein: 1.6, carbs: 13.4, fat: 0.5, servingGrams: 250, servingLabel: '1 vaso (250 ml)', aliases: ['quinua con manzana', 'quinoa de desayuno'] },
  { id: 'salchipapa', name: 'Salchipapa clásica', category: 'Platos peruanos', calories: 218, protein: 6.5, carbs: 22.8, fat: 11.2, servingGrams: 280, servingLabel: '1 plato (280 g)', aliases: ['salchipapa', 'salchipapas'] },
  { id: 'chanfainita', name: 'Chanfainita limeña con mote', category: 'Platos peruanos', calories: 135, protein: 10.8, carbs: 16.5, fat: 2.8, servingGrams: 300, servingLabel: '1 plato (300 g)', aliases: ['chanfainita', 'bofe con papa'] },
  { id: 'olluquito_charqui', name: 'Olluquito con charqui o carne', category: 'Platos peruanos', calories: 115, protein: 9.2, carbs: 13.5, fat: 2.7, servingGrams: 280, servingLabel: '1 plato (280 g)', aliases: ['olluquito', 'olluquito con carne', 'olluquito con charqui'] },
  { id: 'trucha_frita', name: 'Trucha andina a la plancha o frita', category: 'Proteínas', calories: 168, protein: 22.4, carbs: 1.5, fat: 8.0, servingGrams: 180, servingLabel: '1 filete (180 g)', aliases: ['trucha', 'trucha frita', 'trucha a la plancha'] },
  { id: 'mote_cocido', name: 'Mote andino cocido', category: 'Carbohidratos', calories: 112, protein: 2.9, carbs: 23.8, fat: 0.8, servingGrams: 120, servingLabel: '1 taza (120 g)', aliases: ['mote', 'maiz mote'] },
  { id: 'cancha_serrana', name: 'Cancha serrana tostada', category: 'Snacks', calories: 390, protein: 8.2, carbs: 72.0, fat: 7.8, servingGrams: 35, servingLabel: '1 puñado (35 g)', aliases: ['cancha', 'cancha serrana', 'canchita'] },
];

let added = 0;
for (const item of newPeruvianFoods) {
  if (!existingIds.has(item.id)) {
    catalog.push(item);
    existingIds.add(item.id);
    added++;
  }
}

const out = JSON.stringify(catalog, null, 2) + '\n';
fs.writeFileSync(catalogPath, out, 'utf8');
fs.writeFileSync(edgeCatalogPath, out, 'utf8');
console.log(JSON.stringify({ added, total: catalog.length }));
