import 'dart:math' as math;
import '../models/food_result.dart';
import 'food_search_service.dart';

typedef CatalogEntry = ({FoodResult food, List<String> aliases});
typedef _DishTemplate = ({
  String id,
  String name,
  List<String> aliases,
  List<({String foodId, double grams})> ingredients,
});

/// On-device grounded nutrition RAG & Spanish meal prompt parser.
/// Retrieves verified entries from Helpy's local catalog using BM25 scoring so
/// multi-ingredient natural language meals and composite dishes compute exact totals offline.
class FoodRagEngine {
  FoodRagEngine._({Future<Map<String, CatalogEntry>> Function()? loadCatalog})
    : _loadCatalog = loadCatalog ?? FoodSearchService.loadCatalog;

  static final FoodRagEngine instance = FoodRagEngine._();

  factory FoodRagEngine.forTest(
    Future<Map<String, CatalogEntry>> Function() loadCatalog,
  ) => FoodRagEngine._(loadCatalog: loadCatalog);

  final Future<Map<String, CatalogEntry>> Function() _loadCatalog;

  static const _stopwords = <String>{
    'de',
    'del',
    'la',
    'el',
    'los',
    'las',
    'con',
    'y',
    'e',
    'o',
    'u',
    'en',
    'al',
    'para',
    'por',
    'a',
    'plato',
    'porcion',
    'comida',
  };

  static const _numberWords = <String, double>{
    'un': 1,
    'una': 1,
    'uno': 1,
    'medio': 0.5,
    'media': 0.5,
    'mitad': 0.5,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
  };

