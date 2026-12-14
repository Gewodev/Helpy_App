import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/screens/scan_screen.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/gemini_service.dart';
import 'package:helpy_flutter/services/label_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a real photo produces a readable, bounded PNG thumbnail', () async {
    final input = await rootBundle.load(
      'assets/exercises/Barbell_Bench_Press_-_Medium_Grip-0.webp',
    );
    final png = await encodeFoodThumbnail(
      input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes),
    );
    final codec = await ui.instantiateImageCodec(png);
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        expect(image.width, 192);
        expect(image.height, inInclusiveRange(1, 192));
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  });

  test('photo totals use catalog values for each detected quantity', () {
    const catalog = {
      'rice': FoodResult(
        name: 'Arroz',
        calories: 130,
        protein: 2.69,
        carbs: 28.17,
        fat: .28,
      ),
    };
    final photo = {
      'name': 'Arroz',
      'ingredients': [
        {'id': 'rice', 'grams': 150, 'confidence': .7},
      ],
    };
    expect(calculatePhotoNutrition(photo, catalog)?.calories, 195);
    expect(
      calculatePhotoNutrition(photo, catalog)?.details,
      contains('por confirmar'),
    );
    expect(
      calculatePhotoNutrition(photo, catalog)?.source,
      startsWith('Estimación'),
    );
    expect(
      calculatePhotoNutrition(photo, catalog)?.serving,
      'porción estimada',
    );
    expect(calculatePhotoNutrition(photo, const {}), isNull);
  });
  test(
    'recalculates nutrition from the catalog basis without rounding first',
    () {
      const food = FoodResult(
        name: 'Yogur',
        calories: 72.4,
        protein: 2.5,
        carbs: 9.8,
        fat: 2.1,
        serving: '100 g',
        source: 'Open Food Facts',
      );
      expect(food.forPortion(150).calories, 109);
      expect(food.forPortion(150).protein, 4);
      expect(food.forPortion(50).carbs, 5);
    },
  );

  test('validates retail codes and preserves the full UPC-A identity', () {
    expect(normalizeRetailBarcode(' 036000291452 '), '0036000291452');
    expect(normalizeRetailBarcode('7501-0553 1122 4'), '7501055311224');
    expect(normalizeRetailBarcode('3017620422003'), '3017620422003');
    expect(normalizeRetailBarcode('96385074'), '96385074');
    expect(normalizeRetailBarcode('04252614', upce: true), '0042100005264');
    expect(normalizeRetailBarcode('3017620422004'), isNull);
    expect(normalizeRetailBarcode('http://example.com'), isNull);
  });

  test('reads a complete single-column label with decimal comma', () {
    final label = parseFoodLabel('''
Por 100 ml
Valor energético 250 kJ / 60 kcal
Grasas totales 2,1 g
Carbohidratos 8,5 g
Proteínas 1,8 g
''');
    expect(label?.calories, 60);
    expect(label?.carbs, 8.5);
    expect(label?.serving, '100 ml');
  });

  test('refuses ambiguous, misleading or incomplete OCR readings', () {
    expect(parseFoodLabel('Por 100 g\nEnergía 20 kcal'), isNull);
    expect(
      parseFoodLabel('''
Por 100 g / por porción
Energía 200 kcal 100 kcal
Grasas saturadas 7 g
Azúcares 21 g
Proteínas 4 g
'''),
      isNull,
    );
    expect(
      parseFoodLabel('''
Por 100 g | Por porción
Energía 200 100 kcal
Grasas totales 10 5 g
Carbohidratos 20 10 g
Proteínas 6 3 g
'''),
      isNull,
    );
    expect(
      parseFoodLabel(
        'Per 100 g per serving\nEnergy 200 kcal\nTotal fat 5 g\nCarbohydrates 20 g\nProteins 10 g',
      ),
      isNull,
    );
    expect(
      parseFoodLabel(
        'Por 100 g\nPor ración\nEnergía 200 kcal\nGrasas 5 g\nCarbohidratos 20 g\nProteínas 10 g',
      ),
      isNull,
    );
  });

  test('reads English plural headers and CRLF line endings per 100 g', () {
    final label = parseFoodLabel(
      'Nutrition per 100 g\r\nEnergy 180 kcal\r\nTotal fat 4.5 g\r\nCarbohydrates 22 g\r\nProteins 11.5 g',
    );
    expect(label?.calories, 180);
    expect(label?.fat, 4.5);
    expect(label?.carbs, 22);
    expect(label?.protein, 11.5);
    expect(label?.serving, '100 g');
  });

  test(
    'uses the selected equation and keeps macro goals within calorie rounding',
    () {
      final profile = UserProfile.defaults.copyWith(sex: 'F');
      expect(profile.bmr, 1476.5);
      final fromMacros =
          profile.proteinGoal * 4 + profile.fatGoal * 9 + profile.carbsGoal * 4;
      expect((fromMacros - profile.targetCalories).abs(), lessThanOrEqualTo(2));
    },
  );
}
