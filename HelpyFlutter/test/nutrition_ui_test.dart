import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Search opens capture with food, barcode and label modes', (
    tester,
  ) async {
    const camera = MethodChannel('plugins.flutter.io/camera');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      camera,
      (_) async => <Object>[],
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        camera,
        null,
      ),
    );
    await tester.runAsync(FoodSearchService.loadCatalog);
    await tester.pumpWidget(_host(SearchScreen(day: DateTime.now())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Escanear o tomar foto'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Tomar foto'), findsOneWidget);
    expect(find.byTooltip('Elegir de la galería'), findsOneWidget);
    await tester.tap(find.text('Código'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Escribir código'), findsOneWidget);
    expect(find.byTooltip('Volver a escanear'), findsOneWidget);
    expect(find.byTooltip('Elegir de la galería'), findsOneWidget);
    await tester.tap(find.text('Etiqueta'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Tomar foto'), findsOneWidget);
    expect(find.byTooltip('Elegir de la galería'), findsOneWidget);
  });

  testWidgets('Ingredient edits and additions change the saved portion total', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(FoodSearchService.loadCatalog);
    final diary = _RecordingDiary();
    await tester.pumpWidget(
      _host(
        FoodEditor(day: DateTime.now(), food: _food),
        diary: diary,
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Opciones para Arroz'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -140));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones para Arroz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar cantidad'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Cantidad (g)'),
      '200',
    );
    await tester.tap(find.text('Guardar cantidad'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Opciones para Pollo'));
    await tester.tap(find.byTooltip('Opciones para Pollo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar ingrediente'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Añadir ingrediente'));
    await tester.tap(find.byTooltip('Añadir ingrediente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'aguacate');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Palta (aguacate)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Cantidad (g)'),
      '50',
    );
    await tester.tap(find.text('Añadir a la porción'));
    await tester.pumpAndSettle();

    expect(find.text('0,5×'), findsNothing);
    expect(find.text('Ajustar valores'), findsNothing);
    final save = find.text('Agregar comida');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(diary.calories, 340);
    expect(tester.takeException(), isNull);
  });
}

const _food = FoodResult(
  name: 'Arroz con pollo',
  serving: 'porción',
  calories: 295,
  protein: 34,
  carbs: 28,
  fat: 4,
  ingredients: [
    FoodIngredient(
      name: 'Arroz',
      grams: 100,
      caloriesPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28,
      fatPer100g: .3,
    ),
    FoodIngredient(
      name: 'Pollo',
      grams: 100,
      caloriesPer100g: 165,
      proteinPer100g: 31,
      carbsPer100g: 0,
      fatPer100g: 3.6,
    ),
  ],
);

Widget _host(Widget home, {AppProvider? diary}) => ChangeNotifierProvider(
  create: (_) => diary ?? AppProvider(),
  child: MaterialApp(theme: AppTheme.light, home: home),
);

class _RecordingDiary extends AppProvider {
  int? calories;

  @override
  Future<void> addFood(
    String name,
    int calories,
    int protein,
    int carbs,
    int fat, {
    DateTime? at,
    Uint8List? photo,
    String? mealType,
    List<FoodIngredient> ingredients = const [],
  }) async {
    this.calories = calories;
  }
}