  static const List<_DishTemplate> _compoundDishes = [
    (
      id: 'aji_de_gallina',
      name: 'Ají de gallina con arroz y papa',
      aliases: ['aji de gallina', 'ají de gallina', 'pollo en aji amarillo'],
      ingredients: [
        (foodId: 'chicken', grams: 140),
        (foodId: 'rice', grams: 150),
        (foodId: 'potato', grams: 100),
        (foodId: 'aji_amarillo', grams: 40),
        (foodId: 'leche_evaporada', grams: 45),
        (foodId: 'galleta_soda', grams: 25),
        (foodId: 'egg', grams: 28),
        (foodId: 'aceituna', grams: 12),
      ],
    ),
    (
      id: 'lomo_saltado',
      name: 'Lomo saltado peruano',
      aliases: ['lomo saltado', 'carne con arroz y papa', 'res saltada'],
      ingredients: [
        (foodId: 'beef_lean', grams: 150),
        (foodId: 'rice', grams: 150),
        (foodId: 'papa_frita', grams: 120),
        (foodId: 'tomato', grams: 60),
        (foodId: 'onion', grams: 50),
        (foodId: 'salsa_soya', grams: 15),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'ceviche_pescado',
      name: 'Ceviche de pescado con camote, choclo y cancha',
      aliases: ['ceviche', 'cebiche', 'cebiche de pescado', 'ceviche peruano'],
      ingredients: [
        (foodId: 'white_fish', grams: 180),
        (foodId: 'sweet_potato', grams: 100),
        (foodId: 'corn', grams: 70),
        (foodId: 'cancha_serrana', grams: 30),
        (foodId: 'onion', grams: 50),
        (foodId: 'lemon_juice', grams: 45),
      ],
    ),
    (
      id: 'arroz_con_pollo',
      name: 'Arroz con pollo verde y palta',
      aliases: [
        'arroz con pollo',
        'pollo con arroz',
        'plato de arroz con pollo',
      ],
      ingredients: [
        (foodId: 'rice', grams: 170),
        (foodId: 'chicken_thigh', grams: 150),
        (foodId: 'culantro', grams: 20),
        (foodId: 'corn', grams: 35),
        (foodId: 'carrot', grams: 35),
        (foodId: 'avocado', grams: 50),
      ],
    ),
    (
      id: 'seco_con_frejoles',
      name: 'Seco de res con frejoles y arroz',
      aliases: ['seco con frejoles', 'seco de res', 'seco a la nortena'],
      ingredients: [
        (foodId: 'beef_lean', grams: 150),
        (foodId: 'frejol_canario', grams: 150),
        (foodId: 'rice', grams: 140),
        (foodId: 'culantro', grams: 20),
        (foodId: 'onion', grams: 40),
      ],
    ),
    (
      id: 'causa_limena',
      name: 'Causa limeña de pollo y palta',
      aliases: ['causa limena', 'causa rellena', 'causa de pollo'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 200),
        (foodId: 'chicken', grams: 110),
        (foodId: 'avocado', grams: 60),
        (foodId: 'mayonesa_ligera', grams: 25),
        (foodId: 'aji_amarillo', grams: 20),
        (foodId: 'lemon_juice', grams: 15),
      ],
    ),
    (
      id: 'arroz_chaufa',
      name: 'Arroz chaufa de pollo',
      aliases: ['arroz chaufa', 'chaufa de pollo', 'chaufa'],
      ingredients: [
        (foodId: 'rice', grams: 200),
        (foodId: 'chicken', grams: 130),
        (foodId: 'egg_scrambled', grams: 55),
        (foodId: 'salsa_soya', grams: 20),
        (foodId: 'kion', grams: 6),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'tallarines_verdes',
      name: 'Tallarines verdes con bistec',
      aliases: ['tallarines verdes', 'tallarin verde', 'pasta verde con carne'],
      ingredients: [
        (foodId: 'pasta', grams: 200),
        (foodId: 'beef_lean', grams: 130),
        (foodId: 'spinach', grams: 50),
        (foodId: 'albahaca', grams: 25),
        (foodId: 'fresh_cheese', grams: 35),
        (foodId: 'leche_evaporada', grams: 35),
      ],
    ),
    (
      id: 'pollo_a_la_brasa',
      name: 'Cuarto de pollo a la brasa con papas y ensalada',
      aliases: ['pollo a la brasa', 'cuarto de pollo', 'pollo brasa'],
      ingredients: [
        (foodId: 'pollo_brasa', grams: 210),
        (foodId: 'papa_frita', grams: 150),
        (foodId: 'lettuce', grams: 60),
        (foodId: 'tomato', grams: 50),
        (foodId: 'mayonesa_ligera', grams: 20),
      ],
    ),
    (
      id: 'papa_huancaina',
      name: 'Papa a la huancaína clásica',
      aliases: ['papa a la huancaina', 'huancaina'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 190),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'aji_amarillo', grams: 30),
        (foodId: 'leche_evaporada', grams: 40),
        (foodId: 'galleta_soda', grams: 18),
        (foodId: 'egg', grams: 28),
      ],
    ),
    (
      id: 'carapulcra',
      name: 'Carapulcra de cerdo con arroz',
      aliases: ['carapulcra', 'carapulcra con sopa seca'],
      ingredients: [
        (foodId: 'pork_loin', grams: 140),
        (foodId: 'potato', grams: 160),
        (foodId: 'rice', grams: 140),
        (foodId: 'peanut', grams: 15),
        (foodId: 'onion', grams: 35),
      ],
    ),
    (
      id: 'olluquito_carne',
      name: 'Olluquito con carne y arroz',
      aliases: ['olluquito', 'olluquito con carne', 'olluco guisado'],
      ingredients: [
        (foodId: 'olluco', grams: 200),
        (foodId: 'beef_lean', grams: 120),
        (foodId: 'rice', grams: 140),
        (foodId: 'onion', grams: 40),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'tacu_tacu',
      name: 'Tacu tacu con huevo frito y plátano',
      aliases: ['tacu tacu', 'tacutacu'],
      ingredients: [
        (foodId: 'frejol_canario', grams: 150),
        (foodId: 'rice', grams: 140),
        (foodId: 'egg_fried', grams: 55),
        (foodId: 'plantain_cooked', grams: 90),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'estofado_pollo',
      name: 'Estofado de pollo con arroz y papa',
      aliases: ['estofado de pollo', 'guiso de pollo'],
      ingredients: [
        (foodId: 'chicken_thigh', grams: 160),
        (foodId: 'potato', grams: 130),
        (foodId: 'rice', grams: 140),
        (foodId: 'carrot', grams: 55),
        (foodId: 'tomato_sauce', grams: 60),
      ],
    ),
    (
      id: 'caldo_gallina',
      name: 'Caldo de gallina con fideos, papa y huevo',
      aliases: ['caldo de gallina', 'sopa criolla de gallina'],
      ingredients: [
        (foodId: 'chicken_soup', grams: 300),
        (foodId: 'chicken_thigh', grams: 120),
        (foodId: 'pasta', grams: 90),
        (foodId: 'papa_amarilla', grams: 100),
        (foodId: 'egg', grams: 55),
      ],
    ),
    (
      id: 'anticuchos_papa',
      name: 'Anticuchos de corazón con papa y choclo',
      aliases: ['anticuchos', 'anticucho de corazon'],
      ingredients: [
        (foodId: 'corazon_res', grams: 180),
        (foodId: 'potato', grams: 130),
        (foodId: 'corn', grams: 80),
        (foodId: 'rocoto', grams: 20),
      ],
    ),
    (
      id: 'pan_chicharron',
      name: 'Pan con chicharrón, camote y zarza',
      aliases: ['pan con chicharron', 'sanguche de chicharron'],
      ingredients: [
        (foodId: 'pan_frances', grams: 80),
        (foodId: 'chicharron_cerdo', grams: 120),
        (foodId: 'sweet_potato', grams: 70),
        (foodId: 'onion', grams: 35),
      ],
    ),
    (
      id: 'pan_palta_huevo',
      name: 'Pan francés con palta y huevo',
      aliases: ['pan con palta', 'pan con palta y huevo', 'desayuno peruano'],
      ingredients: [
        (foodId: 'pan_frances', grams: 70),
        (foodId: 'avocado', grams: 65),
        (foodId: 'egg', grams: 55),
      ],
    ),
    (
      id: 'tamal_criollo',
      name: 'Tamal criollo de pollo',
      aliases: ['tamal criollo', 'tamal de pollo', 'tamal peruano'],
      ingredients: [
        (foodId: 'tamal_masa', grams: 160),
        (foodId: 'chicken', grams: 45),
        (foodId: 'peanut', grams: 10),
        (foodId: 'egg', grams: 25),
        (foodId: 'aceituna', grams: 12),
      ],
    ),
    (
      id: 'choclo_con_queso',
      name: 'Choclo sancochado con queso fresco',
      aliases: ['choclo con queso', 'maiz con queso'],
      ingredients: [
        (foodId: 'corn', grams: 180),
        (foodId: 'fresh_cheese', grams: 70),
      ],
    ),
    (
      id: 'quinua_manzana',
      name: 'Quinua con manzana y leche',
      aliases: ['quinua con manzana', 'desayuno de quinua'],
      ingredients: [
        (foodId: 'quinoa', grams: 140),
        (foodId: 'apple', grams: 90),
        (foodId: 'milk_whole', grams: 120),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'sudado_pescado',
      name: 'Sudado de pescado con yuca y arroz',
      aliases: ['sudado de pescado', 'pescado sudado'],
      ingredients: [
        (foodId: 'white_fish', grams: 180),
        (foodId: 'cassava', grams: 120),
        (foodId: 'rice', grams: 130),
        (foodId: 'tomato', grams: 65),
        (foodId: 'onion', grams: 45),
      ],
    ),
    (
      id: 'pachamanca_pollo',
      name: 'Plato tipo pachamanca de pollo y habas',
      aliases: ['pachamanca', 'pachamanca de pollo'],
      ingredients: [
        (foodId: 'chicken_thigh', grams: 160),
        (foodId: 'sweet_potato', grams: 110),
        (foodId: 'potato', grams: 100),
        (foodId: 'corn', grams: 80),
        (foodId: 'fresh_cheese', grams: 35),
      ],
    ),
    (
      id: 'huevos_tostada',
      name: 'Huevos revueltos con pan integral',
      aliases: ['huevos revueltos', 'huevo con pan', 'desayuno de huevos'],
      ingredients: [
        (foodId: 'egg_scrambled', grams: 120),
        (foodId: 'whole_bread', grams: 60),
        (foodId: 'avocado', grams: 40),
      ],
    ),
    (
      id: 'avena_platano',
      name: 'Avena con plátano y maní',
      aliases: ['avena con platano', 'bowl de avena', 'porridge de avena'],
      ingredients: [
        (foodId: 'oats', grams: 55),
        (foodId: 'milk_skim', grams: 220),
        (foodId: 'banana', grams: 110),
        (foodId: 'peanut_butter', grams: 15),
      ],
    ),
    (
      id: 'pechuga_ensalada',
      name: 'Pechuga a la plancha con arroz y ensalada',
      aliases: [
        'pechuga con ensalada',
        'pollo con ensalada',
        'almuerzo fitness',
      ],
      ingredients: [
        (foodId: 'chicken', grams: 160),
        (foodId: 'brown_rice', grams: 150),
        (foodId: 'lettuce', grams: 70),
        (foodId: 'tomato', grams: 70),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'bowl_salmon',
      name: 'Bowl de salmón, arroz y palta',
      aliases: ['bowl de salmon', 'poke de salmon', 'salmon con arroz'],
      ingredients: [
        (foodId: 'salmon', grams: 140),
        (foodId: 'rice', grams: 150),
        (foodId: 'avocado', grams: 60),
        (foodId: 'cucumber', grams: 50),
      ],
    ),
    (
      id: 'pasta_carne',
      name: 'Pasta con salsa de tomate y carne',
      aliases: ['pasta bolonesa', 'fideos con carne', 'tallarines rojos'],
      ingredients: [
        (foodId: 'pasta', grams: 180),
        (foodId: 'ground_beef', grams: 120),
        (foodId: 'tomato_sauce', grams: 90),
      ],
    ),
    (
      id: 'yogur_fruta_avena',
      name: 'Yogur griego con fresas y avena',
      aliases: ['yogur con fruta', 'yogurt con avena', 'parfait'],
      ingredients: [
        (foodId: 'greek_yogurt', grams: 170),
        (foodId: 'strawberries', grams: 80),
        (foodId: 'oats', grams: 30),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'tacos_pollo',
      name: 'Tacos de pollo con palta',
      aliases: ['tacos de pollo', 'fajitas de pollo', 'wraps de pollo'],
      ingredients: [
        (foodId: 'chicken', grams: 140),
        (foodId: 'corn_tortilla', grams: 90),
        (foodId: 'avocado', grams: 50),
        (foodId: 'tomato', grams: 50),
      ],
    ),
    (
      id: 'sandwich_pavo',
      name: 'Sándwich integral de pavo y queso',
      aliases: ['sandwich de pavo', 'pan con pavo', 'tostada de pavo'],
      ingredients: [
        (foodId: 'whole_bread', grams: 65),
        (foodId: 'turkey_breast', grams: 90),
        (foodId: 'fresh_cheese', grams: 35),
        (foodId: 'tomato', grams: 40),
      ],
    ),
    (
      id: 'batido_proteina',
      name: 'Batido de proteína con plátano y avena',
      aliases: ['batido de proteina', 'licuado de proteina', 'shake proteico'],
      ingredients: [
        (foodId: 'whey_protein', grams: 30),
        (foodId: 'banana', grams: 110),
        (foodId: 'oats', grams: 30),
        (foodId: 'milk_skim', grams: 250),
      ],
    ),
    (
      id: 'lentejas_huevo',
      name: 'Arroz con lentejas y huevo',
      aliases: ['lentejas con arroz', 'menestra con huevo'],
      ingredients: [
        (foodId: 'lentil', grams: 160),
        (foodId: 'rice', grams: 140),
        (foodId: 'egg', grams: 100),
      ],
    ),
    (
      id: 'bife_papa',
      name: 'Carne asada con papa y ensalada',
      aliases: ['bife con papa', 'carne con papas', 'filete de res'],
      ingredients: [
        (foodId: 'beef_lean', grams: 160),
        (foodId: 'potato', grams: 170),
        (foodId: 'lettuce', grams: 60),
        (foodId: 'tomato', grams: 60),
      ],
    ),
    (
      id: 'quinoa_camaron',
      name: 'Quinoa salteada con camarones',
      aliases: ['quinoa con camarones', 'camarones con quinoa'],
      ingredients: [
        (foodId: 'quinoa', grams: 160),
        (foodId: 'shrimp', grams: 130),
        (foodId: 'broccoli', grams: 90),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'tortilla_espinaca',
      name: 'Tortilla de huevo con espinaca y queso',
      aliases: ['omelette de espinaca', 'tortilla de espinaca'],
      ingredients: [
        (foodId: 'egg', grams: 150),
        (foodId: 'spinach', grams: 60),
        (foodId: 'fresh_cheese', grams: 35),
      ],
    ),
    (
      id: 'ensalada_cesar',
      name: 'Ensalada César con pollo y pan',
      aliases: ['ensalada cesar', 'ensalada de pollo'],
      ingredients: [
        (foodId: 'chicken', grams: 140),
        (foodId: 'lettuce', grams: 90),
        (foodId: 'tomato', grams: 60),
        (foodId: 'fresh_cheese', grams: 30),
        (foodId: 'whole_bread', grams: 35),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'pollo_pure',
      name: 'Pechuga de pollo con puré de papa',
      aliases: ['pollo con pure', 'pechuga con pure'],
      ingredients: [
        (foodId: 'chicken', grams: 155),
        (foodId: 'potato', grams: 200),
        (foodId: 'butter', grams: 10),
        (foodId: 'milk_skim', grams: 50),
      ],
    ),
    (
      id: 'pescado_horno',
      name: 'Filete de pescado con camote y brócoli',
      aliases: [
        'pescado al horno',
        'pescado con brocoli',
        'pescado con camote',
      ],
      ingredients: [
        (foodId: 'white_fish', grams: 170),
        (foodId: 'sweet_potato', grams: 140),
        (foodId: 'broccoli', grams: 100),
        (foodId: 'olive_oil', grams: 8),
        (foodId: 'lemon_juice', grams: 20),
      ],
    ),
    (
      id: 'tostada_palta_huevo',
      name: 'Tostadas integrales con palta y huevo',
      aliases: ['tostada con palta', 'toast de aguacate'],
      ingredients: [
        (foodId: 'whole_bread', grams: 70),
        (foodId: 'avocado', grams: 70),
        (foodId: 'egg', grams: 100),
      ],
    ),
    (
      id: 'panqueques_avena',
      name: 'Panqueques de avena y plátano',
      aliases: [
        'panqueques de avena',
        'hotcakes de avena',
        'tortitas de avena',
      ],
      ingredients: [
        (foodId: 'oats', grams: 55),
        (foodId: 'egg', grams: 100),
        (foodId: 'banana', grams: 105),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'bowl_atun',
      name: 'Bowl de atún con arroz, palta y pepino',
      aliases: ['bowl de atun', 'ensalada de atun con arroz', 'atun con arroz'],
      ingredients: [
        (foodId: 'tuna_water', grams: 130),
        (foodId: 'rice', grams: 140),
        (foodId: 'avocado', grams: 55),
        (foodId: 'cucumber', grams: 60),
        (foodId: 'tomato', grams: 50),
      ],
    ),
    (
      id: 'seco_cabrito',
      name: 'Seco de cabrito norteño con frejoles y yuca',
      aliases: [
        'seco de cabrito',
        'cabrito a la nortena',
        'cabrito con frejoles',
      ],
      ingredients: [
        (foodId: 'cabrito_carne', grams: 165),
        (foodId: 'frejol_canario', grams: 150),
        (foodId: 'cassava', grams: 110),
        (foodId: 'rice', grams: 130),
        (foodId: 'culantro', grams: 20),
        (foodId: 'chicha_jora', grams: 40),
      ],
    ),
    (
      id: 'arroz_con_pato',
      name: 'Arroz con pato a la chiclayana',
      aliases: ['arroz con pato', 'pato con arroz'],
      ingredients: [
        (foodId: 'pato_asado', grams: 170),
        (foodId: 'rice', grams: 180),
        (foodId: 'culantro', grams: 25),
        (foodId: 'corn', grams: 40),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'ocopa_arequipena',
      name: 'Ocopa arequipeña clásica',
      aliases: ['ocopa', 'ocopa arequipena', 'papa a la ocopa'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 180),
        (foodId: 'salsa_ocopa', grams: 75),
        (foodId: 'egg', grams: 28),
        (foodId: 'aceituna', grams: 12),
      ],
    ),
    (
      id: 'rocoto_relleno',
      name: 'Rocoto relleno arequipeño con pastel de papa',
      aliases: ['rocoto relleno', 'rocoto arequipeno'],
      ingredients: [
        (foodId: 'rocoto', grams: 90),
        (foodId: 'ground_beef', grams: 130),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'potato', grams: 140),
        (foodId: 'peanut', grams: 12),
        (foodId: 'leche_evaporada', grams: 45),
      ],
    ),
    (
      id: 'cau_cau',
      name: 'Cau cau de mondongo con arroz',
      aliases: ['cau cau', 'caucau'],
      ingredients: [
        (foodId: 'mondongo', grams: 150),
        (foodId: 'potato', grams: 150),
        (foodId: 'rice', grams: 140),
        (foodId: 'aji_amarillo', grams: 20),
        (foodId: 'onion', grams: 35),
      ],
    ),
    (
      id: 'carapulcra_sopa_seca',
      name: 'Carapulcra chinchana con sopa seca',
      aliases: ['sopa seca', 'carapulcra con tallarines', 'manchapecho'],
      ingredients: [
        (foodId: 'papa_seca', grams: 140),
        (foodId: 'pork_loin', grams: 120),
        (foodId: 'pasta', grams: 160),
        (foodId: 'peanut', grams: 15),
        (foodId: 'albahaca', grams: 15),
      ],
    ),
    (
      id: 'escabeche_pescado',
      name: 'Escabeche de bonito con camote',
      aliases: ['escabeche de pescado', 'escabeche de bonito'],
      ingredients: [
        (foodId: 'bonito', grams: 165),
        (foodId: 'onion', grams: 95),
        (foodId: 'sweet_potato', grams: 120),
        (foodId: 'aji_amarillo', grams: 25),
        (foodId: 'aceituna', grams: 14),
      ],
    ),
    (
      id: 'adobo_arequipeno',
      name: 'Adobo arequipeño de cerdo con pan',
      aliases: ['adobo arequipeno', 'adobo de cerdo'],
      ingredients: [
        (foodId: 'pork_loin', grams: 170),
        (foodId: 'chicha_jora', grams: 80),
        (foodId: 'onion', grams: 70),
        (foodId: 'rocoto', grams: 18),
        (foodId: 'pan_frances', grams: 70),
      ],
    ),
    (
      id: 'arroz_tapado',
      name: 'Arroz tapado criollo de carne y huevo',
      aliases: ['arroz tapado', 'tapado de carne'],
      ingredients: [
        (foodId: 'rice', grams: 180),
        (foodId: 'ground_beef', grams: 125),
        (foodId: 'onion', grams: 40),
        (foodId: 'egg', grams: 50),
        (foodId: 'aceituna', grams: 12),
      ],
    ),
    (
      id: 'tallarin_saltado_criollo',
      name: 'Tallarín saltado criollo de carne',
      aliases: ['tallarin saltado', 'tallarines saltados criollos'],
      ingredients: [
        (foodId: 'pasta', grams: 200),
        (foodId: 'beef_lean', grams: 140),
        (foodId: 'tomato', grams: 65),
        (foodId: 'onion', grams: 55),
        (foodId: 'salsa_soya', grams: 15),
      ],
    ),
    (
      id: 'causa_atun',
      name: 'Causa de atún y palta',
      aliases: ['causa de atun', 'causa con atun'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 195),
        (foodId: 'tuna_water', grams: 110),
        (foodId: 'avocado', grams: 55),
        (foodId: 'mayonesa_ligera', grams: 22),
        (foodId: 'lemon_juice', grams: 15),
      ],
    ),
    (
      id: 'sangrecita_yuca',
      name: 'Sangrecita criolla con yuca y pan',
      aliases: ['sangrecita', 'sangrecita con yuca', 'pan con sangrecita'],
      ingredients: [
        (foodId: 'sangrecita', grams: 130),
        (foodId: 'cassava', grams: 120),
        (foodId: 'onion', grams: 35),
        (foodId: 'aji_amarillo', grams: 15),
      ],
    ),
    (
      id: 'higado_encebollado',
      name: 'Hígado encebollado con papa y arroz',
      aliases: ['higado encebollado', 'higadito con yuca'],
      ingredients: [
        (foodId: 'higado_res', grams: 150),
        (foodId: 'onion', grams: 80),
        (foodId: 'potato', grams: 120),
        (foodId: 'rice', grams: 130),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'papa_rellena',
      name: 'Papa rellena criolla con salsa criolla',
      aliases: ['papa rellena', 'papa rellena peruana'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 210),
        (foodId: 'ground_beef', grams: 90),
        (foodId: 'egg', grams: 25),
        (foodId: 'olive_oil', grams: 12),
        (foodId: 'salsa_criolla', grams: 40),
      ],
    ),
    (
      id: 'pan_pejerrey',
      name: 'Pan con pejerrey arrebozado y salsa criolla',
      aliases: ['pan con pejerrey', 'sanguche de pejerrey'],
      ingredients: [
        (foodId: 'pan_frances', grams: 75),
        (foodId: 'pejerrey', grams: 110),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'ceviche_mixto',
      name: 'Ceviche mixto marino completo',
      aliases: ['ceviche mixto', 'cebiche mixto'],
      ingredients: [
        (foodId: 'white_fish', grams: 130),
        (foodId: 'pota', grams: 60),
        (foodId: 'camarones', grams: 50),
        (foodId: 'sweet_potato', grams: 95),
        (foodId: 'corn', grams: 65),
        (foodId: 'cancha_serrana', grams: 25),
        (foodId: 'lemon_juice', grams: 45),
      ],
    ),
    (
      id: 'arroz_mariscos',
      name: 'Arroz con mariscos y salsa criolla',
      aliases: ['arroz con mariscos', 'arroz marino'],
      ingredients: [
        (foodId: 'rice', grams: 190),
        (foodId: 'pota', grams: 75),
        (foodId: 'camarones', grams: 65),
        (foodId: 'aji_amarillo', grams: 25),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'jalea_mixta',
      name: 'Jalea mixta de pescado, pota y yuca',
      aliases: ['jalea mixta', 'jalea de pescado', 'chicharron de pescado'],
      ingredients: [
        (foodId: 'white_fish', grams: 150),
        (foodId: 'pota', grams: 80),
        (foodId: 'cassava', grams: 120),
        (foodId: 'olive_oil', grams: 14),
        (foodId: 'salsa_criolla', grams: 50),
      ],
    ),
    (
      id: 'parihuela',
      name: 'Parihuela concentrada de pescado y mariscos',
      aliases: ['parihuela', 'sopa parihuela'],
      ingredients: [
        (foodId: 'white_fish', grams: 140),
        (foodId: 'pota', grams: 60),
        (foodId: 'camarones', grams: 55),
        (foodId: 'caldo_oscuro', grams: 260),
        (foodId: 'aji_amarillo', grams: 20),
      ],
    ),
    (
      id: 'chupe_camarones',
      name: 'Chupe de camarones arequipeño',
      aliases: ['chupe de camarones', 'chupe peruano'],
      ingredients: [
        (foodId: 'camarones', grams: 130),
        (foodId: 'caldo_oscuro', grams: 240),
        (foodId: 'papa_amarilla', grams: 130),
        (foodId: 'fresh_cheese', grams: 45),
        (foodId: 'leche_evaporada', grams: 60),
        (foodId: 'egg', grams: 50),
      ],
    ),
    (
      id: 'leche_tigre',
      name: 'Leche de tigre clásica con choclo y cancha',
      aliases: ['leche de tigre'],
      ingredients: [
        (foodId: 'white_fish', grams: 95),
        (foodId: 'lemon_juice', grams: 65),
        (foodId: 'corn', grams: 50),
        (foodId: 'cancha_serrana', grams: 35),
        (foodId: 'rocoto', grams: 12),
      ],
    ),
    (
      id: 'chaufa_mixto',
      name: 'Arroz chaufa mixto (pollo y chancho)',
      aliases: ['chaufa mixto', 'arroz chaufa mixto'],
      ingredients: [
        (foodId: 'rice', grams: 200),
        (foodId: 'chicken', grams: 90),
        (foodId: 'pork_loin', grams: 70),
        (foodId: 'egg_scrambled', grams: 55),
        (foodId: 'salsa_soya', grams: 22),
        (foodId: 'kion', grams: 6),
      ],
    ),
    (
      id: 'aeropuerto_chifa',
      name: 'Aeropuerto chifa (chaufa + tallarín + wantán)',
      aliases: ['aeropuerto', 'aeropuerto chifa'],
      ingredients: [
        (foodId: 'rice', grams: 170),
        (foodId: 'fideos_chinos', grams: 130),
        (foodId: 'chicken', grams: 110),
        (foodId: 'egg_scrambled', grams: 50),
        (foodId: 'wantan_masa', grams: 45),
        (foodId: 'salsa_soya', grams: 20),
      ],
    ),
    (
      id: 'pollo_tipakay',
      name: 'Pollo tipakay con arroz chaufa',
      aliases: ['tipakay', 'pollo tipakay', 'chi jau kay'],
      ingredients: [
        (foodId: 'chicken', grams: 160),
        (foodId: 'rice', grams: 170),
        (foodId: 'bell_pepper', grams: 50),
        (foodId: 'salsa_soya', grams: 18),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'sopa_wantan',
      name: 'Sopa wantán especial con fideos y pollo',
      aliases: ['sopa wantan', 'wantan sopa'],
      ingredients: [
        (foodId: 'chicken_soup', grams: 300),
        (foodId: 'wantan_masa', grams: 65),
        (foodId: 'fideos_chinos', grams: 90),
        (foodId: 'chicken', grams: 80),
        (foodId: 'spinach', grams: 35),
      ],
    ),
    (
      id: 'trucha_andina',
      name: 'Trucha a la plancha con mote y ensalada',
      aliases: ['trucha frita', 'trucha a la plancha', 'trucha con papa'],
      ingredients: [
        (foodId: 'trucha', grams: 185),
        (foodId: 'mote_cocido', grams: 120),
        (foodId: 'potato', grams: 110),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'solterito_arequipeno',
      name: 'Solterito arequipeño de queso, habas y choclo',
      aliases: ['solterito', 'solterito arequipeno'],
      ingredients: [
        (foodId: 'queso_paria', grams: 75),
        (foodId: 'habas_cocidas', grams: 80),
        (foodId: 'corn', grams: 75),
        (foodId: 'tomato', grams: 65),
        (foodId: 'onion', grams: 45),
        (foodId: 'aceituna', grams: 18),
      ],
    ),
    (
      id: 'locro_zapallo',
      name: 'Locro de zapallo con queso fresco y arroz',
      aliases: ['locro de zapallo', 'locro'],
      ingredients: [
        (foodId: 'zapallo_macre', grams: 220),
        (foodId: 'papa_amarilla', grams: 110),
        (foodId: 'fresh_cheese', grams: 55),
        (foodId: 'rice', grams: 130),
        (foodId: 'habas_cocidas', grams: 45),
      ],
    ),
    (
      id: 'juane_gallina',
      name: 'Juane amazónico de arroz, gallina y huevo',
      aliases: ['juane', 'juane de gallina', 'juane amazonico'],
      ingredients: [
        (foodId: 'rice', grams: 200),
        (foodId: 'chicken_thigh', grams: 135),
        (foodId: 'egg', grams: 55),
        (foodId: 'aceituna', grams: 14),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'tacacho_cecina',
      name: 'Tacacho con cecina y chorizo amazónico',
      aliases: ['tacacho con cecina', 'tacacho', 'cecina con tacacho'],
      ingredients: [
        (foodId: 'tacacho', grams: 185),
        (foodId: 'cecina', grams: 120),
        (foodId: 'chorizo_amazonico', grams: 75),
        (foodId: 'salsa_criolla', grams: 40),
      ],
    ),
    (
      id: 'cuy_chactado',
      name: 'Cuy asado andino con papa y mote',
      aliases: ['cuy chactado', 'cuy al horno', 'cuy'],
      ingredients: [
        (foodId: 'cuy_carne', grams: 180),
        (foodId: 'potato', grams: 150),
        (foodId: 'mote_cocido', grams: 90),
        (foodId: 'rocoto', grams: 15),
      ],
    ),
    (
      id: 'aguadito_pollo',
      name: 'Aguadito de pollo con arroz y culantro',
      aliases: ['aguadito', 'aguadito de pollo'],
      ingredients: [
        (foodId: 'chicken_soup', grams: 260),
        (foodId: 'chicken_thigh', grams: 120),
        (foodId: 'rice', grams: 110),
        (foodId: 'papa_amarilla', grams: 90),
        (foodId: 'culantro', grams: 20),
      ],
    ),
    (
      id: 'quinua_tarwi_bowl',
      name: 'Bowl andino de quinua, tarwi y queso',
      aliases: ['tarwi con quinua', 'chocho con quinua', 'cebiche de chocho'],
      ingredients: [
        (foodId: 'tarwi', grams: 140),
        (foodId: 'quinoa', grams: 130),
        (foodId: 'corn', grams: 60),
        (foodId: 'queso_paria', grams: 40),
        (foodId: 'salsa_criolla', grams: 40),
      ],
    ),
    (
      id: 'combinado_postre',
      name: 'Combinado (arroz con leche + mazamorra morada)',
      aliases: [
        'combinado',
        'mazamorra con arroz con leche',
        'mazamorra morada',
      ],
      ingredients: [
        (foodId: 'mazamorra_morada', grams: 120),
        (foodId: 'arroz_con_leche', grams: 120),
      ],
    ),
    (
      id: 'picarones_porcion',
      name: 'Porción de picarones con miel de chancaca',
      aliases: ['picarones', 'picarones peruanos'],
      ingredients: [
        (foodId: 'picarones', grams: 150),
        (foodId: 'honey', grams: 15),
      ],
    ),
    (
      id: 'lucuma_leche',
      name: 'Batido cremoso de lúcuma con leche',
      aliases: ['jugo de lucuma', 'batido de lucuma'],
      ingredients: [
        (foodId: 'lucuma', grams: 120),
        (foodId: 'milk_whole', grams: 220),
        (foodId: 'sugar', grams: 8),
      ],
    ),
    (
      id: 'chocolatada_paneton',
      name: 'Chocolatada caliente con tajada de panetón',
      aliases: ['chocolatada con paneton', 'paneton con chocolate'],
      ingredients: [
        (foodId: 'chocolatada', grams: 240),
        (foodId: 'paneton', grams: 95),
      ],
    ),
    (
      id: 'desayuno_quinua_pan_pollo',
      name: 'Quinua tibia con pan con pollo deshilachado',
      aliases: ['pan con pollo', 'quinua con pan con pollo'],
      ingredients: [
        (foodId: 'quinoa', grams: 150),
        (foodId: 'pan_frances', grams: 65),
        (foodId: 'chicken', grams: 85),
        (foodId: 'mayonesa_ligera', grams: 15),
        (foodId: 'lettuce', grams: 15),
      ],
    ),
    (
      id: 'pan_jamon_pais',
      name: 'Butifarra limeña (pan con jamón del país y criolla)',
      aliases: ['butifarra', 'pan con jamon del pais'],
      ingredients: [
        (foodId: 'pan_frances', grams: 75),
        (foodId: 'chicharron_prensado', grams: 85),
        (foodId: 'salsa_criolla', grams: 35),
        (foodId: 'lettuce', grams: 15),
      ],
    ),
    (
      id: 'salchipapa_clasica',
      name: 'Salchipapa clásica con papas fritas',
      aliases: ['salchipapa', 'salchipapas'],
      ingredients: [
        (foodId: 'papa_frita', grams: 190),
        (foodId: 'salchicha', grams: 95),
        (foodId: 'crema_tartara', grams: 20),
      ],
    ),
    (
      id: 'mostrito_pollo',
      name: 'Mostrito (pollo a la brasa, arroz chaufa y papas)',
      aliases: ['mostrito', 'monstrito'],
      ingredients: [
        (foodId: 'pollo_brasa', grams: 185),
        (foodId: 'rice', grams: 170),
        (foodId: 'egg_scrambled', grams: 40),
        (foodId: 'salsa_soya', grams: 14),
        (foodId: 'papa_frita', grams: 120),
        (foodId: 'crema_tartara', grams: 18),
      ],
    ),
    (
      id: 'chanfainita_mote',
      name: 'Chanfainita limeña con mote y papa',
      aliases: ['chanfainita', 'chanfainita con mote'],
      ingredients: [
        (foodId: 'bofe_cocido', grams: 150),
        (foodId: 'potato', grams: 140),
        (foodId: 'mote_cocido', grams: 110),
        (foodId: 'aji_amarillo', grams: 18),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'chicharron_pota',
      name: 'Chicharrón de pota con yuca y salsa criolla',
      aliases: ['chicharron de pota', 'pota frita'],
      ingredients: [
        (foodId: 'pota', grams: 165),
        (foodId: 'cassava', grams: 130),
        (foodId: 'salsa_criolla', grams: 50),
        (foodId: 'crema_tartara', grams: 20),
      ],
    ),
    (
      id: 'choritos_chalaca',
      name: 'Choritos a la chalaca con choclo y cancha',
      aliases: ['choritos a la chalaca', 'choros a la chalaca'],
      ingredients: [
        (foodId: 'choros_cocidos', grams: 160),
        (foodId: 'salsa_criolla', grams: 80),
        (foodId: 'corn', grams: 65),
        (foodId: 'cancha_serrana', grams: 35),
        (foodId: 'lemon_juice', grams: 25),
      ],
    ),
    (
      id: 'arroz_chaufa_mariscos',
      name: 'Arroz chaufa de mariscos (langostinos y pota)',
      aliases: ['chaufa de mariscos', 'arroz chaufa marino'],
      ingredients: [
        (foodId: 'rice', grams: 210),
        (foodId: 'camarones', grams: 85),
        (foodId: 'pota', grams: 80),
        (foodId: 'egg_scrambled', grams: 50),
        (foodId: 'salsa_soya', grams: 20),
        (foodId: 'kion', grams: 6),
      ],
    ),
    (
      id: 'jurel_plancha_menestra',
      name: 'Jurel a la plancha con lentejas y arroz',
      aliases: ['jurel con lentejas', 'jurel a la plancha con arroz'],
      ingredients: [
        (foodId: 'jurel_asado', grams: 180),
        (foodId: 'lentil', grams: 140),
        (foodId: 'rice', grams: 140),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'caballa_papa_sancochada',
      name: 'Caballa al horno con papa, choclo y criolla',
      aliases: ['caballa al horno', 'caballa con papa'],
      ingredients: [
        (foodId: 'caballa', grams: 175),
        (foodId: 'potato', grams: 150),
        (foodId: 'corn', grams: 80),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'mollejitas_parrilla',
      name: 'Mollejitas a la parrilla con papa dorada',
      aliases: ['mollejitas', 'mollejitas a la parrilla'],
      ingredients: [
        (foodId: 'mollejita_pollo', grams: 165),
        (foodId: 'papa_amarilla', grams: 150),
        (foodId: 'culantro', grams: 10),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'anticuchos_pancita',
      name: 'Combinado de anticuchos, rachi y choclo',
      aliases: ['anticucho con rachi', 'anticucho con pancita'],
      ingredients: [
        (foodId: 'corazon_res', grams: 130),
        (foodId: 'tripa_pancita', grams: 90),
        (foodId: 'papa_amarilla', grams: 140),
        (foodId: 'corn', grams: 85),
        (foodId: 'rocoto', grams: 14),
      ],
    ),
    (
      id: 'pastel_papa',
      name: 'Pastel de papa arequipeño gratinado',
      aliases: ['pastel de papa', 'pastel de papa arequipeno'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 220),
        (foodId: 'leche_evaporada', grams: 65),
        (foodId: 'fresh_cheese', grams: 60),
        (foodId: 'egg', grams: 45),
        (foodId: 'butter', grams: 10),
      ],
    ),
    (
      id: 'quinua_leche_maca',
      name: 'Desayuno de quinua con maca, leche y manzana',
      aliases: ['quinua con maca', 'desayuno de maca y quinua'],
      ingredients: [
        (foodId: 'quinoa', grams: 150),
        (foodId: 'maca_cocida', grams: 60),
        (foodId: 'milk_whole', grams: 180),
        (foodId: 'apple', grams: 95),
      ],
    ),
    (
      id: 'emoliente_pan_palta',
      name: 'Emoliente tibio con pan francés y palta',
      aliases: ['emoliente con pan con palta', 'emoliente desayuno'],
      ingredients: [
        (foodId: 'emoliente', grams: 280),
        (foodId: 'pan_frances', grams: 65),
        (foodId: 'avocado', grams: 65),
      ],
    ),
    (
      id: 'emoliente_pan_huevo',
      name: 'Emoliente tibio con pan francés y huevo revuelto',
      aliases: ['emoliente con pan con huevo'],
      ingredients: [
        (foodId: 'emoliente', grams: 280),
        (foodId: 'pan_frances', grams: 65),
        (foodId: 'egg_scrambled', grams: 95),
      ],
    ),
    (
      id: 'cafe_ciabatta_pavo',
      name: 'Café con leche y ciabatta de pavo y queso',
      aliases: ['sandwich ciabatta de pavo', 'cafe con pan ciabatta'],
      ingredients: [
        (foodId: 'coffee_milk', grams: 240),
        (foodId: 'pan_ciabatta', grams: 80),
        (foodId: 'jamon_pavo', grams: 65),
        (foodId: 'queso_edam', grams: 25),
        (foodId: 'tomato', grams: 35),
      ],
    ),
    (
      id: 'yogur_granola_arandanos',
      name: 'Bowl de yogurt griego, granola y arándanos',
      aliases: ['yogurt con granola', 'granola con arandanos'],
      ingredients: [
        (foodId: 'greek_yogurt', grams: 170),
        (foodId: 'granola', grams: 45),
        (foodId: 'blueberries', grams: 50),
        (foodId: 'strawberries', grams: 50),
      ],
    ),
    (
      id: 'yogurt_bebible_platano_sacha',
      name: 'Merienda de yogurt bebible, plátano y sacha inchi',
      aliases: ['yogurt bebible con platano', 'sacha inchi snack'],
      ingredients: [
        (foodId: 'yogurt_bebible', grams: 220),
        (foodId: 'banana', grams: 115),
        (foodId: 'sacha_inchi', grams: 25),
      ],
    ),
    (
      id: 'arroz_con_leche_clasico',
      name: 'Arroz con leche peruano con leche condensada',
      aliases: ['arroz con leche clasico'],
      ingredients: [
        (foodId: 'arroz_con_leche', grams: 170),
        (foodId: 'leche_condensada', grams: 25),
      ],
    ),
    (
      id: 'humita_cafe',
      name: 'Humita andina con café con leche',
      aliases: ['humita con cafe', 'humita dulce'],
      ingredients: [
        (foodId: 'humita', grams: 155),
        (foodId: 'coffee_milk', grams: 220),
      ],
    ),
    (
      id: 'tamal_chicharron_camote',
      name: 'Desayuno criollo (tamal, chicharrón y camote)',
      aliases: ['tamal con chicharron', 'desayuno criollo peruano'],
      ingredients: [
        (foodId: 'tamal_masa', grams: 130),
        (foodId: 'chicharron_cerdo', grams: 95),
        (foodId: 'sweet_potato', grams: 90),
        (foodId: 'salsa_criolla', grams: 40),
      ],
    ),
    (
      id: 'batido_hipercalorico_avena_mani',
      name: 'Batido de proteína, avena, plátano y maní',
      aliases: ['batido hipercalorico', 'licuado proteina avena mani'],
      ingredients: [
        (foodId: 'whey_protein', grams: 32),
        (foodId: 'milk_skim', grams: 280),
        (foodId: 'oats', grams: 45),
        (foodId: 'banana', grams: 120),
        (foodId: 'peanut_butter', grams: 20),
      ],
    ),
    (
      id: 'ensalada_atun_arvejas',
      name: 'Ensalada proteica de atún, palta y arvejas',
      aliases: ['ensalada de atun y palta', 'atun con arvejas'],
      ingredients: [
        (foodId: 'tuna_water', grams: 140),
        (foodId: 'avocado', grams: 80),
        (foodId: 'arvejas_cocidas', grams: 65),
        (foodId: 'tomato', grams: 75),
        (foodId: 'lettuce', grams: 70),
        (foodId: 'vinagreta_limon', grams: 14),
      ],
    ),
    (
      id: 'ciabatta_pavo_palta',
      name: 'Sándwich ciabatta de pavo, palta y vainitas',
      aliases: ['ciabatta de pavo y palta'],
      ingredients: [
        (foodId: 'pan_ciabatta', grams: 85),
        (foodId: 'turkey_breast', grams: 110),
        (foodId: 'avocado', grams: 60),
        (foodId: 'vainitas', grams: 50),
      ],
    ),
    (
      id: 'seco_de_carne',
      name: 'Seco de res a la norteña con arroz y frejol',
      aliases: ['seco de carne', 'seco de res con frejoles'],
      ingredients: [
        (foodId: 'beef_lean', grams: 150),
        (foodId: 'rice', grams: 150),
        (foodId: 'frejol_canario', grams: 110),
        (foodId: 'culantro', grams: 18),
        (foodId: 'chicha_jora', grams: 35),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'pescado_chorrillana',
      name: 'Pescado a la chorrillana con arroz',
      aliases: ['pescado a la chorrillana', 'filete a la chorrillana'],
      ingredients: [
        (foodId: 'filete_perico', grams: 170),
        (foodId: 'onion', grams: 75),
        (foodId: 'tomato', grams: 70),
        (foodId: 'rice', grams: 150),
        (foodId: 'aji_amarillo', grams: 15),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'trucha_plancha_ensalada',
      name: 'Trucha a la plancha con papas y ensalada',
      aliases: ['trucha a la plancha', 'trucha con ensalada'],
      ingredients: [
        (foodId: 'trucha', grams: 180),
        (foodId: 'papa_amarilla', grams: 140),
        (foodId: 'lettuce', grams: 65),
        (foodId: 'tomato', grams: 65),
        (foodId: 'lemon_juice', grams: 15),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'sopa_criolla_res',
      name: 'Sopa criolla tradicional con huevo y fideos',
      aliases: ['sopa criolla', 'sopa a la minuta'],
      ingredients: [
        (foodId: 'beef_lean', grams: 110),
        (foodId: 'pasta', grams: 70),
        (foodId: 'egg_fried', grams: 50),
        (foodId: 'leche_evaporada', grams: 40),
        (foodId: 'caldo_oscuro', grams: 240),
        (foodId: 'pan_frances', grams: 30),
      ],
    ),
    (
      id: 'tacu_tacu_lomo',
      name: 'Tacu tacu con bistec montado y huevo',
      aliases: ['tacu tacu con bistec', 'tacu tacu montado'],
      ingredients: [
        (foodId: 'rice', grams: 120),
        (foodId: 'frejol_canario', grams: 130),
        (foodId: 'carne_bistec', grams: 150),
        (foodId: 'egg_fried', grams: 50),
        (foodId: 'plantain_cooked', grams: 70),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'tortilla_claras_champinones',
      name: 'Tortilla de claras, huevo y champiñones',
      aliases: ['omelette de champinones', 'tortilla de claras y hongos'],
      ingredients: [
        (foodId: 'clara_huevo', grams: 165),
        (foodId: 'egg', grams: 50),
        (foodId: 'champinones_salteados', grams: 80),
        (foodId: 'spinach', grams: 50),
        (foodId: 'olive_oil', grams: 5),
      ],
    ),
    (
      id: 'pasta_pesto_pollo',
      name: 'Pasta integral al pesto con pollo y parmesano',
      aliases: ['tallarines al pesto con pollo', 'pasta al pesto'],
      ingredients: [
        (foodId: 'fideos_integrales', grams: 190),
        (foodId: 'chicken', grams: 150),
        (foodId: 'salsa_pesto', grams: 35),
        (foodId: 'queso_parmesano', grams: 15),
      ],
    ),
    (
      id: 'salmon_esparragos_camote',
      name: 'Salmón a la plancha con espárragos y camote',
      aliases: ['salmon con esparragos', 'salmon al horno con camote'],
      ingredients: [
        (foodId: 'salmon', grams: 170),
        (foodId: 'esparragos_cocidos', grams: 110),
        (foodId: 'camote_horneado', grams: 160),
        (foodId: 'olive_oil', grams: 6),
        (foodId: 'lemon_juice', grams: 12),
      ],
    ),
    (
      id: 'burrito_pollo_palta',
      name: 'Burrito de pollo, frejoles negros y palta',
      aliases: ['burrito de pollo', 'burrito proteico'],
      ingredients: [
        (foodId: 'wheat_tortilla', grams: 70),
        (foodId: 'chicken', grams: 140),
        (foodId: 'black_beans', grams: 90),
        (foodId: 'brown_rice', grams: 80),
        (foodId: 'avocado', grams: 60),
      ],
    ),
    (
      id: 'wrap_atun_palta',
      name: 'Wrap de atún, huevo y palta',
      aliases: ['wrap de atun', 'rollo de atun y palta'],
      ingredients: [
        (foodId: 'wheat_tortilla', grams: 60),
        (foodId: 'tuna_water', grams: 130),
        (foodId: 'avocado', grams: 60),
        (foodId: 'egg', grams: 50),
        (foodId: 'lettuce', grams: 45),
      ],
    ),
    (
      id: 'bowl_quinua_lomo',
      name: 'Bowl proteico de quinua, bistec y vegetales',
      aliases: ['bowl de quinua y carne', 'quinua con bistec'],
      ingredients: [
        (foodId: 'quinoa', grams: 160),
        (foodId: 'carne_bistec', grams: 150),
        (foodId: 'broccoli', grams: 90),
        (foodId: 'bell_pepper', grams: 50),
        (foodId: 'chimichurri', grams: 12),
      ],
    ),
    (
      id: 'pita_pollo_griego',
      name: 'Pan pita relleno de pollo, yogur griego y pepino',
      aliases: ['pita de pollo', 'sandwich pita saludable'],
      ingredients: [
        (foodId: 'pan_pita', grams: 65),
        (foodId: 'chicken', grams: 130),
        (foodId: 'greek_yogurt', grams: 50),
        (foodId: 'cucumber', grams: 55),
        (foodId: 'tomato', grams: 55),
      ],
    ),
    (
      id: 'tostadas_francesas_proteicas',
      name: 'Tostadas francesas de claras, frutos rojos y miel',
      aliases: ['tostadas francesas', 'french toast proteico'],
      ingredients: [
        (foodId: 'whole_bread', grams: 80),
        (foodId: 'clara_huevo', grams: 120),
        (foodId: 'milk_skim', grams: 60),
        (foodId: 'blueberries', grams: 60),
        (foodId: 'honey', grams: 12),
      ],
    ),
    (
      id: 'bowl_yogurt_kiwi_fresas',
      name: 'Bowl de yogur natural, kiwi, fresas y semillas',
      aliases: ['yogurt con kiwi y fresas', 'bowl de frutas con yogurt'],
      ingredients: [
        (foodId: 'yogurt_natural', grams: 200),
        (foodId: 'kiwi_fresco', grams: 85),
        (foodId: 'strawberries', grams: 90),
        (foodId: 'semillas_calabaza', grams: 15),
        (foodId: 'chia', grams: 10),
      ],
    ),
    (
      id: 'batido_algarrobina_platano',
      name: 'Batido de leche, plátano, avena y algarrobina',
      aliases: ['jugo especial con algarrobina', 'batido de algarrobina'],
      ingredients: [
        (foodId: 'milk_whole', grams: 250),
        (foodId: 'banana', grams: 115),
        (foodId: 'oats', grams: 35),
        (foodId: 'miel_algarrobina', grams: 20),
      ],
    ),
    (
      id: 'chuleta_camote_ensalada',
      name: 'Chuleta a la plancha con camote y vainitas',
      aliases: ['chuleta con camote', 'chuleta de cerdo saludable'],
      ingredients: [
        (foodId: 'chuleta_cerdo', grams: 165),
        (foodId: 'camote_horneado', grams: 180),
        (foodId: 'vainitas', grams: 100),
        (foodId: 'mostaza', grams: 10),
      ],
    ),
    (
      id: 'perico_plancha_menestra',
      name: 'Filete de perico con lentejas y arroz',
      aliases: ['perico con lentejas', 'pescado con menestra'],
      ingredients: [
        (foodId: 'filete_perico', grams: 175),
        (foodId: 'lentil', grams: 150),
        (foodId: 'rice', grams: 110),
        (foodId: 'salsa_criolla', grams: 45),
      ],
    ),
    (
      id: 'merluza_vapor_arroz_brocoli',
      name: 'Merluza al vapor con arroz integral y brócoli',
      aliases: ['merluza con arroz integral', 'pescado ligero con brocoli'],
      ingredients: [
        (foodId: 'merluza_cocida', grams: 180),
        (foodId: 'brown_rice', grams: 145),
        (foodId: 'broccoli', grams: 110),
        (foodId: 'olive_oil', grams: 8),
        (foodId: 'lemon_juice', grams: 10),
      ],
    ),
    (
      id: 'salteado_langostinos_quinua',
      name: 'Langostinos salteados con quinua y brócoli',
      aliases: ['langostinos con quinua', 'salteado de langostinos'],
      ingredients: [
        (foodId: 'langostinos_cocidos', grams: 160),
        (foodId: 'quinoa', grams: 160),
        (foodId: 'broccoli', grams: 95),
        (foodId: 'ajo_molido', grams: 6),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'coliflor_gratinada_pollo',
      name: 'Coliflor gratinada con pollo y mozzarella',
      aliases: ['coliflor gratinada con pollo', 'pastel de coliflor'],
      ingredients: [
        (foodId: 'coliflor_cocida', grams: 220),
        (foodId: 'chicken', grams: 150),
        (foodId: 'queso_mozzarella', grams: 45),
        (foodId: 'egg', grams: 50),
      ],
    ),
    (
      id: 'soya_saltada_arroz',
      name: 'Saltado vegetariano de soya con papa y arroz integral',
      aliases: ['saltado de soya', 'lomo saltado vegetariano'],
      ingredients: [
        (foodId: 'soya_texturizada', grams: 160),
        (foodId: 'potato', grams: 110),
        (foodId: 'brown_rice', grams: 140),
        (foodId: 'onion', grams: 60),
        (foodId: 'tomato', grams: 60),
        (foodId: 'salsa_soya', grams: 15),
      ],
    ),
    (
      id: 'ensalada_beterraga_huevo_queso',
      name: 'Ensalada de beterraga, papa, huevo y queso fresco',
      aliases: ['ensalada de beterraga', 'ensalada con remolacha y huevo'],
      ingredients: [
        (foodId: 'beterraga_cocida', grams: 130),
        (foodId: 'potato', grams: 110),
        (foodId: 'egg', grams: 100),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'vinagreta_limon', grams: 15),
      ],
    ),
    (
      id: 'pan_lomito_chimichurri',
      name: 'Sándwich ciabatta de bistec con chimichurri',
      aliases: ['sanguche de bistec', 'ciabatta de carne chimichurri'],
      ingredients: [
        (foodId: 'pan_ciabatta', grams: 90),
        (foodId: 'carne_bistec', grams: 140),
        (foodId: 'chimichurri', grams: 16),
        (foodId: 'tomato', grams: 50),
        (foodId: 'lettuce', grams: 35),
      ],
    ),
    (
      id: 'arepa_pollo_palta',
      name: 'Arepa rellena de pollo y palta (Reina Pepiada)',
      aliases: ['arepa reina pepiada', 'arepa de pollo y palta'],
      ingredients: [
        (foodId: 'arepa', grams: 120),
        (foodId: 'chicken', grams: 125),
        (foodId: 'avocado', grams: 70),
        (foodId: 'greek_yogurt', grams: 25),
      ],
    ),
    (
      id: 'batido_caseina_nocturno',
      name: 'Batido nocturno de caseína, bebida de almendra y chía',
      aliases: ['batido de caseina', 'batido nocturno'],
      ingredients: [
        (foodId: 'proteina_caseina', grams: 30),
        (foodId: 'bebida_almendra', grams: 280),
        (foodId: 'chia', grams: 12),
        (foodId: 'strawberries', grams: 65),
      ],
    ),
    (
      id: 'pollo_bbq_arroz_integral',
      name: 'Pollo a la barbacoa con arroz integral y zucchini',
      aliases: ['pollo bbq', 'pollo a la barbacoa'],
      ingredients: [
        (foodId: 'chicken', grams: 170),
        (foodId: 'salsa_barbecue', grams: 25),
        (foodId: 'brown_rice', grams: 150),
        (foodId: 'zucchini_calabacin', grams: 120),
      ],
    ),
  ];

  static const _condimentIds = <String>{
    'salsa_soya',
    'kion',
    'aji_amarillo',
    'rocoto',
    'culantro',
    'albahaca',
    'lemon_juice',
    'mayonesa_ligera',
    'olive_oil',
    'aceite_vegetal',
    'aceite_coco',
    'aceituna',
    'tomato_sauce',
    'honey',
    'butter',
    'salsa_criolla',
    'salsa_huancaina',
    'salsa_ocopa',
    'chicha_jora',
    'caldo_oscuro',
    'sugar',
    'crema_tartara',
    'vinagreta_limon',
    'leche_condensada',
    'manjar_blanco',
    'mermelada',
    'salsa_barbecue',
    'ketchup',
    'mostaza',
    'salsa_pesto',
    'salsa_golf',
    'aji_pollero',
    'chimichurri',
    'vinagre_balsamico',
    'ajo_molido',
    'perejil_fresco',
    'miel_algarrobina',
  };

  static String _ingredientRoleFor(String foodId) {
    if (_condimentIds.contains(foodId)) return 'Condimento';
    if (<String>{
      'chicken',
      'chicken_thigh',
      'beef_lean',
      'ground_beef',
      'pork_loin',
      'turkey_breast',
      'white_fish',
      'salmon',
      'tuna_water',
      'trucha',
      'pota',
      'pulpo',
      'camarones',
      'shrimp',
      'pejerrey',
      'bonito',
      'sangrecita',
      'mondongo',
      'higado_res',
      'corazon_res',
      'pollo_brasa',
      'chicharron_cerdo',
      'cecina',
      'chorizo_amazonico',
      'pato_asado',
      'cabrito_carne',
      'cuy_carne',
      'charqui',
      'egg',
      'egg_scrambled',
      'egg_fried',
      'fresh_cheese',
      'queso_paria',
      'tarwi',
      'tofu',
      'whey_protein',
      'salchicha',
      'jamon_pavo',
      'queso_edam',
      'jurel_asado',
      'anchoveta_salsa',
      'caballa',
      'conchas_abanico',
      'choros_cocidos',
      'mollejita_pollo',
      'bofe_cocido',
      'tripa_pancita',
      'chicharron_prensado',
      'kefir',
      'chuleta_cerdo',
      'carne_bistec',
      'lomito_ahumado',
      'langostinos_cocidos',
      'filete_perico',
      'merluza_cocida',
      'clara_huevo',
      'proteina_caseina',
      'soya_texturizada',
      'ricotta_requeson',
      'queso_parmesano',
      'queso_mozzarella',
    }.contains(foodId)) {
      return 'Proteína';
    }
    return 'Ingrediente';
  }

  static String _buildDishDescription(List<String> names) {
    if (names.isEmpty) {
      return 'Preparación compuesta con proporciones ajustables por ingrediente.';
    }
    if (names.length == 1) {
      return 'Preparación a base de ${names.first} con porción editable.';
    }
    final listed = names.length <= 5
        ? '${names.sublist(0, names.length - 1).join(', ')} y ${names.last}'
        : '${names.take(4).join(', ')} y ${names.length - 4} más';
    return 'Plato compuesto con $listed; ajusta cada ingrediente o condimento a tu gusto.';
  }

  static List<String> _tokenize(String input) {
    final norm = FoodSearchService.normalizeQuery(input);
    return norm
        .split(' ')
        .map((t) => t.trim())
        .where((t) => t.length >= 2 && !_stopwords.contains(t))
        .toList();
  }

  static FoodResult? _buildFromTemplate(
    _DishTemplate template,
    Map<String, CatalogEntry> catalog,
  ) {
    var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;
    final lines = <String>[];
    final names = <String>[];
    final structured = <FoodIngredient>[];
    for (final ing in template.ingredients) {
      final entry = catalog[ing.foodId];
      if (entry == null) continue;
      final scaled = entry.food.forPortion(ing.grams);
      kcal += scaled.calories;
      protein += scaled.protein;
      carbs += scaled.carbs;
      fat += scaled.fat;
      names.add(entry.food.name);
      lines.add(
        '${entry.food.name} · ${ing.grams.round()} g · ${scaled.calories} kcal',
      );
      structured.add(
        FoodIngredient(
          name: entry.food.name,
          grams: ing.grams,
          caloriesPer100g: entry.food.calories,
          proteinPer100g: entry.food.protein,
          carbsPer100g: entry.food.carbs,
          fatPer100g: entry.food.fat,
          role: _ingredientRoleFor(ing.foodId),
        ),
      );
    }
    if (lines.isEmpty || kcal <= 0) return null;
    return FoodResult(
      name: template.name,
      serving: 'porción',
      calories: kcal.roundToDouble(),
      protein: protein.roundToDouble(),
      carbs: carbs.roundToDouble(),
      fat: fat.roundToDouble(),
      source: 'Estimación RAG local',
      details: lines.join('\n'),
      description: _buildDishDescription(names),
      ingredients: List<FoodIngredient>.unmodifiable(structured),
    );
  }

  /// Exposes all verified composite dishes as searchable catalog entries for
  /// sub-10ms local search alongside raw ingredients.
  static List<CatalogEntry> catalogDishes(Map<String, CatalogEntry> catalog) =>
      [
        for (final template in _compoundDishes)
          if (_buildFromTemplate(template, catalog) case final built?)
            (food: built, aliases: template.aliases),
      ];

  Future<List<FoodResult>> suggestDishes([String query = '']) async {
    final catalog = await _loadCatalog();
    final tokens = _tokenize(query);
    if (tokens.isEmpty) {
      return [for (final t in _compoundDishes) ?_buildFromTemplate(t, catalog)];
    }
    final scored = <({double score, FoodResult food})>[];
    for (final template in _compoundDishes) {
      final hay = FoodSearchService.normalizeQuery(
        '${template.name} ${template.aliases.join(' ')}',
      );
      var hits = 0.0;
      for (final tok in tokens) {
        if (hay.contains(tok)) hits += 1.0;
      }
      if (hits == 0) continue;
      final built = _buildFromTemplate(template, catalog);
      if (built != null) scored.add((score: hits, food: built));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((s) => s.food).toList();
  }

  /// Parses natural Spanish descriptions such as "2 huevos con 100g de arroz y media palta"
  /// or dish prompts such as "ajÍ de gallina" grounded strictly against Helpy's local catalog.
  Future<FoodResult?> analyzePrompt(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.length < 2) return null;
    final catalog = await _loadCatalog();
    final normalized = FoodSearchService.normalizeQuery(trimmed);

    final hasExplicitList =
        RegExp(r'[,+]').hasMatch(trimmed) ||
        RegExp(r'\b\d+\s*(g|gr|kg|ml)\b').hasMatch(normalized);

    if (!hasExplicitList) {
      for (final template in _compoundDishes) {
        final nameNorm = FoodSearchService.normalizeQuery(template.name);
        if (normalized == nameNorm ||
            template.aliases.any(
              (a) =>
                  normalized == a ||
                  normalized.contains(a) ||
                  a.contains(normalized),
            )) {
          final dish = _buildFromTemplate(template, catalog);
          if (dish != null) return dish;
        }
      }
    }

    final clauses = trimmed
        .split(
          RegExp(
            r'\s*(?:,|;|\+|\by\b|\bcon\b|\bmás\b|\bmas\b)\s*',
            caseSensitive: false,
          ),
        )
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    if (clauses.isEmpty) return null;

    var totalKcal = 0.0;
    var totalProtein = 0.0;
    var totalCarbs = 0.0;
    var totalFat = 0.0;
    final matchedNames = <String>[];
    final detailLines = <String>[];
    final structured = <FoodIngredient>[];

    for (final clause in clauses) {
      final parsed = _parseClause(clause, catalog);
      if (parsed == null) continue;
      final scaled = parsed.entry.food.forPortion(parsed.grams);
      totalKcal += scaled.calories;
      totalProtein += scaled.protein;
      totalCarbs += scaled.carbs;
      totalFat += scaled.fat;
      matchedNames.add(parsed.entry.food.name);
      detailLines.add(
        '${parsed.entry.food.name} · ${parsed.grams.round()} g · ${scaled.calories} kcal',
      );
      structured.add(
        FoodIngredient(
          name: parsed.entry.food.name,
          grams: parsed.grams,
          caloriesPer100g: parsed.entry.food.calories,
          proteinPer100g: parsed.entry.food.protein,
          carbsPer100g: parsed.entry.food.carbs,
          fatPer100g: parsed.entry.food.fat,
          role: _ingredientRoleFor(parsed.foodId),
        ),
      );
    }

    if (detailLines.isEmpty) {
      final dishes = await suggestDishes(trimmed);
      return dishes.firstOrNull;
    }

    final displayName = matchedNames.length == 1
        ? matchedNames.first
        : matchedNames.take(3).join(' + ');

    return FoodResult(
      name: displayName,
      serving: 'porción',
      calories: totalKcal.roundToDouble(),
      protein: totalProtein.roundToDouble(),
      carbs: totalCarbs.roundToDouble(),
      fat: totalFat.roundToDouble(),
      source: 'Estimación RAG local',
      details: detailLines.join('\n'),
      description: _buildDishDescription(matchedNames),
      ingredients: List<FoodIngredient>.unmodifiable(structured),
    );
  }

  static ({String foodId, CatalogEntry entry, double grams})? _parseClause(
    String clause,
    Map<String, CatalogEntry> catalog,
  ) {
    final norm = FoodSearchService.normalizeQuery(clause);
    double? quantity;
    final numMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|unid(?:ad)?es?|piezas?|platos?|rebanadas?)?',
    ).firstMatch(norm);
    String unit = '';
    if (numMatch != null) {
      quantity = double.tryParse(numMatch.group(1)!.replaceAll(',', '.'));
      unit = numMatch.group(2) ?? '';
    } else {
      for (final word in norm.split(' ')) {
        if (_numberWords.containsKey(word)) {
          quantity = _numberWords[word];
          break;
        }
      }
      if (norm.contains('taza') ||
          norm.contains('vaso') ||
          norm.contains('bowl')) {
        unit = 'taza';
      }
      if (norm.contains('cucharada') || norm.contains('cda')) unit = 'cda';
      if (norm.contains('punado')) unit = 'punado';
      if (norm.contains('filete') || norm.contains('pechuga')) unit = 'filete';
    }

    final foodQuery = norm
        .replaceAll(
          RegExp(
            r'\b\d+(?:[.,]\d+)?\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|unid(?:ad)?es?|piezas?|platos?|rebanadas?)?\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(un|una|uno|medio|media|mitad|dos|tres|cuatro|cinco|seis)\b',
          ),
          ' ',
        )
        .trim();

    final queryTokens = _tokenize(foodQuery.isEmpty ? norm : foodQuery);
    if (queryTokens.isEmpty) return null;

    final match = _bm25BestMatch(queryTokens, catalog);
    if (match == null) return null;

    final grams = _resolveGrams(
      match.entry.food,
      quantity ?? 1.0,
      unit,
      quantity != null,
    );
    return (foodId: match.foodId, entry: match.entry, grams: grams);
  }

  static double _resolveGrams(
    FoodResult food,
    double qty,
    String unit,
    bool hasQty,
  ) {
    if (unit.startsWith('kg')) return (qty * 1000).clamp(10, 1500);
    if (unit == 'g' ||
        unit == 'gr' ||
        unit.startsWith('gramo') ||
        unit == 'ml') {
      return qty.clamp(1, 1500);
    }
    if (unit.startsWith('taza') ||
        unit.startsWith('vaso') ||
        unit.startsWith('bowl')) {
      return (qty * 200).clamp(20, 1000);
    }
    if (unit.startsWith('filete') || unit.startsWith('pechuga')) {
      return (qty * 150).clamp(50, 800);
    }
    if (unit.startsWith('punado')) return (qty * 30).clamp(10, 200);
    if (unit.startsWith('cda') || unit.startsWith('cucharada')) {
      return (qty * 15).clamp(5, 300);
    }
    if (unit.startsWith('cdita')) return (qty * 5).clamp(2, 100);
    if (!hasQty) return 100;

    final lowerName = FoodSearchService.normalizeQuery(food.name);
    if (lowerName.contains('huevo')) return (qty * 55).clamp(20, 600);
    if (lowerName.contains('pan') || lowerName.contains('tortilla')) {
      return (qty * 35).clamp(15, 500);
    }
    if (lowerName.contains('palta') || lowerName.contains('aguacate')) {
      return (qty * 140).clamp(20, 600);
    }
    if (lowerName.contains('manzana') ||
        lowerName.contains('platano') ||
        lowerName.contains('naranja')) {
      return (qty * 120).clamp(30, 800);
    }
    if (lowerName.contains('proteina')) return (qty * 30).clamp(10, 300);
    return (qty * 120).clamp(15, 1000);
  }

  static ({String foodId, CatalogEntry entry})? _bm25BestMatch(
    List<String> queryTokens,
    Map<String, CatalogEntry> catalog,
  ) {
    final docs = catalog.entries.toList();
    if (docs.isEmpty) return null;

    final docTokensList = <List<String>>[];
    final df = <String, int>{};
    var totalLen = 0;

    for (final kv in docs) {
      final entry = kv.value;
      final tokens = _tokenize('${entry.food.name} ${entry.aliases.join(' ')}');
      docTokensList.add(tokens);
      totalLen += tokens.length;
      for (final unique in tokens.toSet()) {
        df[unique] = (df[unique] ?? 0) + 1;
      }
    }

    final avgdl = math.max(1.0, totalLen / docs.length);
    const k1 = 1.4;
    const b = 0.7;

    var bestScore = 0.0;
    ({String foodId, CatalogEntry entry})? bestEntry;

    for (var i = 0; i < docs.length; i++) {
      final docTokens = docTokensList[i];
      if (docTokens.isEmpty) continue;
      final tf = <String, int>{};
      for (final tok in docTokens) {
        tf[tok] = (tf[tok] ?? 0) + 1;
      }

      var score = 0.0;
      for (final qt in queryTokens) {
        var freq = tf[qt] ?? 0;
        if (freq == 0 && qt.length >= 4) {
          for (final dt in docTokens) {
            if (dt.startsWith(qt) || qt.startsWith(dt)) {
              freq = 1;
              break;
            }
          }
        }
        if (freq == 0) continue;
        final docFreq = df[qt] ?? 1;
        final idf = math.log(
          (docs.length - docFreq + 0.5) / (docFreq + 0.5) + 1.0,
        );
        final denom = freq + k1 * (1 - b + b * (docTokens.length / avgdl));
        score += idf * ((freq * (k1 + 1)) / denom);
      }

      final entryNorm = FoodSearchService.normalizeQuery(
        '${docs[i].value.food.name} ${docs[i].value.aliases.join(' ')}',
      );
      final qJoined = queryTokens.join(' ');
      if (entryNorm.contains(qJoined)) {
        score += 3.5;
      }

      if (score > bestScore) {
        bestScore = score;
        bestEntry = (foodId: docs[i].key, entry: docs[i].value);
      }
    }

    return bestScore > 0 ? bestEntry : null;
  }
}
