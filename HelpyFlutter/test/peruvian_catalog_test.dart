import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Peruvian fruits are searchable offline with their measured source',
    () async {
      final catalog = await FoodSearchService.loadCatalog();
      for (final query in ['aguaymanto', 'camu camu', 'cocona', 'sancayo']) {
        final matches = FoodSearchService.localSearch(query, catalog.values);
        expect(matches, isNotEmpty, reason: query);
        expect(matches.first.source, contains('Obregón'), reason: query);
        expect(matches.first.serving, '100 g', reason: query);
      }
      expect(catalog['harina_canihua_ramis']?.food.calories, 344.3);
      expect(catalog['harina_maca']?.food.calories, 366.2);
      expect(catalog['anchoveta_dorita_aceite']?.food.protein, 21.67);
    },
  );

  test(
    'chocolatada uses the published serving in search and meal prompts',
    () async {
      final catalog = await FoodSearchService.loadCatalog();
      final found = FoodSearchService.localSearch(
        'chocolatada',
        FoodRagEngine.catalogDishes(catalog),
      ).first;
      expect(found.name, 'Chocolatada con leche evaporada');
      expect(found.source, 'Recetas Nestlé Perú');
      expect(found.serving, 'porción');
      expect(found.calories, 373.8);
      expect(found.forPortion(0.5).calories, 187);

      final parsed = await FoodRagEngine.instance.analyzePrompt('chocolatada');
      expect(parsed?.name, found.name);
      expect(parsed?.calories, found.calories);
      expect(
        await FoodRagEngine.instance.analyzePrompt('100 g de chocolatada'),
        isNull,
      );
      expect(
        (await FoodRagEngine.instance.suggestDishes('chocolatada')).first.name,
        found.name,
      );
    },
  );
}
