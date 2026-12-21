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
      name: 'Arroz con pollo peruano',
      aliases: [
        'arroz con pollo',
        'arroz con pollo verde',
        'pollo con arroz',
        'plato de arroz con pollo',
      ],
      ingredients: [
        (foodId: 'rice', grams: 170),
        (foodId: 'chicken_thigh', grams: 155),
        (foodId: 'culantro', grams: 25),
        (foodId: 'spinach', grams: 25),
        (foodId: 'arveja', grams: 35),
        (foodId: 'carrot', grams: 35),
        (foodId: 'corn', grams: 40),
        (foodId: 'bell_pepper', grams: 20),
        (foodId: 'olive_oil', grams: 8),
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
      id: 'sopa_verde_cajamarquina',
      name: 'Sopa verde cajamarquina (caldo verde con queso y huevo)',
      aliases: [
        'sopa verde',
        'caldo verde',
        'chupe verde',
        'sopa verde peruana',
        'caldo de paico',
      ],
      ingredients: [
        (foodId: 'potato', grams: 160),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'egg', grams: 50),
        (foodId: 'paico_hierbas_verdes', grams: 30),
        (foodId: 'culantro', grams: 15),
        (foodId: 'olive_oil', grams: 5),
      ],
    ),

    (
      id: 'pan_chicharron_camote',
      name: 'Pan con chicharrón, camote y salsa criolla',
      aliases: ['pan con chicharron', 'sanguche de chicharron'],
      ingredients: [
        (foodId: 'pan_frances', grams: 75),
        (foodId: 'chicharron_cerdo', grams: 110),
        (foodId: 'sweet_potato', grams: 70),
        (foodId: 'salsa_criolla', grams: 40),
      ],
    ),
    (
      id: 'pan_con_palta',
      name: 'Pan francés con palta',
      aliases: ['pan con palta', 'pan con aguacate'],
      ingredients: [
        (foodId: 'pan_frances', grams: 70),
        (foodId: 'avocado', grams: 65),
      ],
    ),
    (
      id: 'trucha_plancha_papa',
      name: 'Trucha andina con papa sancochada y ensalada',
      aliases: ['trucha frita', 'trucha a la plancha', 'trucha con papa'],
      ingredients: [
        (foodId: 'trucha_frita', grams: 180),
        (foodId: 'potato', grams: 150),
        (foodId: 'lettuce', grams: 60),
        (foodId: 'tomato', grams: 50),
      ],
    ),
    (
      id: 'pachamanca_papa',
      name: 'Pachamanca de pollo y cerdo con papa, habas y choclo',
      aliases: ['pachamanca', 'pachamanca con papa', 'pachamanca a la olla'],
      ingredients: [
        (foodId: 'pierna_pollo_con_hueso', grams: 140),
        (foodId: 'pork_loin', grams: 95),
        (foodId: 'papa_huayro', grams: 160),
        (foodId: 'habas_cocidas', grams: 65),
        (foodId: 'corn', grams: 80),
      ],
    ),
    (
      id: 'jugo_fresa_leche_vaso',
      name: 'Jugo de fresa con leche',
      aliases: [
        'jugo de fresa con leche',
        'batido de fresa',
        'licuado de fresa',
      ],
      ingredients: [
        (foodId: 'strawberries', grams: 120),
        (foodId: 'milk_whole', grams: 160),
        (foodId: 'sugar', grams: 12),
      ],
    ),
    (
      id: 'jugo_fresa_vaso',
      name: 'Jugo de fresa natural',
      aliases: ['jugo de fresa', 'zumo de fresa'],
      ingredients: [
        (foodId: 'strawberries', grams: 140),
        (foodId: 'sugar', grams: 10),
      ],
    ),
    (
      id: 'jugo_papaya_leche_vaso',
      name: 'Jugo de papaya con leche',
      aliases: ['jugo de papaya con leche', 'batido de papaya'],
      ingredients: [
        (foodId: 'papaya', grams: 150),
        (foodId: 'milk_whole', grams: 160),
        (foodId: 'sugar', grams: 10),
      ],
    ),
    (
      id: 'jugo_lucuma_leche_vaso',
      name: 'Jugo de lúcuma con leche',
      aliases: ['jugo de lucuma', 'lucuma con leche', 'batido de lucuma'],
      ingredients: [
        (foodId: 'lucuma', grams: 110),
        (foodId: 'milk_whole', grams: 180),
        (foodId: 'sugar', grams: 12),
      ],
    ),
    (
      id: 'jugo_platano_leche_vaso',
      name: 'Jugo de plátano con leche',
      aliases: ['jugo de platano', 'platano con leche', 'batido de platano'],
      ingredients: [
        (foodId: 'banana', grams: 110),
        (foodId: 'milk_whole', grams: 180),
        (foodId: 'sugar', grams: 8),
      ],
    ),
    (
      id: 'pachamanca_plato',
      name: 'Pachamanca tradicional con papa, camote, habas y choclo',
      aliases: ['pachamanca', 'pachamanca a la olla'],
      ingredients: [
        (foodId: 'pork_loin', grams: 100),
        (foodId: 'chicken', grams: 90),
        (foodId: 'potato', grams: 120),
        (foodId: 'sweet_potato', grams: 90),
        (foodId: 'corn', grams: 70),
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
    // --- Nuevos platos criollos, marinos, andinos y fitness (112 total) ---
    (
      id: 'carapulcra_sopa_seca',
      name: 'Carapulcra con sopa seca chinchana',
      aliases: [
        'carapulcra',
        'sopa seca',
        'manchapecho',
        'carapulcra con sopa seca',
      ],
      ingredients: [
        (foodId: 'papa_seca', grams: 140),
        (foodId: 'pork_loin', grams: 110),
        (foodId: 'pasta', grams: 130),
        (foodId: 'aji_panca', grams: 20),
        (foodId: 'peanut', grams: 15),
        (foodId: 'albahaca', grams: 15),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'escabeche_pescado_plato',
      name: 'Escabeche de pescado con camote y huevo',
      aliases: ['escabeche de pescado', 'escabeche peruano'],
      ingredients: [
        (foodId: 'bonito_cocido', grams: 150),
        (foodId: 'sweet_potato', grams: 120),
        (foodId: 'onion', grams: 80),
        (foodId: 'aji_amarillo', grams: 25),
        (foodId: 'huevo_sancochado', grams: 50),
        (foodId: 'aceituna', grams: 12),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),

    (
      id: 'parihuela_marina',
      name: 'Parihuela peruana de pescado y mariscos',
      aliases: ['parihuela', 'sopa parihuela'],
      ingredients: [
        (foodId: 'white_fish', grams: 150),
        (foodId: 'choros_cocidos', grams: 70),
        (foodId: 'pota_cocida', grams: 60),
        (foodId: 'camarones', grams: 50),
        (foodId: 'yuca_sancochada', grams: 90),
        (foodId: 'aji_panca', grams: 20),
        (foodId: 'culantro', grams: 10),
      ],
    ),
    (
      id: 'aguadito_pollo_plato',
      name: 'Aguadito de pollo con arroz y arvejas',
      aliases: ['aguadito', 'aguadito de pollo'],
      ingredients: [
        (foodId: 'chicken_thigh', grams: 140),
        (foodId: 'rice', grams: 150),
        (foodId: 'culantro', grams: 25),
        (foodId: 'arveja', grams: 40),
        (foodId: 'carrot', grams: 40),
        (foodId: 'corn', grams: 40),
        (foodId: 'potato', grams: 90),
      ],
    ),
    (
      id: 'menestron_peruano',
      name: 'Menestrón peruano con carne y queso',
      aliases: ['menestron', 'sopa menestron'],
      ingredients: [
        (foodId: 'beef_lean', grams: 110),
        (foodId: 'pasta', grams: 120),
        (foodId: 'potato', grams: 90),
        (foodId: 'corn', grams: 50),
        (foodId: 'frejol_canario', grams: 60),
        (foodId: 'spinach', grams: 35),
        (foodId: 'albahaca', grams: 20),
        (foodId: 'fresh_cheese', grams: 25),
      ],
    ),
    (
      id: 'sancochado_limeno',
      name: 'Sancochado limeño',
      aliases: ['sancochado', 'sancochado peruano'],
      ingredients: [
        (foodId: 'beef_lean', grams: 150),
        (foodId: 'potato', grams: 110),
        (foodId: 'sweet_potato', grams: 90),
        (foodId: 'yuca_sancochada', grams: 80),
        (foodId: 'corn', grams: 60),
        (foodId: 'carrot', grams: 50),
        (foodId: 'repollo_blanco', grams: 60),
      ],
    ),

    (
      id: 'arroz_tapado_plato',
      name: 'Arroz tapado con huevo y plátano',
      aliases: ['arroz tapado'],
      ingredients: [
        (foodId: 'rice', grams: 190),
        (foodId: 'carne_molida_magra', grams: 120),
        (foodId: 'egg_fried', grams: 50),
        (foodId: 'plantain_cooked', grams: 60),
        (foodId: 'aceituna', grams: 15),
        (foodId: 'pasas_uva', grams: 10),
        (foodId: 'olive_oil', grams: 6),
      ],
    ),
    (
      id: 'rocoto_relleno_plato',
      name: 'Rocoto relleno con pastel de papa',
      aliases: ['rocoto relleno'],
      ingredients: [
        (foodId: 'rocoto', grams: 90),
        (foodId: 'carne_molida_magra', grams: 120),
        (foodId: 'fresh_cheese', grams: 45),
        (foodId: 'potato', grams: 160),
        (foodId: 'leche_evaporada', grams: 40),
        (foodId: 'peanut', grams: 15),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'salchipapa_clasica',
      name: 'Salchipapa clásica con cremas',
      aliases: ['salchipapa', 'salchipapas'],
      ingredients: [
        (foodId: 'papa_frita', grams: 200),
        (foodId: 'chorizo_amazonico', grams: 95),
        (foodId: 'mayonesa_clasica', grams: 20),
        (foodId: 'ketchup_clasico', grams: 20),
      ],
    ),
    (
      id: 'mostrito_peruano',
      name: 'Mostrito peruano (pollo a la brasa + chaufa + papas)',
      aliases: ['mostrito', 'combo mostrito'],
      ingredients: [
        (foodId: 'pollo_brasa', grams: 180),
        (foodId: 'rice', grams: 180),
        (foodId: 'papa_frita', grams: 110),
        (foodId: 'egg_scrambled', grams: 45),
        (foodId: 'salsa_soya', grams: 15),
      ],
    ),
    (
      id: 'poke_bowl_salmon',
      name: 'Poke bowl de salmón, edamame y palta',
      aliases: ['poke bowl', 'poke de salmon', 'bowl de salmon'],
      ingredients: [
        (foodId: 'salmon', grams: 130),
        (foodId: 'rice', grams: 160),
        (foodId: 'avocado', grams: 60),
        (foodId: 'edamame_cocido', grams: 60),
        (foodId: 'cucumber', grams: 50),
        (foodId: 'salsa_soya', grams: 15),
      ],
    ),
    (
      id: 'burrito_bowl_pollo',
      name: 'Burrito bowl de pollo, frijoles y palta',
      aliases: ['burrito bowl', 'bowl mexicano'],
      ingredients: [
        (foodId: 'chicken', grams: 150),
        (foodId: 'brown_rice', grams: 150),
        (foodId: 'black_beans', grams: 90),
        (foodId: 'corn', grams: 50),
        (foodId: 'avocado', grams: 60),
        (foodId: 'tomato', grams: 50),
      ],
    ),
    (
      id: 'bowl_mediterraneo_pollo',
      name: 'Bowl mediterráneo de pollo, hummus y quinua',
      aliases: ['bowl mediterraneo', 'ensalada mediterranea'],
      ingredients: [
        (foodId: 'chicken', grams: 145),
        (foodId: 'quinoa', grams: 140),
        (foodId: 'hummus', grams: 45),
        (foodId: 'cucumber', grams: 60),
        (foodId: 'tomato', grams: 60),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'wrap_pavo_palta',
      name: 'Wrap integral de pavo, palta y espinaca',
      aliases: ['wrap de pavo', 'wrap saludable', 'wrap fitness'],
      ingredients: [
        (foodId: 'wheat_tortilla', grams: 65),
        (foodId: 'jamon_pavo', grams: 80),
        (foodId: 'avocado', grams: 50),
        (foodId: 'spinach', grams: 30),
        (foodId: 'tomato', grams: 40),
      ],
    ),
    (
      id: 'avena_proteica_mani',
      name: 'Avena proteica con plátano y mantequilla de maní',
      aliases: ['avena proteica', 'bowl de avena', 'porridge proteico'],
      ingredients: [
        (foodId: 'oats', grams: 60),
        (foodId: 'whey_protein', grams: 30),
        (foodId: 'milk_skim', grams: 200),
        (foodId: 'banana', grams: 100),
        (foodId: 'peanut_butter', grams: 15),
      ],
    ),
    (
      id: 'tostadas_palta_huevo',
      name: 'Tostadas integrales con palta y 2 huevos',
      aliases: ['tostadas con palta', 'avocado toast', 'pan con palta y huevo'],
      ingredients: [
        (foodId: 'whole_bread', grams: 70),
        (foodId: 'avocado', grams: 70),
        (foodId: 'egg', grams: 110),
        (foodId: 'olive_oil', grams: 5),
      ],
    ),
    (
      id: 'tostadas_francesas_fit',
      name: 'Tostadas francesas proteicas con frutos rojos',
      aliases: ['tostadas francesas fit', 'tostadas francesas proteicas'],
      ingredients: [
        (foodId: 'whole_bread', grams: 70),
        (foodId: 'clara_huevo', grams: 100),
        (foodId: 'milk_skim', grams: 60),
        (foodId: 'blueberries', grams: 50),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'batido_post_entreno',
      name: 'Batido post-entreno de proteína, plátano y avena',
      aliases: ['batido proteico', 'batido post entreno', 'shake de proteina'],
      ingredients: [
        (foodId: 'whey_protein', grams: 30),
        (foodId: 'banana', grams: 110),
        (foodId: 'oats', grams: 40),
        (foodId: 'milk_skim', grams: 250),
      ],
    ),
    (
      id: 'parfait_skyr_granola',
      name: 'Parfait de skyr con arándanos y granola',
      aliases: ['parfait', 'skyr con granola', 'yogurt griego con granola'],
      ingredients: [
        (foodId: 'skyr_natural', grams: 180),
        (foodId: 'granola_integral', grams: 35),
        (foodId: 'blueberries', grams: 60),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'desayuno_andino_quinua',
      name: 'Desayuno andino de quinua, huevo y queso fresco',
      aliases: ['desayuno andino', 'desayuno peruano fit'],
      ingredients: [
        (foodId: 'quinoa', grams: 150),
        (foodId: 'egg', grams: 110),
        (foodId: 'fresh_cheese', grams: 40),
        (foodId: 'avocado', grams: 50),
      ],
    ),
    (
      id: 'bistec_a_lo_pobre',
      name: 'Bistec a lo pobre peruano',
      aliases: ['bistec a lo pobre', 'lomo a lo pobre'],
      ingredients: [
        (foodId: 'bistec_res', grams: 160),
        (foodId: 'rice', grams: 160),
        (foodId: 'papa_frita', grams: 130),
        (foodId: 'egg_fried', grams: 55),
        (foodId: 'platano_maduro_frito', grams: 75),
      ],
    ),
    (
      id: 'patasca_serrana',
      name: 'Patasca (sopa de mote serrana)',
      aliases: ['patasca', 'patasca serrana', 'sopa de mote', 'caldo de mote'],
      ingredients: [
        (foodId: 'mote_cocido', grams: 160),
        (foodId: 'mondongo', grams: 95),
        (foodId: 'beef_lean', grams: 75),
        (foodId: 'papa_huayro', grams: 75),
        (foodId: 'cebolla_china', grams: 15),
        (foodId: 'hierbabuena', grams: 8),
      ],
    ),
    (
      id: 'seco_de_pollo_plato',
      name: 'Seco de pollo con arroz y papa',
      aliases: ['seco de pollo', 'seco de pollo con arroz', 'seco verde'],
      ingredients: [
        (foodId: 'chicken_thigh', grams: 160),
        (foodId: 'rice', grams: 150),
        (foodId: 'potato', grams: 110),
        (foodId: 'arveja', grams: 45),
        (foodId: 'carrot', grams: 40),
        (foodId: 'culantro', grams: 22),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'sopa_criolla_plato',
      name: 'Sopa criolla con carne y huevo',
      aliases: ['sopa criolla', 'sopa criolla peruana'],
      ingredients: [
        (foodId: 'beef_lean', grams: 85),
        (foodId: 'pasta', grams: 75),
        (foodId: 'egg', grams: 55),
        (foodId: 'leche_evaporada', grams: 45),
        (foodId: 'tomato', grams: 50),
        (foodId: 'onion', grams: 35),
        (foodId: 'pan_frances', grams: 35),
      ],
    ),
    (
      id: 'sopa_minuta_plato',
      name: 'Sopa a la minuta',
      aliases: ['sopa a la minuta', 'sopa minuta'],
      ingredients: [
        (foodId: 'ground_beef', grams: 85),
        (foodId: 'pasta', grams: 75),
        (foodId: 'egg', grams: 55),
        (foodId: 'leche_evaporada', grams: 30),
        (foodId: 'tomato', grams: 45),
        (foodId: 'onion', grams: 30),
      ],
    ),
    (
      id: 'caldo_verde_plato',
      name: 'Caldo verde peruano',
      aliases: ['caldo verde', 'sopa verde', 'caldo verde cajamarquino'],
      ingredients: [
        (foodId: 'papa_amarilla', grams: 170),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'egg', grams: 55),
        (foodId: 'culantro', grams: 18),
        (foodId: 'hierbabuena', grams: 10),
        (foodId: 'cebolla_china', grams: 12),
      ],
    ),
    (
      id: 'ajiaco_olluco_plato',
      name: 'Ajiaco de olluco',
      aliases: ['ajiaco de olluco', 'ajiaco'],
      ingredients: [
        (foodId: 'olluco', grams: 180),
        (foodId: 'papa_amarilla', grams: 110),
        (foodId: 'fresh_cheese', grams: 45),
        (foodId: 'leche_evaporada', grams: 35),
        (foodId: 'aji_amarillo', grams: 25),
        (foodId: 'rice', grams: 130),
      ],
    ),
    (
      id: 'arroz_arabe_plato',
      name: 'Arroz árabe al estilo peruano',
      aliases: ['arroz arabe', 'arroz arabe peruano'],
      ingredients: [
        (foodId: 'rice', grams: 170),
        (foodId: 'pasta', grams: 35),
        (foodId: 'olive_oil', grams: 8),
        (foodId: 'onion', grams: 25),
      ],
    ),
    (
      id: 'arroz_chancho_plato',
      name: 'Arroz con chancho lambayecano',
      aliases: ['arroz con chancho', 'chancho con arroz'],
      ingredients: [
        (foodId: 'pork_loin', grams: 155),
        (foodId: 'rice', grams: 170),
        (foodId: 'arveja', grams: 40),
        (foodId: 'carrot', grams: 35),
        (foodId: 'culantro', grams: 20),
        (foodId: 'chicha_jora', grams: 35),
      ],
    ),
    (
      id: 'picante_carne_plato',
      name: 'Picante de carne con arroz',
      aliases: ['picante de carne', 'picante de res'],
      ingredients: [
        (foodId: 'beef_lean', grams: 140),
        (foodId: 'potato', grams: 130),
        (foodId: 'rice', grams: 140),
        (foodId: 'arveja', grams: 35),
        (foodId: 'carrot', grams: 35),
        (foodId: 'aji_panca', grams: 22),
      ],
    ),
    (
      id: 'chilcano_pescado_plato',
      name: 'Chilcano de pescado',
      aliases: ['chilcano', 'chilcano de pescado', 'caldo de pescado'],
      ingredients: [
        (foodId: 'white_fish', grams: 130),
        (foodId: 'potato', grams: 80),
        (foodId: 'onion', grams: 30),
        (foodId: 'cebolla_china', grams: 12),
        (foodId: 'culantro', grams: 10),
        (foodId: 'lemon_juice', grams: 18),
      ],
    ),
    (
      id: 'mondonguito_italiana_plato',
      name: 'Mondonguito a la italiana con arroz',
      aliases: ['mondonguito a la italiana', 'mondonguito'],
      ingredients: [
        (foodId: 'mondongo', grams: 150),
        (foodId: 'papa_frita', grams: 110),
        (foodId: 'rice', grams: 140),
        (foodId: 'tomato', grams: 50),
        (foodId: 'onion', grams: 40),
        (foodId: 'arveja', grams: 35),
        (foodId: 'carrot', grams: 30),
      ],
    ),
    (
      id: 'quinotto_pollo_plato',
      name: 'Quinotto de pollo con queso',
      aliases: ['quinotto', 'quinotto de pollo', 'risotto de quinua'],
      ingredients: [
        (foodId: 'quinoa', grams: 180),
        (foodId: 'chicken', grams: 130),
        (foodId: 'queso_paria', grams: 35),
        (foodId: 'leche_evaporada', grams: 40),
        (foodId: 'aji_amarillo', grams: 20),
      ],
    ),
    (
      id: 'solterito_arequipeno_plato',
      name: 'Solterito arequipeño',
      aliases: ['solterito', 'solterito arequipeno', 'ensalada arequipena'],
      ingredients: [
        (foodId: 'habas_cocidas', grams: 80),
        (foodId: 'corn', grams: 75),
        (foodId: 'fresh_cheese', grams: 55),
        (foodId: 'tomato', grams: 65),
        (foodId: 'onion', grams: 40),
        (foodId: 'aceituna', grams: 18),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'pastel_choclo_plato',
      name: 'Pastel de choclo',
      aliases: ['pastel de choclo', 'pastel de maiz'],
      ingredients: [
        (foodId: 'corn', grams: 180),
        (foodId: 'fresh_cheese', grams: 50),
        (foodId: 'egg', grams: 55),
        (foodId: 'milk_whole', grams: 50),
        (foodId: 'butter', grams: 12),
        (foodId: 'sugar', grams: 12),
      ],
    ),
    (
      id: 'humita_dulce_plato',
      name: 'Humita dulce / salada',
      aliases: ['humita', 'humita dulce', 'humita salada'],
      ingredients: [
        (foodId: 'corn', grams: 160),
        (foodId: 'fresh_cheese', grams: 35),
        (foodId: 'butter', grams: 12),
        (foodId: 'sugar', grams: 15),
      ],
    ),
    (
      id: 'arroz_zambito_plato',
      name: 'Arroz zambito',
      aliases: ['arroz zambito', 'postre arroz zambito'],
      ingredients: [
        (foodId: 'rice', grams: 140),
        (foodId: 'leche_evaporada', grams: 75),
        (foodId: 'sugar', grams: 28),
        (foodId: 'peanut', grams: 12),
      ],
    ),
    (
      id: 'suspiro_limeno_plato',
      name: 'Suspiro a la limeña',
      aliases: ['suspiro a la limena', 'suspiro limeno'],
      ingredients: [
        (foodId: 'leche_condensada', grams: 60),
        (foodId: 'leche_evaporada', grams: 60),
        (foodId: 'egg', grams: 40),
        (foodId: 'sugar', grams: 25),
      ],
    ),
    (
      id: 'queso_helado_plato',
      name: 'Queso helado arequipeño',
      aliases: ['queso helado', 'queso helado arequipeno'],
      ingredients: [
        (foodId: 'leche_evaporada', grams: 90),
        (foodId: 'leche_condensada', grams: 45),
        (foodId: 'milk_whole', grams: 80),
        (foodId: 'sugar', grams: 10),
      ],
    ),
    (
      id: 'alfajor_maicena_plato',
      name: 'Alfajor de maicena con manjar',
      aliases: ['alfajor de maicena', 'alfajor', 'alfajor peruano'],
      ingredients: [
        (foodId: 'bread', grams: 38),
        (foodId: 'manjar_blanco', grams: 28),
        (foodId: 'butter', grams: 12),
        (foodId: 'sugar', grams: 8),
      ],
    ),
    (
      id: 'leche_asada_plato',
      name: 'Leche asada',
      aliases: ['leche asada', 'flan peruano'],
      ingredients: [
        (foodId: 'milk_whole', grams: 130),
        (foodId: 'leche_evaporada', grams: 50),
        (foodId: 'egg', grams: 55),
        (foodId: 'sugar', grams: 24),
      ],
    ),
    (
      id: 'chocolatada_caliente_plato',
      name: 'Chocolatada caliente con merengue',
      aliases: ['chocolatada caliente', 'chocolatada con merengue'],
      ingredients: [
        (foodId: 'milk_whole', grams: 200),
        (foodId: 'leche_evaporada', grams: 40),
        (foodId: 'cacao_puro', grams: 12),
        (foodId: 'sugar', grams: 18),
      ],
    ),
    (
      id: 'pan_con_chicharron_plato',
      name: 'Pan con chicharrón y camote',
      aliases: ['pan con chicharron', 'chicharron con camote'],
      ingredients: [
        (foodId: 'pan_frances', grams: 80),
        (foodId: 'chicharron_cerdo', grams: 125),
        (foodId: 'sweet_potato', grams: 75),
        (foodId: 'onion', grams: 35),
      ],
    ),
    (
      id: 'pachamanca_tradicional',
      name: 'Pachamanca tradicional (carnes, papa, habas y choclo)',
      aliases: ['pachamanca tradicional', 'pachamanca a la olla', 'pachamanca'],
      ingredients: [
        (foodId: 'chicken_thigh', grams: 110),
        (foodId: 'pork_loin', grams: 90),
        (foodId: 'papa_huayro', grams: 110),
        (foodId: 'sweet_potato', grams: 85),
        (foodId: 'habas_cocidas', grams: 65),
        (foodId: 'corn', grams: 90),
        (foodId: 'humita', grams: 60),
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
      source: 'Estimación Helpy',
      details: lines.join('\n'),
      description: _buildDishDescription(names),
      ingredients: List<FoodIngredient>.unmodifiable(structured),
    );
  }

  static Iterable<CatalogEntry> _publishedDishes(
    Map<String, CatalogEntry> catalog,
  ) => catalog.values.where((entry) => entry.food.serving == 'porción');

  /// Exposes published preparations and editable recipe estimates for search.
  /// Prefers structured recipe templates (with ingredients) over flat rows.
  static List<CatalogEntry> catalogDishes(Map<String, CatalogEntry> catalog) {
    final seen = <String>{};
    final out = <CatalogEntry>[];
    for (final template in _compoundDishes) {
      final built = _buildFromTemplate(template, catalog);
      if (built == null) continue;
      final key = FoodSearchService.normalizeQuery(built.name);
      if (seen.add(key)) {
        out.add((food: built, aliases: template.aliases));
      }
    }
    for (final entry in _publishedDishes(catalog)) {
      final key = FoodSearchService.normalizeQuery(entry.food.name);
      if (seen.add(key)) out.add(entry);
    }
    return out;
  }

  /// Hydrates ingredients onto any compound dish opened without them (e.g. from
  /// flat catalog entries, recent diary logs, or legacy saved items).
  static FoodResult hydrateDishIfComposite(
    FoodResult food,
    Map<String, CatalogEntry> catalog,
  ) {
    if (food.ingredients.isNotEmpty || catalog.isEmpty) return food;
    final norm = FoodSearchService.normalizeQuery(food.name);
    if (norm.isEmpty) return food;
    for (final template in _compoundDishes) {
      final tName = FoodSearchService.normalizeQuery(template.name);
      final aliases = template.aliases.map(FoodSearchService.normalizeQuery);
      if (norm == tName ||
          aliases.any((a) => a == norm) ||
          (norm.length >= 6 && tName.startsWith(norm))) {
        final built = _buildFromTemplate(template, catalog);
        if (built != null && built.ingredients.isNotEmpty) {
          return FoodResult(
            name: food.name,
            brand: food.brand,
            source: food.source,
            serving: 'porción',
            description: food.description ?? built.description,
            details: food.details ?? built.details,
            calories: food.calories > 0 ? food.calories : built.calories,
            protein: food.calories > 0 ? food.protein : built.protein,
            carbs: food.calories > 0 ? food.carbs : built.carbs,
            fat: food.calories > 0 ? food.fat : built.fat,
            ingredients: built.ingredients,
          );
        }
      }
    }
    return food;
  }

  Future<List<FoodResult>> suggestDishes([String query = '']) async {
    final dishes = catalogDishes(await _loadCatalog());
    final tokens = _tokenize(query);
    if (tokens.isEmpty) return dishes.map((entry) => entry.food).toList();
    final normalized = FoodSearchService.normalizeQuery(query);
    final scored = <({double score, FoodResult food})>[];
    for (final entry in dishes) {
      final names = [
        entry.food.name,
        ...entry.aliases,
      ].map(FoodSearchService.normalizeQuery).toList();
      var hits = 0.0;
      for (final tok in tokens) {
        if (names.any((name) => name.contains(tok))) hits += 1.0;
      }
      if (hits == 0) continue;
      if (names.contains(normalized)) hits += tokens.length + 1;
      scored.add((score: hits, food: entry.food));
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

    final weighedDish = RegExp(
      r'^\d+(?:[.,]\d+)?\s*(?:kg|g|gr|gramos?|ml)\s+(?:de\s+)?(.+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final dishName = weighedDish == null
        ? normalized
        : FoodSearchService.normalizeQuery(weighedDish.group(1)!);
    for (final entry in _publishedDishes(catalog)) {
      if ([
        entry.food.name,
        ...entry.aliases,
      ].map(FoodSearchService.normalizeQuery).contains(dishName)) {
        return weighedDish == null ? entry.food : null;
      }
    }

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
      source: 'Estimación Helpy',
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
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|scoops?|tajadas?|rebanadas?|unid(?:ad)?es?|piezas?|platos?)?',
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
      if (norm.contains('scoop')) unit = 'scoop';
      if (norm.contains('tajada') || norm.contains('rebanada')) {
        unit = 'tajada';
      }
      if (norm.contains('filete') || norm.contains('pechuga')) unit = 'filete';
    }

    var sizeScale = 1.0;
    if (RegExp(r'\b(pequeno|pequena|chico|chica)\b').hasMatch(norm)) {
      sizeScale = 0.75;
    } else if (RegExp(r'\b(grande|jumbo)\b').hasMatch(norm)) {
      sizeScale = 1.35;
    } else if (RegExp(r'\bdoble\b').hasMatch(norm)) {
      sizeScale = 2.0;
    }

    final foodQuery = norm
        .replaceAll(
          RegExp(
            r'\b\d+(?:[.,]\d+)?\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|scoops?|tajadas?|rebanadas?|unid(?:ad)?es?|piezas?|platos?)?\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(un|una|uno|medio|media|mitad|dos|tres|cuatro|cinco|seis|pequeno|pequena|chico|chica|grande|jumbo|doble)\b',
          ),
          ' ',
        )
        .trim();

    final queryTokens = _tokenize(foodQuery.isEmpty ? norm : foodQuery);
    if (queryTokens.isEmpty) return null;

    final match = _bm25BestMatch(queryTokens, catalog);
    if (match == null) return null;

    final baseGrams = _resolveGrams(
      match.entry.food,
      quantity ?? 1.0,
      unit,
      quantity != null,
    );
    final grams = (baseGrams * sizeScale).clamp(1.0, 1500.0);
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
    if (unit.startsWith('scoop')) return (qty * 30).clamp(10, 180);
    if (unit.startsWith('tajada') || unit.startsWith('rebanada')) {
      return (qty * 35).clamp(10, 400);
    }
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

  static const _latamSynonyms = <String, List<String>>{
    'palta': ['aguacate', 'avocado'],
    'choclo': ['maiz', 'elote', 'mazorca'],
    'frejol': ['frijol', 'poroto', 'habichuela'],
    'camote': ['batata', 'boniato'],
    'papa': ['patata'],
    'quinua': ['quinoa'],
    'culantro': ['cilantro'],
    'kion': ['jengibre'],
    'chancho': ['cerdo', 'puerco'],
    'manjar': ['dulce de leche', 'arequipe'],
    'chifa': ['chaufa'],
    'durazno': ['melocoton'],
    'fresa': ['frutilla'],
    'mani': ['cacahuate', 'cacahuete'],
    'platano': ['banana'],
    'beterraga': ['remolacha'],
    'arveja': ['guisante', 'alverja'],
    'cebiche': ['ceviche'],
  };

  static Map<String, CatalogEntry>? _cachedCatalogRef;
  static int _cachedCatalogLen = -1;
  static List<
    ({
      String foodId,
      CatalogEntry entry,
      List<String> tokens,
      Map<String, int> tf,
      String entryNorm,
      Set<String> trigrams,
    })
  >
  _cachedDocs = const [];
  static Map<String, int> _cachedDf = const {};
  static double _cachedAvgdl = 1.0;

  static Set<String> _trigramsOf(String value) {
    final compact = value.replaceAll(' ', '');
    if (compact.length < 3) return compact.isEmpty ? const {} : {compact};
    final out = <String>{};
    for (var i = 0; i <= compact.length - 3; i++) {
      out.add(compact.substring(i, i + 3));
    }
    return out;
  }

  static List<String> _expandSynonyms(List<String> tokens) {
    final out = <String>{...tokens};
    for (final tok in tokens) {
      for (final entry in _latamSynonyms.entries) {
        if (tok == entry.key) {
          out.addAll(entry.value);
        } else if (entry.value.contains(tok)) {
          out.add(entry.key);
        }
      }
    }
    return out.toList(growable: false);
  }

  static void _ensureIndex(Map<String, CatalogEntry> catalog) {
    if (identical(catalog, _cachedCatalogRef) &&
        catalog.length == _cachedCatalogLen) {
      return;
    }
    final docs =
        <
          ({
            String foodId,
            CatalogEntry entry,
            List<String> tokens,
            Map<String, int> tf,
            String entryNorm,
            Set<String> trigrams,
          })
        >[];
    final df = <String, int>{};
    var totalLen = 0;
    for (final kv in catalog.entries) {
      if (kv.value.food.serving == 'porción') continue;
      final baseNorm = FoodSearchService.normalizeQuery(
        '${kv.value.food.name} ${kv.value.aliases.join(' ')}',
      );
      final tokens = _expandSynonyms(_tokenize(baseNorm));
      final tf = <String, int>{};
      for (final tok in tokens) {
        tf[tok] = (tf[tok] ?? 0) + 1;
      }
      for (final unique in tf.keys) {
        df[unique] = (df[unique] ?? 0) + 1;
      }
      totalLen += tokens.length;
      docs.add((
        foodId: kv.key,
        entry: kv.value,
        tokens: tokens,
        tf: tf,
        entryNorm: baseNorm,
        trigrams: _trigramsOf(baseNorm),
      ));
    }
    _cachedCatalogRef = catalog;
    _cachedCatalogLen = catalog.length;
    _cachedDocs = docs;
    _cachedDf = df;
    _cachedAvgdl = docs.isEmpty ? 1.0 : math.max(1.0, totalLen / docs.length);
  }

  static ({String foodId, CatalogEntry entry})? _bm25BestMatch(
    List<String> queryTokens,
    Map<String, CatalogEntry> catalog,
  ) {
    _ensureIndex(catalog);
    final docs = _cachedDocs;
    if (docs.isEmpty) return null;

    final expandedQuery = _expandSynonyms(queryTokens);
    final df = _cachedDf;
    final avgdl = _cachedAvgdl;
    const k1 = 1.4;
    const b = 0.7;

    var bestScore = 0.0;
    ({String foodId, CatalogEntry entry})? bestEntry;
    final qJoined = queryTokens.join(' ');

    for (final doc in docs) {
      if (doc.tokens.isEmpty) continue;
      var score = 0.0;
      for (final qt in expandedQuery) {
        var freq = doc.tf[qt] ?? 0;
        if (freq == 0 && qt.length >= 4) {
          for (final dt in doc.tokens) {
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
        final denom = freq + k1 * (1 - b + b * (doc.tokens.length / avgdl));
        score += idf * ((freq * (k1 + 1)) / denom);
      }

      if (doc.entryNorm.contains(qJoined)) {
        score += 3.5;
      }

      if (score > bestScore) {
        bestScore = score;
        bestEntry = (foodId: doc.foodId, entry: doc.entry);
      }
    }

    if (bestScore > 0) return bestEntry;

    // Trigram Jaccard fuzzy fallback for typos (e.g., "quinoa", "pachamanka", "lomo salteado").
    final qGrams = _trigramsOf(qJoined);
    if (qGrams.isEmpty) return null;
    var bestSim = 0.0;
    for (final doc in docs) {
      if (doc.trigrams.isEmpty) continue;
      final intersection = qGrams.intersection(doc.trigrams).length;
      if (intersection == 0) continue;
      final union = qGrams.length + doc.trigrams.length - intersection;
      final sim = intersection / union;
      if (sim > bestSim) {
        bestSim = sim;
        bestEntry = (foodId: doc.foodId, entry: doc.entry);
      }
    }
    return bestSim >= 0.42 ? bestEntry : null;
  }
}
