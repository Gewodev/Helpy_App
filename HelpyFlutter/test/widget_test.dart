import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/main.dart';
import 'package:helpy_flutter/models/focus_session.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/habits_screen.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/onboarding_screen.dart';
import 'package:helpy_flutter/screens/profile_screen.dart';
import 'package:helpy_flutter/screens/scan_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/training_screen.dart';
import 'package:helpy_flutter/screens/welcome_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/gemini_service.dart';
import 'package:helpy_flutter/theme/app_colors.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/theme/theme_controller.dart';
import 'package:helpy_flutter/widgets/exercise_animation.dart';
import 'package:helpy_flutter/widgets/exercise_character.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';
import 'package:provider/provider.dart';

void main() {
  test('Official Helpy brand assets are bundled cleanly', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final logoBytes = await rootBundle.load('assets/helpy-logotipo.png');
    final markBytes = await rootBundle.load('assets/helpy-mark.png');
    final isotypeSvg = await rootBundle.loadString('assets/helpy-isotipo.svg');
    expect(logoBytes.lengthInBytes, greaterThan(1000));
    expect(markBytes.lengthInBytes, greaterThan(1000));
    expect(isotypeSvg, contains('<svg'));
    expect(isotypeSvg, contains('#1D1D1F'));
    expect(isotypeSvg, contains('#5C6470'));
    expect(isotypeSvg, contains('M55.92 7.28'));
    expect(isotypeSvg, isNot(contains('<rect')));
  });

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

  testWidgets(
    'Approved navigation order, central + sheet and atlas fit 320dp phone at 145% text scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 620);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.runAsync(AnatomyAtlas.load);
      await tester.pumpWidget(_host(AppProvider(), textScale: 1.45));

      // Verify exact bottom navigation order and single registration CTA.
      final navX = [
        for (final label in ['Diario', 'Hábitos', 'Entreno', 'Perfil'])
          tester.getCenter(find.text(label)).dx,
      ];
      expect(navX, orderedEquals([...navX]..sort()));
      expect(find.byTooltip('Añadir alimento'), findsOneWidget);
      expect(find.byTooltip('Modo concentración'), findsNothing);
      expect(find.text('Música de enfoque'), findsNothing);

      for (final tab in ['Diario', 'Hábitos', 'Entreno', 'Perfil']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();

        if (tab == 'Hábitos') {
          await tester.tap(find.text('Enfoque'));
          await tester.pumpAndSettle();
          expect(
            find.text('Modo horizontal pantalla completa'),
            findsOneWidget,
          );
          expect(find.text('Música de enfoque'), findsNothing);
          expect(find.text('Spotify'), findsNothing);
          expect(find.text('YouTube Music'), findsNothing);
          await tester.tap(find.text('Hábitos').first);
          await tester.pumpAndSettle();
        }

        if (tab == 'Entreno') {
          final atlas = find.text('Mapa muscular');
          await tester.scrollUntilVisible(
            atlas.hitTestable(),
            130,
            scrollable: find
                .descendant(
                  of: find.byType(TrainingScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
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

        if (tab == 'Perfil') {
          await tester.tap(find.text('Progreso'));
          await tester.pumpAndSettle();
          expect(find.text('Energía diaria'), findsOneWidget);
          expect(find.text('Hidratación'), findsWidgets);
          expect(find.text('Enfoque hoy'), findsNothing);
          await tester.tap(find.text('Mi cuenta'));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull, reason: tab);
      }

      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      expect(find.text('Tomar foto'), findsOneWidget);
      expect(find.text('Buscar alimento'), findsOneWidget);
      expect(find.text('Escanear código'), findsOneWidget);
      expect(find.text('Elegir de la galería'), findsOneWidget);
      expect(find.text('Crear alimento'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Añadir alimento'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Central add sheet preserves selected historical date when logging food',
    (tester) async {
      final diary = _TestDiary();
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(_host(diary));
      await tester.pumpAndSettle();

      await tester.tap(find.text('${yesterday.day}').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear alimento'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Menú de prueba');
      await tester.enterText(fields.at(1), '412');
      await tester.tap(find.text('Desayuno'));
      await tester.pumpAndSettle();
      final saveButton = find.textContaining('Agregar a');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(diary.logsForDay(yesterday).single.calories, 412);
      expect(diary.logsForDay(yesterday).single.mealType, 'desayuno');
      expect(diary.logsForDay(DateTime.now()), isEmpty);
      expect(find.textContaining('412'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Menú de prueba'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Menú de prueba'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Central add sheet routes camera, barcode and gallery options to ScanScreen',
    (tester) async {
      const pickerChannel = MethodChannel('plugins.flutter.io/image_picker');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        pickerChannel,
        (_) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          pickerChannel,
          null,
        ),
      );

      await tester.pumpWidget(_host(_TestDiary()));
      await tester.pumpAndSettle();

      for (final option in [
        (label: 'Escanear código', action: ScanEntryAction.barcode),
        (label: 'Tomar foto', action: ScanEntryAction.camera),
        (label: 'Elegir de la galería', action: ScanEntryAction.gallery),
      ]) {
        await tester.tap(find.byTooltip('Añadir alimento'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(option.label));
        await tester.pumpAndSettle();

        final screen = tester.widget<ScanScreen>(find.byType(ScanScreen));
        expect(screen.initialAction, option.action);
        expect(find.text('Abrir escáner'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'AI photo consent shows explicit destination host and stays local without HELPY_PHOTO_API',
    (tester) async {
      await tester.pumpWidget(
        _host(
          _TestDiary(),
          home: ScanScreen(
            day: DateTime.now(),
            gemini: GeminiService(
              endpoint: 'https://photo.helpy.test/estimate',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tomar foto'));
      await tester.pumpAndSettle();
      expect(find.text('Analizar plato con IA'), findsOneWidget);
      expect(
        find.textContaining('copia reducida de la foto a photo.helpy.test'),
        findsOneWidget,
      );
      expect(find.text('Continuar con IA'), findsOneWidget);
      expect(find.text('Usar foto sin IA'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _host(
          _TestDiary(),
          home: ScanScreen(
            day: DateTime.now(),
            gemini: GeminiService(endpoint: ''),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Guarda una foto privada en tu dispositivo junto con tus valores.',
        ),
        findsOneWidget,
      );
      expect(find.text('Conectar IA de fotos'), findsNothing);
    },
  );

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

  testWidgets(
    'Food search resolves regional synonym without exposing provider names',
    (tester) async {
      await tester.runAsync(FoodSearchService.loadCatalog);
      await tester.pumpWidget(_host(_TestDiary()));
      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buscar alimento'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'aguacate');
      await tester.pumpAndSettle();
      expect(find.textContaining('USDA'), findsNothing);
      expect(find.textContaining('Open Food Facts'), findsNothing);

      await tester.tap(find.text('Palta (aguacate)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Valores de la porción'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Valores de la porción'), findsOneWidget);
      expect(find.textContaining('160'), findsWidgets);
      expect(find.text('Ajustar valores'), findsOneWidget);
      await tester.tap(find.text('Ajustar valores'));
      await tester.pumpAndSettle();
      expect(find.text('160'), findsWidgets);
      expect(find.textContaining('USDA'), findsNothing);
      expect(find.textContaining('Open Food Facts'), findsNothing);
    },
  );

  testWidgets('FoodEditor keeps clean layout with null source', (tester) async {
    await tester.pumpWidget(
      _host(
        _TestDiary(),
        home: FoodEditor(
          day: DateTime.now(),
          food: const FoodResult(
            name: 'Yogur natural',
            source: 'Open Food Facts',
            serving: '100 g',
            calories: 62,
            protein: 4,
            carbs: 5,
            fat: 3,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Open Food Facts'), findsNothing);
    expect(find.text('Balance de energía'), findsOneWidget);
  });

  testWidgets(
    'Hábitos tab creates and marks a starter habit completed cleanly',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(_host(diary));
      await tester.tap(find.text('Hábitos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Beber 2 L de agua'));
      await tester.pumpAndSettle();
      expect(diary.habits.length, 1);

      await tester.tap(find.byTooltip('Marcar Beber 2 L de agua hoy'));
      await tester.pumpAndSettle();
      expect(diary.habitsDoneCountOn(DateTime.now()), 1);
    },
  );

  testWidgets(
    'New session adds another set, starts rest and saves atomically',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(_host(diary));
      await tester.tap(find.text('Entreno'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Empezar sesión'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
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
      await tester.tap(find.byTooltip('Completar serie 1'));
      await tester.pump();
      expect(find.textContaining('Descanso'), findsOneWidget);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Añadir serie'));
      await tester.tap(find.text('Añadir serie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar sesión'));
      await tester.pumpAndSettle();
      expect(diary.training.map((set) => set.load), [55, 55]);
      expect(diary.training.map((set) => set.reps), [10, 10]);
      expect(diary.training.map((set) => set.sessionId).toSet().length, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AnimatedExercisePreview cycles between Inicio and Final', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AnimatedExercisePreview(exercise: exercises.first),
        ),
      ),
    );
    expect(find.text('Inicio'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Final'), findsOneWidget);
  });

  testWidgets(
    'Interactive 4-step OnboardingScreen fits 320dp at 145% scale and saves profile',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 620);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(diary, textScale: 1.45, home: const OnboardingScreen()),
      );
      await tester.pumpAndSettle();

      // Step 1: Objective
      expect(find.text('Paso 1 de 4'), findsOneWidget);
      await tester.tap(find.text('Bajar Grasa'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Step 2: Sex + Age (verify sex guard works, then pick)
      expect(find.text('Paso 2 de 4'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 2 de 4'), findsOneWidget);
      await tester.ensureVisible(find.text('Masculino'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masculino'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Step 3: Weight + Height + live BMI
      expect(find.text('Paso 3 de 4'), findsOneWidget);
      expect(find.text('IMC estimado'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Step 4: Activity + live Bosque goal preview
      expect(find.text('Paso 4 de 4'), findsOneWidget);
      await tester.ensureVisible(find.text('Moderadamente Activo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Moderadamente Activo'));
      await tester.scrollUntilVisible(
        find.text('Meta diaria estimada'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Meta diaria estimada'), findsOneWidget);
      await tester.tap(find.text('Guardar perfil'));
      await tester.pumpAndSettle();

      expect(diary.savedProfile?.mainGoal, 'Bajar Grasa');
      expect(diary.savedProfile?.sex, 'M');
      expect(diary.savedProfile?.activityLevel, 'Moderadamente Activo');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dark mode renders WelcomeScreen, MainShell and theme toggle without overflow at 320dp 145%',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 620);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      HelpyThemeController.instance.resetForTest(ThemeMode.dark);
      addTearDown(() => HelpyThemeController.instance.resetForTest());

      await tester.pumpWidget(
        _host(
          AppProvider(),
          textScale: 1.45,
          themeMode: ThemeMode.dark,
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsOneWidget);
      await tester.tap(find.byTooltip('Cambiar tema'));
      await tester.pumpAndSettle();
      expect(HelpyThemeController.instance.mode, ThemeMode.light);
      expect(tester.takeException(), isNull);

      HelpyThemeController.instance.resetForTest(ThemeMode.dark);
      await tester.pumpWidget(
        _host(_TestDiary(), textScale: 1.45, themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      for (final tab in ['Diario', 'Hábitos', 'Entreno', 'Perfil']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'dark-$tab');
      }

      final profileScroll = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final darkChoice = find.text('Oscuro');
      await tester.scrollUntilVisible(
        find.text('Conexiones'),
        150,
        scrollable: profileScroll,
      );
      await tester.ensureVisible(darkChoice);
      await tester.pumpAndSettle();
      await tester.tap(darkChoice);
      await tester.pumpAndSettle();
      expect(HelpyThemeController.instance.mode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Cal AI Diario macro rings and Fitia 1-tap quick-add work smoothly',
    (tester) async {
      final diary = _TestDiary();
      final today = DateTime.now();
      await tester.pumpWidget(
        _host(
          diary,
          home: Scaffold(
            body: HomeScreen(day: today, today: today, onDateChanged: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Calorías restantes'), findsOneWidget);
      expect(find.text('Proteínas'), findsOneWidget);
      expect(find.text('Carbos'), findsOneWidget);
      expect(find.text('Grasas'), findsOneWidget);

      await tester.pumpWidget(_host(diary, home: SearchScreen(day: today)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proteínas'));
      await tester.pumpAndSettle();
      final addBtns = find.byTooltip('Añadir');
      expect(addBtns, findsWidgets);
      await tester.tap(addBtns.first);
      await tester.pumpAndSettle();
      expect(diary.logsForDay(today), isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GuidedWorkoutScreen warmup, steppers and rest chronograph save sets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 620);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(
          diary,
          textScale: 1.45,
          home: GuidedWorkoutScreen(
            routineName: 'Empuje guía',
            exercises: [exercises.first],
            targetSets: 2,
            targetReps: 8,
            defaultLoadKg: 20,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Movilidad articular'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Temporizador ')), findsOneWidget);
      await tester.ensureVisible(find.text('Saltar calentamiento'));
      await tester.pump();
      await tester.tap(find.text('Saltar calentamiento'));
      await tester.pump();
      expect(find.byType(HelpyExerciseFigure), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Temporizador ')), findsOneWidget);
      await tester.ensureVisible(find.text('Completar serie'));
      await tester.pump();
      await tester.tap(find.text('Completar serie'));
      await tester.pump();
      expect(find.text('Descanso entre series'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Temporizador ')), findsOneWidget);
      await tester.ensureVisible(find.text('Saltar descanso'));
      await tester.pump();
      await tester.tap(find.text('Saltar descanso'));
      await tester.pump();
      expect(find.text('Serie 2 de 2'), findsOneWidget);
      await tester.ensureVisible(find.text('Completar serie'));
      await tester.pump();
      await tester.tap(find.text('Completar serie'));
      await tester.pumpAndSettle();
      expect(diary.training.length, 2);
      expect(diary.training.first.load, 20);
      expect(diary.training.first.reps, 8);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'FoodRagEngine parses dishes and multi-ingredient Spanish prompts locally',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final dish = await FoodRagEngine.instance.analyzePrompt(
        'arroz con pollo',
      );
      expect(dish, isNotNull);
      expect(dish!.calories, greaterThan(300));
      expect(dish.source, 'Estimación RAG local');

      final prompt = await FoodRagEngine.instance.analyzePrompt(
        '2 huevos con pan integral y medio aguacate',
      );
      expect(prompt, isNotNull);
      expect(prompt!.protein, greaterThan(10));
      expect(prompt.details, contains('g'));

      final suggestions = await FoodRagEngine.instance.suggestDishes('salmon');
      expect(suggestions, isNotEmpty);
    },
  );

  testWidgets(
    'HabitsScreen reminder preset persists schedule on created habit',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(diary, home: const Scaffold(body: HabitsScreen())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuevo hábito'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Hidratación AM');
      await tester.pump();
      await Scrollable.ensureVisible(
        tester.element(find.text('08:00')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('08:00'));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Guardar hábito')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar hábito'));
      await tester.pumpAndSettle();
      expect(diary.habits.single.reminderTime, '08:00');
      expect(find.text('Recordatorios pendientes'), findsOneWidget);
      expect(find.textContaining('08:00'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ChipTheme preserves readable contrast on ActionChip and ChoiceChip',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Wrap(
              children: [
                ActionChip(label: const Text('Acción'), onPressed: () {}),
                ChoiceChip(
                  label: const Text('Inactivo'),
                  selected: false,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Text('Activo'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      final actionStyle = DefaultTextStyle.of(
        tester.element(find.text('Acción')),
      ).style;
      final unselectedStyle = DefaultTextStyle.of(
        tester.element(find.text('Inactivo')),
      ).style;
      final selectedStyle = DefaultTextStyle.of(
        tester.element(find.text('Activo')),
      ).style;

      expect(actionStyle.color, HelpyTokens.light.ink);
      expect(unselectedStyle.color, HelpyTokens.light.ink);
      expect(selectedStyle.color, HelpyTokens.light.onAccent);
    },
  );
}

Widget _host(
  AppProvider diary, {
  double textScale = 1,
  ThemeMode themeMode = ThemeMode.light,
  Widget home = const MainShell(),
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => diary),
    ChangeNotifierProvider(create: (_) => AuthProvider()),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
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
  final _habits = <Habit>[];
  final _habitDays = <int, Set<int>>{};
  final _focus = <FocusSession>[];
  final _heights = <({DateTime date, double height})>[];
  Uint8List? _avatarPhoto;
  UserProfile? savedProfile;
  int _nextId = 1;

  @override
  Uint8List? get profilePhoto => _avatarPhoto;

  @override
  List<({DateTime date, double height})> get heightHistory => _heights;

  @override
  Future<void> saveProfilePhoto(Uint8List? bytes) async {
    _avatarPhoto = bytes;
    notifyListeners();
  }

  @override
  Future<void> logBodyMetrics({
    required double weight,
    required double height,
  }) async {
    final base = savedProfile ?? UserProfile.defaults;
    savedProfile = base.copyWith(weight: weight, height: height);
    _heights.add((date: DateTime.now(), height: height));
    notifyListeners();
  }

  @override
  UserProfile get profile => savedProfile ?? super.profile;

  @override
  Future<bool> loadDay(DateTime day) async => true;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    savedProfile = profile;
    notifyListeners();
  }

  @override
  List<TrainingSet> get training => _sets;

  @override
  List<Habit> get habits => _habits;

  @override
  Set<int> habitDaysFor(int habitId) => _habitDays[habitId] ?? const {};

  @override
  bool isHabitDoneOn(int habitId, DateTime day) =>
      (_habitDays[habitId] ?? const {}).contains(AppProvider.dayKey(day));

  @override
  int habitsDoneCountOn(DateTime day) {
    final k = AppProvider.dayKey(day);
    return _habits
        .where((h) => (_habitDays[h.id] ?? const {}).contains(k))
        .length;
  }

  @override
  Future<void> addHabit(
    String title, {
    required String iconKey,
    required int colorValue,
    int targetDaysPerWeek = 7,
    String? reminderTime,
  }) async {
    final id = _nextId++;
    _habits.add(
      Habit(
        id: id,
        title: title,
        iconKey: iconKey,
        colorValue: colorValue,
        targetDaysPerWeek: targetDaysPerWeek,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        reminderTime: reminderTime,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> updateHabitReminder(int habitId, String? reminderTime) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx >= 0) {
      _habits[idx] = _habits[idx].copyWith(reminderTime: reminderTime);
      notifyListeners();
    }
  }

  @override
  Future<bool> toggleHabit(int habitId, DateTime day) async {
    final k = AppProvider.dayKey(day);
    final set = _habitDays.putIfAbsent(habitId, () => <int>{});
    final added = set.add(k);
    if (!added) set.remove(k);
    notifyListeners();
    return added;
  }

  @override
  List<FocusSession> get focusSessions => _focus;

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
    String? mealType,
  }) async {
    _logs.add(
      FoodLog(
        id: _nextId++,
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        mealType: mealType ?? defaultMealTypeForTime(at ?? DateTime.now()),
        timestamp: (at ?? DateTime.now()).millisecondsSinceEpoch,
      ),
    );
    notifyListeners();
  }
}
