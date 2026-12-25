import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';

/// Frases reales de registro con el rango de energía que debe calcular Helpy y
/// los alimentos que deben aparecer (o no) en el resultado.
typedef PromptCase = ({
  String prompt,
  double min,
  double max,
  List<String> has,
  List<String> not,
});

PromptCase _c(
  String prompt,
  double min,
  double max, [
  List<String> has = const [],
  List<String> not = const [],
]) => (prompt: prompt, min: min, max: max, has: has, not: not);

final promptCases = <PromptCase>[
  // Alimentos sueltos: nunca deben convertirse en un plato que solo los nombra.
  _c('pollo', 130, 330, ['pollo'], ['ají', 'arroz']),
  _c('arroz', 150, 300, ['arroz'], ['pollo', 'pato']),
  _c('papa', 80, 200, ['papa'], ['huanca', 'ají', 'arroz']),
  _c('carne', 130, 330, ['res'], ['arroz', 'papa']),
  _c('pan', 60, 260, ['pan'], ['panet', 'palta', 'pejerrey']),
  _c('leche', 100, 180, ['leche'], ['tigre', 'arroz', 'jugo']),
  _c('agua', 0, 1, ['agua'], ['aguacate', 'aguaje', 'aguaymanto']),
  _c('café', 0, 8, ['café'], ['leche']),
  _c('queso', 60, 140, ['queso'], ['helado', 'choclo']),
  _c('fresas', 30, 80, ['fresa'], ['carne']),
  _c('huevo', 65, 100, ['huevo'], ['quinua', 'tostada']),
  _c('chocolate', 100, 270, ['chocolate']),
  _c('espinaca', 5, 40, ['espinaca'], ['tortilla', 'piña']),

  // Unidades y medidas caseras.
  _c('2 huevos', 135, 175, ['huevo']),
  _c('dos huevos fritos', 160, 215, ['huevo frito']),
  _c('tres huevos sancochados', 205, 260, ['huevo']),
  _c('una docena de huevos', 820, 1020, ['huevo']),
  _c('1 taza de arroz', 180, 235, ['arroz']),
  _c('media taza de arroz', 90, 120, ['arroz']),
  _c('1.5 tazas de arroz', 270, 350, ['arroz']),
  _c('1,5 tazas de arroz', 270, 350, ['arroz']),
  _c('taza y media de arroz', 270, 350, ['arroz']),
  _c('3/4 de taza de quinua', 140, 200, ['quinua']),
  _c('1 1/2 tazas de quinua', 290, 360, ['quinua']),
  _c('200 g de pechuga de pollo', 310, 345, ['pechuga']),
  _c('200gr de pollo a la plancha', 290, 420, ['pollo']),
  _c('medio kilo de papa', 380, 460, ['papa']),
  _c('1 kg de papa', 780, 920, ['papa']),
  _c('1/2 palta', 100, 175, ['palta']),
  _c('media palta', 100, 175, ['palta']),
  _c('un plátano', 85, 130, ['plátano']),
  _c('una manzana', 75, 110, ['manzana']),
  _c('una naranja', 50, 90, ['naranja'], ['jugo']),
  _c('10 uvas', 25, 50, ['uva']),
  _c('5 fresas', 12, 35, ['fresa']),
  _c('1 cucharada de aceite de oliva', 110, 135, ['aceite']),
  _c('una cucharadita de azúcar', 12, 22, ['azúcar']),
  _c('2 cucharadas de mantequilla de maní', 170, 200, ['maní']),
  _c('un vaso de leche', 120, 165, ['leche']),
  _c('un vaso de jugo de naranja', 95, 125, ['naranja']),
  _c('150 ml de leche', 85, 100, ['leche']),
  _c('30 gramos de almendras', 165, 185, ['almendra']),
  _c('un puñado de almendras', 150, 190, ['almendra']),
  _c('1 scoop de proteína', 100, 135, ['proteína']),
  _c('2 rebanadas de pan integral', 120, 190, ['pan integral']),
  _c('2 tajadas de queso', 100, 230, ['queso']),
  _c('1 lata de atún', 110, 220, ['atún']),
  _c('4 galletas de soda', 60, 140, ['galleta']),
  _c('una papa mediana', 110, 190, ['papa']),
  _c('una papa grande', 160, 300, ['papa']),

  // Comidas con varios alimentos.
  _c('2 huevos con 100 g de arroz y media palta', 370, 480, [
    'huevo',
    'arroz',
    'palta',
  ]),
  _c('arroz con huevo', 230, 400, ['arroz', 'huevo'], ['lenteja']),
  _c('pan con mantequilla y mermelada', 170, 380, [
    'pan',
    'mantequilla',
    'mermelada',
  ]),
  _c('pan con queso y café con leche', 200, 480, ['pan', 'queso', 'café']),
  _c('avena con leche y plátano', 250, 520, ['avena', 'plátano']),
  _c('ensalada de lechuga, tomate y pepino', 10, 110, [
    'lechuga',
    'tomate',
    'pepino',
  ]),
  _c('200 g de pollo, 150 g de arroz y ensalada', 480, 640, [
    'pollo',
    'arroz',
    'ensalada',
  ]),
  _c('yogur griego con fresas y miel', 110, 330, ['yogur', 'fresa', 'miel']),
  _c('atún con galletas de soda', 150, 420, ['atún', 'galleta']),
  _c('pollo a la plancha con papas fritas', 380, 800, [
    'pollo',
    'papas fritas',
  ]),
  _c('bistec con arroz y papas fritas', 500, 1000, ['arroz', 'papas fritas']),
  _c('lomo saltado con una inca kola', 700, 1200, ['lomo', 'inca kola']),

  // Platos, con y sin cantidad.
  _c('lomo saltado', 600, 1000, ['lomo saltado']),
  _c('2 platos de lomo saltado', 1200, 2000, ['lomo saltado']),
  _c('medio plato de lomo saltado', 300, 500, ['lomo saltado']),
  _c('me comí un ceviche', 300, 650, ['ceviche']),
  _c('almorcé arroz con pollo', 500, 950, ['arroz con pollo']),
  _c('un plato de ají de gallina', 500, 950, ['ají de gallina']),
  _c('1/4 de pollo a la brasa con papas', 650, 1300, ['brasa']),
  _c('300 g de lomo saltado', 330, 620, ['lomo saltado']),
  _c('papa a la huancaína', 250, 650, ['huanca']),
  _c('caldo de gallina', 250, 700, ['caldo de gallina']),
  _c('salchipapa', 500, 1100, ['salchipapa']),
  _c('2 tamales', 500, 900, ['tamal']),

  // Comida de todo el mundo.
  _c('2 tajadas de pizza', 430, 760, ['pizza']),
  _c('una hamburguesa', 230, 650, ['hamburguesa']),
  _c('hamburguesa con papas fritas', 550, 1100, [
    'hamburguesa',
    'papas fritas',
  ]),
  _c('hot dog', 200, 450, ['hot dog']),
  _c('3 tacos de carne', 450, 950, ['taco']),
  _c('un burrito de pollo', 350, 900, ['burrito']),
  _c('6 piezas de sushi', 180, 420, ['sushi']),
  _c('un plato de spaguetti con salsa bolognesa', 350, 800, ['bolo']),
  _c('lasaña', 250, 700, ['lasaña']),
  _c('2 empanadas de carne', 400, 900, ['empanada']),
  _c('una arepa con queso', 200, 520, ['arepa', 'queso']),
  _c('ramen', 300, 750, ['ramen']),
  _c('paella', 300, 750, ['paella']),
  _c('una dona', 180, 340, ['dona']),
  _c('un helado de vainilla', 120, 320, ['helado'], ['queso helado']),

  // Bebidas.
  _c('una coca cola', 110, 220, ['cola'], ['cero']),
  _c('coca cola zero', 0, 8, ['cero']),
  _c('una lata de cerveza', 120, 180, ['cerveza']),
  _c('una copa de vino tinto', 100, 150, ['vino']),
  _c('café sin azúcar', 0, 8, ['café'], ['azúcar común']),
  _c('café con una cucharadita de azúcar', 12, 30, ['café', 'azúcar']),
  _c('chicha morada', 60, 180, ['chicha morada']),
  _c('gatorade', 50, 160, ['isot']),

  // Errores de tipeo y otros nombres del mismo alimento.
  _c('lomo salteado', 600, 1000, ['lomo saltado']),
  _c('cevihce', 300, 650, ['ceviche']),
  _c('pachamanka', 400, 1000, ['pachamanca']),
  _c('hamburgesa', 230, 650, ['hamburguesa']),
  _c('100 g de arros', 125, 135, ['arroz']),
  _c('100 g de quinoa', 115, 125, ['quinua']),
  _c('100 g de aguacate', 155, 165, ['palta']),
  _c('un durasno', 35, 80, ['durazno']),
  _c('brocoli al vapor', 20, 80, ['brócoli']),

  // Exclusiones.
  _c('ensalada sin palta', 10, 160, ['ensalada'], ['palta']),
  _c('hamburguesa sin queso', 230, 560, ['hamburguesa'], ['con queso']),
];

