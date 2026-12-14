import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/main.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/training_screen.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Shows a working local registration entry without cloud settings',
    (tester) async {
      await tester.pumpWidget(HelpyApp(authProvider: AuthProvider()));
      await tester.pumpAndSettle();
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('Continuar con Google'), findsNothing);
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
    },
  );

  testWidgets('Main tabs fit a compact phone with enlarged body text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 620);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(AnatomyAtlas.load);
    await tester.pumpWidget(_host(AppProvider(), textScale: 1.45));
    for (final tab in ['Diario', 'Progreso', 'Entreno', 'Perfil']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      if (tab == 'Entreno') {
        final atlas = find.text('Mapa muscular');
        await tester.scrollUntilVisible(
          atlas.hitTestable(),
          130,
          scrollable: find.descendant(
            of: find.byType(TrainingScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(atlas);
        await tester.pumpAndSettle();
        expect(find.byType(MuscleMap), findsOneWidget);
        final posterior = find.byTooltip('Vista posterior');
        await tester.ensureVisible(posterior);
        await tester.pumpAndSettle();
        await tester.tap(posterior);
        await tester.pumpAndSettle();
        expect(find.text('Espalda alta y dorsales'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('Manual food entry updates the selected diary total', (
    tester,
  ) async {
    final diary = _TestDiary();
    await tester.pumpWidget(_host(diary));
    await tester.scrollUntilVisible(
      find.text('Registrar alimento'),
      130,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Registrar alimento'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Menú de prueba');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear «Menú de prueba»'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(fields.at(0)).controller!.text,
      'Menú de prueba',
    );
    await tester.enterText(fields.at(1), '412');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(diary.logsForDay(DateTime.now()).single.calories, 412);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('412'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A late product result cannot replace a newer search', (
    tester,
  ) async {
    await tester.runAsync(FoodSearchService.loadCatalog);
    final response = Completer<List<FoodResult>>();
    var calls = 0;
    await tester.pumpWidget(
      _host(
        AppProvider(),
        home: SearchScreen(
          day: DateTime.now(),
          findProducts: (_) {
            calls++;
            return response.future;
          },
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'producto anterior');
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.byTooltip('Buscar alimentos'));
    await tester.pump();
    expect(calls, 1);
    await tester.enterText(find.byType(TextField), 'aguacate');
    response.complete([
      const FoodResult(
        name: 'Resultado obsoleto',
        calories: 20,
        protein: 2,
        carbs: 2,
        fat: 0,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Resultado obsoleto'), findsNothing);
    expect(find.text('Palta (aguacate)'), findsOneWidget);
  });

  testWidgets('Food search opens an offline result from a regional synonym', (
    tester,
  ) async {
    await tester.runAsync(FoodSearchService.loadCatalog);
    await tester.pumpWidget(_host(AppProvider()));
    await tester.scrollUntilVisible(
      find.text('Registrar alimento'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Registrar alimento'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'aguacate');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Palta (aguacate)'));
    await tester.pumpAndSettle();
    expect(find.text('Valores de la porción'), findsOneWidget);
    expect(find.text('160'), findsOneWidget);
  });

  testWidgets('New session adds another set and saves both together', (
    tester,
  ) async {
    final diary = _TestDiary();
    await tester.pumpWidget(_host(diary));
    await tester.tap(find.text('Entreno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir ejercicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Press de banca'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '55');
    await tester.enterText(fields.at(1), '10');
    await tester.ensureVisible(find.text('Añadir serie'));
    await tester.tap(find.text('Añadir serie'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar sesión'));
    await tester.pumpAndSettle();
    expect(diary.training.map((set) => set.load), [55, 55]);
    expect(diary.training.map((set) => set.reps), [10, 10]);
    expect(diary.training.map((set) => set.sessionId).toSet().length, 1);
    expect(tester.takeException(), isNull);
  });
}

Widget _host(
  AppProvider diary, {
  double textScale = 1,
  Widget home = const MainShell(),
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => diary),
    ChangeNotifierProvider(create: (_) => AuthProvider()),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  ),
);

class _TestDiary extends AppProvider {
  final _logs = <FoodLog>[];
  final _sets = <TrainingSet>[];

  @override
  List<TrainingSet> get training => _sets;

  @override
  Future<void> addTrainingSession(List<TrainingSet> sets) async {
    _sets.insertAll(0, sets);
    notifyListeners();
  }

  @override
  List<FoodLog> logsForDay(DateTime day) => _logs
      .where(
        (log) =>
            AppProvider.dayKey(
              DateTime.fromMillisecondsSinceEpoch(log.timestamp),
            ) ==
            AppProvider.dayKey(day),
      )
      .toList();

  @override
  Future<void> addFood(
    String name,
    int calories,
    int protein,
    int carbs,
    int fat, {
    DateTime? at,
    Uint8List? photo,
  }) async {
    _logs.add(
      FoodLog(
        id: 1,
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        timestamp: (at ?? DateTime.now()).millisecondsSinceEpoch,
      ),
    );
    notifyListeners();
  }
}
