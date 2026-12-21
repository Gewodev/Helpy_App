import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';

class _FourMealDiary extends AppProvider {
  _FourMealDiary(this.meals);
  final List<FoodLog> meals;

  @override
  List<FoodLog> logsForDay(DateTime day) => meals;

  @override
  int waterForDay(DateTime day) => 0;

  @override
  int burnedCaloriesForDay(DateTime day) => 0;

  @override
  int effectiveCalorieGoalForDay(DateTime day) => 2000;

  @override
  ({int calories, int protein, int carbs, int fat, DietType diet})
  nutritionGoalsForDay(DateTime day) => (
    calories: 2000,
    protein: 140,
    carbs: 220,
    fat: 65,
    diet: DietType.variada,
  );

  @override
  int activityStreakDays(DateTime today) => 3;
}

void main() {
  test('FoodLog encodes and decodes persisted ingredients cleanly', () {
    final original = FoodLog(
      id: 42,
      name: 'Jugo de fresa con leche',
      calories: 210,
      protein: 6,
      carbs: 32,
      fat: 5,
      ingredients: const [
        FoodIngredient(
          name: 'Fresas frescas',
          grams: 120,
          caloriesPer100g: 32,
          proteinPer100g: 0.7,
          carbsPer100g: 7.7,
          fatPer100g: 0.3,
        ),
        FoodIngredient(
          name: 'Leche entera',
          grams: 160,
          caloriesPer100g: 61,
          proteinPer100g: 3.2,
          carbsPer100g: 4.8,
          fatPer100g: 3.3,
        ),
      ],
    );
    final map = original.toMap();
    final restored = FoodLog.fromMap(map);
    expect(restored.ingredients.length, 2);
    expect(restored.ingredients.first.name, 'Fresas frescas');
    expect(restored.ingredients.last.grams, 160);
  });

  test('resolveCoherentUnits assigns logical units per food type', () {
    final egg = resolveCoherentUnits(
      const FoodResult(
        name: 'Huevo frito',
        serving: '100 g',
        calories: 196,
        protein: 13.6,
        carbs: 0.8,
        fat: 15,
      ),
    );
    expect(egg.any((u) => u.id == 'unidad'), isTrue);

    final juice = resolveCoherentUnits(
      const FoodResult(
        name: 'Jugo de fresa con leche',
        serving: '100 ml',
        calories: 72,
        protein: 2.3,
        carbs: 11.2,
        fat: 2.0,
      ),
    );
    expect(juice.any((u) => u.id == 'vaso'), isTrue);
    expect(juice.any((u) => u.id == 'ml'), isTrue);

    final rice = resolveCoherentUnits(
      const FoodResult(
        name: 'Arroz blanco cocido',
        serving: '100 g',
        calories: 130,
        protein: 2.7,
        carbs: 28,
        fat: 0.3,
      ),
    );
    expect(rice.any((u) => u.id == 'unidad'), isFalse);
    expect(rice.any((u) => u.id == 'porcion'), isTrue);
    expect(rice.any((u) => u.id == 'g'), isTrue);
  });

  testWidgets('HomeScreen shows Ver más when more than 3 meals are logged', (
    tester,
  ) async {
    final now = DateTime.now();
    final meals = [
      for (var i = 1; i <= 4; i++)
        FoodLog(
          id: i,
          name: 'Comida $i',
          calories: 300,
          protein: 20,
          carbs: 30,
          fat: 10,
          timestamp: now.millisecondsSinceEpoch - i * 1000,
        ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: _FourMealDiary(meals),
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: HomeScreen(day: now, today: now, onDateChanged: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ver más (+1)'), findsOneWidget);
    expect(find.text('Comida 4'), findsNothing);
    await tester.ensureVisible(find.text('Ver más (+1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver más (+1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ver menos'), findsOneWidget);
    expect(find.text('Comida 4'), findsOneWidget);
  });

  testWidgets(
    'FoodEditor preserves real catalog name and ingredients over partial query',
    (tester) async {
      const dish = FoodResult(
        name: 'Pachamanca con papa',
        serving: 'porción',
        calories: 520,
        protein: 34,
        carbs: 48,
        fat: 20,
        ingredients: [
          FoodIngredient(
            name: 'Papa sancochada',
            grams: 180,
            caloriesPer100g: 87,
            proteinPer100g: 1.9,
            carbsPer100g: 20.1,
            fatPer100g: 0.1,
          ),
          FoodIngredient(
            name: 'Pollo con hueso',
            grams: 160,
            caloriesPer100g: 170,
            proteinPer100g: 22,
            carbsPer100g: 0,
            fatPer100g: 9,
          ),
        ],
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: _FourMealDiary(const []),
          child: MaterialApp(
            theme: AppTheme.light,
            home: FoodEditor(
              day: DateTime.now(),
              food: dish,
              initialName: 'patas',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pachamanca con papa'), findsOneWidget);
      expect(find.text('patas'), findsNothing);
      expect(find.text('Calidad nutricional'), findsNothing);
      expect(find.text('Valores de la porción'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ingredientes de la porción'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ingredientes de la porción'), findsOneWidget);
      expect(find.text('Papa sancochada'), findsOneWidget);
    },
  );

  testWidgets('SearchScreen keeps catalog name when tapping partial match', (
    tester,
  ) async {
    const matched = FoodResult(
      name: 'Patitas de pollo guisadas',
      serving: '100 g',
      calories: 215,
      protein: 19,
      carbs: 2,
      fat: 14,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: _FourMealDiary(const []),
        child: MaterialApp(
          theme: AppTheme.light,
          home: SearchScreen(
            day: DateTime.now(),
            findProducts: (_) async => const [matched],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'patas');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patitas de pollo guisadas'));
    await tester.pumpAndSettle();
    expect(find.text('Patitas de pollo guisadas'), findsOneWidget);
    expect(find.text('patas'), findsNothing);
  });
}