Future<List<String>> evaluatePrompts(FoodRagEngine engine) async {
  final failures = <String>[];
  for (final c in promptCases) {
    final r = await engine.analyzePrompt(c.prompt);
    if (r == null) {
      failures.add('${c.prompt} -> nada');
      continue;
    }
    final text = [
      r.name,
      for (final i in r.ingredients) i.name,
    ].join(' | ').toLowerCase();
    final problems = [
      if (r.calories < c.min || r.calories > c.max)
        '${r.calories.round()} kcal fuera de ${c.min.round()}-${c.max.round()}',
      for (final h in c.has)
        if (!text.contains(h)) 'falta "$h"',
      for (final n in c.not)
        if (text.contains(n)) 'sobra "$n"',
    ];
    if (problems.isNotEmpty) {
      failures.add('${c.prompt} -> [$text] ${problems.join(', ')}');
    }
  }
  return failures;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'las frases habituales calculan el alimento y la energía correctos',
    () async {
      await FoodSearchService.loadCatalog();
      final failures = await evaluatePrompts(FoodRagEngine.instance);
      // ignore: avoid_print
      print(
        'Aciertos: ${promptCases.length - failures.length}/${promptCases.length}',
      );
      expect(failures, isEmpty, reason: failures.join('\n'));
    },
  );

  test('un texto que no es comida no inventa un alimento', () async {
    for (final text in ['xyzw qwrt', 'hola', 'asdfgh', 'reunión a las 5']) {
      expect(
        await FoodRagEngine.instance.analyzePrompt(text),
        isNull,
        reason: text,
      );
    }
  });
}
