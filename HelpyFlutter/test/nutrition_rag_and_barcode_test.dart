import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/gemini_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GTIN-13 Barcode Normalization, GS1 Prefixes & Atwater Validator', () {
    test('normalizes valid Peruvian EAN-13 (775) and routes to PE', () {
      const code = '7751271021975';
      final normalized = normalizeRetailBarcode(code);
      expect(normalized, code);
      expect(gs1RegionFromBarcode(normalized!), 'PE');
    });

    test('normalizes UPC-A to GTIN-13 and preserves valid EAN-8', () {
      const upcA = '036000291452';
      expect(normalizeRetailBarcode(upcA), '0036000291452');

      const ean8 = '96385074';
      expect(normalizeRetailBarcode(ean8), '96385074');
    });

    test('expands valid UPC-E to UPC-A and GTIN-13', () {
      const upcE = '04210007';
      final normalized = normalizeRetailBarcode(upcE, upce: true);
      expect(normalized, isNotNull);
      expect(normalized!.length, 13);
    });

    test('rejects tampered check digit via GS1 Mod-10', () {
      expect(normalizeRetailBarcode('7750182001459'), isNull);
      expect(normalizeRetailBarcode('12345'), isNull);
    });

    test('detects LatAm GS1 country prefixes accurately', () {
      expect(gs1RegionFromBarcode('7801234567890'), 'CL');
      expect(gs1RegionFromBarcode('7861234567890'), 'EC');
      expect(gs1RegionFromBarcode('7501234567890'), 'MX');
      expect(gs1RegionFromBarcode('7701234567890'), 'CO');
    });

    test('validates FAO/Atwater caloric consistency within tolerance', () {
      expect(
        isAtwaterConsistent(kcal: 295, protein: 20, carbs: 30, fat: 10),
        isTrue,
      );
      expect(
        isAtwaterConsistent(kcal: 900, protein: 20, carbs: 30, fat: 10),
        isFalse,
      );
    });
  });

  group('AI Photo Vision -> Deterministic RAG Macros (Zero Hallucination)', () {
    final mockCatalog = <String, FoodResult>{
      'chicken': const FoodResult(
        name: 'Pechuga de pollo cocida',
        serving: '100 g',
        calories: 165,
        protein: 31,
        carbs: 0,
        fat: 3.6,
      ),
      'rice': const FoodResult(
        name: 'Arroz blanco cocido',
        serving: '100 g',
        calories: 130,
        protein: 2.7,
        carbs: 28,
        fat: 0.3,
      ),
      'potato': const FoodResult(
        name: 'Papa sancochada',
        serving: '100 g',
        calories: 87,
        protein: 1.9,
        carbs: 20.1,
        fat: 0.1,
      ),
      'olive_oil': const FoodResult(
        name: 'Aceite vegetal / oliva',
        serving: '100 g',
        calories: 884,
        protein: 0,
        carbs: 0,
        fat: 100,
      ),
    };

    test('computes exact macros from AI decomposed ingredients & grams', () {
      final aiVisionPayload = <String, dynamic>{
        'name': 'Pollo a la plancha con arroz y papa',
        'ingredients': [
          {'id': 'chicken', 'grams': 150, 'confidence': 0.92},
          {'id': 'rice', 'grams': 150, 'confidence': 0.9},
          {'id': 'potato', 'grams': 100, 'confidence': 0.88},
          {'id': 'olive_oil', 'grams': 10, 'confidence': 0.65},
        ],
      };

      final result = calculatePhotoNutrition(aiVisionPayload, mockCatalog);
      expect(result, isNotNull);
      expect(result!.name, 'Pollo a la plancha con arroz y papa');
      expect(result.ingredients.length, 4);
      expect(result.calories, closeTo(618, 2));
      expect(result.protein, closeTo(52.5, 0.6));
      expect(result.carbs, closeTo(62.1, 0.6));
      expect(result.fat, closeTo(16.0, 0.6));
    });

    test('rejects hallucinated unknown catalog IDs safely', () {
      final badPayload = <String, dynamic>{
        'name': 'Plato inventado',
        'ingredients': [
          {'id': 'nonexistent_item', 'grams': 200, 'confidence': 0.9},
        ],
      };
      expect(calculatePhotoNutrition(badPayload, mockCatalog), isNull);
    });

    test('FoodRagEngine resolves compound Peruvian dishes offline', () async {
      await FoodSearchService.loadCatalog();
      final aji = await FoodRagEngine.instance.analyzePrompt('aji de gallina');
      expect(aji, isNotNull);
      expect(aji!.name.toLowerCase(), contains('ají de gallina'));
      expect(aji.calories, greaterThan(350));

      final lomo = await FoodRagEngine.instance.suggestDishes('lomo saltado');
      expect(lomo, isNotEmpty);
      expect(lomo.first.name.toLowerCase(), contains('lomo saltado'));
    });
  });

  group(
    'Scientific Onboarding, Diet Types, Intensity & Editable Macro Halo',
    () {
      const adult = UserProfile(
        age: 28,
        weight: 76,
        height: 176,
        sex: 'M',
        mainGoal: 'Bajar Grasa',
        activityLevel: 'Moderadamente Activo',
        targetWeight: 70,
        weeklyRate: 0.5,
      );

      test('calibrates macros distinctly across DietTypes', () {
        final variada = adult.macrosForDiet(DietType.variada);
        final highProtein = adult.macrosForDiet(DietType.altaProteina);
        final keto = adult.macrosForDiet(DietType.keto);

        expect(highProtein.protein, greaterThan(variada.protein));
        expect(keto.carbs, lessThan(50));
        expect(keto.fat, greaterThan(variada.fat));
      });

      test('enforces senior 65+ protein floor (>= 1.2 g/kg)', () {
        const senior = UserProfile(
          age: 70,
          weight: 70,
          height: 168,
          sex: 'M',
          mainGoal: 'Mantener Peso',
          activityLevel: 'Ligeramente Activo',
        );
        expect(senior.isSeniorPlan, isTrue);
        final macros = senior.macrosForDiet(DietType.variada);
        expect(macros.protein, greaterThanOrEqualTo(84));
      });

      test('evaluates goal intensity dynamically as weekly rate increases', () {
        final optimal = adult.evaluateGoalIntensity();
        expect(optimal.level, GoalIntensityLevel.optimal);

        final aggressive = adult
            .copyWith(weeklyRate: 1.0)
            .evaluateGoalIntensity();
        expect(aggressive.level, GoalIntensityLevel.aggressive);
      });

      test(
        'evaluates editable macro plan into optimal / caution / risk halo',
        () {
          final base = adult.macrosForDiet(DietType.variada);
          final ok = adult.evaluateMacroEdit(
            diet: DietType.variada,
            calories: base.calories,
            protein: base.protein,
            carbs: base.carbs,
            fat: base.fat,
          );
          expect(ok.status, MacroEditStatus.optimal);

          final riskLowProtein = adult.evaluateMacroEdit(
            diet: DietType.variada,
            calories: base.calories,
            protein: 45,
            carbs: 320,
            fat: 60,
          );
          expect(riskLowProtein.status, MacroEditStatus.risk);
          expect(riskLowProtein.suggestedProtein, greaterThan(100));
        },
      );
    },
  );
}
