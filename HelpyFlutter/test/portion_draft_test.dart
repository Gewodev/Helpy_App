import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/portion_draft.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';

const _egg = FoodResult(
  id: 'egg',
  name: 'Huevo duro',
  serving: '100 g',
  portions: {'unidad': 50},
  calories: 155,
  protein: 12.6,
  carbs: 1.1,
  fat: 10.6,
);

FoodIngredient _part(String id, double grams, {double kcal = 100}) =>
    FoodIngredient(
      foodId: id,
      name: id,
      grams: grams,
      caloriesPer100g: kcal,
      proteinPer100g: 10,
      carbsPer100g: 10,
      fatPer100g: 2,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('un alimento empieza en su medida casera y suma por gramos', () {
    final draft = PortionDraft(_egg);
    expect(draft.unit.id, 'unidad');
    expect(draft.grams, 50);
    expect(draft.nutrition.calories, closeTo(77.5, .01));

    draft.setAmount(2);
    expect(draft.grams, 100);
    expect(draft.nutrition.calories, 155);
    expect(draft.savedIngredients.single.grams, 100);
    expect(draft.savedIngredients.single.foodId, 'egg');
  });

  test('cambiar a gramos conserva la cantidad y los pasos redondean', () {
    final draft = PortionDraft(_egg)..setAmount(3);
    draft.selectUnit(draft.units.last);
    expect(draft.unit.isWeight, isTrue);
    expect(draft.amount, 150);
    draft.setAmount(130);
    draft.step(1);
    expect(draft.amount, 150);
    draft.setAmount(130);
    draft.step(-1);
    expect(draft.amount, 125);
  });

  test('una cantidad fuera de rango no cambia nada', () {
    final draft = PortionDraft(_egg);
    for (final value in [double.nan, double.infinity, 0.0, -1.0, 1e9]) {
      draft.setAmount(value);
      expect(draft.amount, 1);
    }
  });

  test('en un plato mandan los ingredientes', () {
    final draft = PortionDraft(
      FoodResult(
        id: 'dish:x',
        name: 'Plato',
        serving: 'porción',
        calories: 999,
        protein: 0,
        carbs: 0,
        fat: 0,
        ingredients: [_part('a', 100), _part('b', 200, kcal: 50)],
      ),
    );
    expect(draft.nutrition.calories, 200);
    draft.setAmount(2);
    expect(draft.items.map((i) => i.grams), [200, 400]);

    draft.setIngredientGrams(0, 50);
    expect(draft.amount, 2, reason: 'siguen siendo dos porciones');
    expect(draft.grams, 450);

    draft.selectUnit(draft.units.last);
    expect(draft.amount, 450);
    draft.setAmount(225);
    expect(draft.items.map((i) => i.grams), [25, 200]);

    draft.selectUnit(draft.units.first);
    expect(draft.amount, 1);
    draft.setAmount(2);
    expect(draft.grams, 450);
  });

  test('añadir algo a un alimento suelto lo convierte en receta', () {
    final draft = PortionDraft(_egg)..setAmount(2);
    draft.addIngredient(_part('oil', 10, kcal: 900));
    expect(draft.isRecipe, isTrue);
    expect(draft.nutrition.calories, closeTo(245, .01));
    draft.addIngredient(_part('oil', 5, kcal: 900));
    expect(draft.items, hasLength(2));
    expect(draft.items.last.grams, 15);
  });

  test('lo publicado por porción no inventa gramos', () {
    final draft = PortionDraft(
      const FoodResult(
        name: 'Combo del local',
        serving: 'porción',
        calories: 800,
        protein: 30,
        carbs: 90,
        fat: 35,
      ),
    );
    expect(draft.hasGrams, isFalse);
    expect(draft.units, hasLength(1));
    draft.setAmount(.5);
    expect(draft.nutrition.calories, 400);
    expect(draft.savedIngredients, isEmpty);
  });

  test('un registro guardado se vuelve a abrir igual', () async {
    await FoodSearchService.loadCatalog();
    final catalog = FoodSearchService.catalogNow!;
    for (final id in ['avocado', 'rice', 'egg', 'leche_chocolatada']) {
      final food = catalog[id]!.food;
      final first = FoodRagEngine.draftFor(food)..setAmount(2);
      final n = first.nutrition;
      final again = FoodRagEngine.draftForLog(
        FoodLog(
          name: food.name,
          calories: n.calories.round(),
          protein: n.protein.round(),
          carbs: n.carbs.round(),
          fat: n.fat.round(),
          ingredients: first.savedIngredients,
        ),
      );
      expect(again.unit.id, first.unit.id, reason: id);
      expect(again.amount, 2, reason: id);
      expect(again.nutrition.calories, closeTo(n.calories, .01), reason: id);
    }
  });

  test('un registro antiguo sin gramos los recupera de sus calorías', () async {
    await FoodSearchService.loadCatalog();
    final rice = FoodSearchService.catalogNow!['rice']!.food;
    final draft = FoodRagEngine.draftForLog(
      FoodLog(
        name: rice.name,
        calories: (rice.calories * 2).round(),
        protein: 5,
        carbs: 56,
        fat: 1,
      ),
    );
    expect(draft.grams, closeTo(200, 1));

    final dish = FoodRagEngine.draftForLog(
      FoodLog(
        name: 'Lomo saltado',
        calories: 640,
        protein: 38,
        carbs: 72,
        fat: 21,
      ),
    );
    expect(dish.isRecipe, isTrue);
    expect(dish.nutrition.calories, closeTo(640, 8));
  });

  test('solo es bebida lo que empieza por la bebida', () {
    FoodResult food(String name) => FoodResult(
      name: name,
      serving: 'porción',
      calories: 200,
      protein: 5,
      carbs: 30,
      fat: 5,
      ingredients: [_part('a', 100), _part('b', 50)],
    );
    String last(String name) => resolveCoherentUnits(food(name)).last.id;
    expect(last('Arroz con leche'), 'g');
    expect(last('Café con leche y pan'), 'g');
    expect(last('Jugo de papaya'), 'ml');
  });
}
