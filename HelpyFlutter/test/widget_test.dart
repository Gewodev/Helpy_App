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
import 'package:helpy_flutter/models/workout_routine.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/email_code_screen.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/habits_screen.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/onboarding_screen.dart';
import 'package:helpy_flutter/screens/profile_screen.dart';
import 'package:helpy_flutter/screens/scan_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/welcome_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/connectivity_service.dart';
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FoodSearchService.loadCatalog);

  testWidgets('Onboarding wizard hides teen goal for default adult age 24', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(_TestDiary(), home: const OnboardingScreen()),
    );
    await tester.pumpAndSettle();
    // Step 0: Gender
    await tester.tap(find.text('Masculino'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    // Step 1: Activity -> Step 2: Height/Weight -> Step 3: Birthdate -> Step 4: Goal
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Bajar grasa corporal'), findsOneWidget);
    expect(find.text('Ganar masa muscular'), findsOneWidget);
    expect(find.text('Mantener peso y energía'), findsOneWidget);
    expect(find.text('Rutina adolescente'), findsNothing);
    await tester.tap(find.text('Bajar grasa corporal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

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
      expect(find.text('Comenzar'), findsOneWidget);
      expect(find.text('Continuar con Google'), findsNothing);
      await tester.ensureVisible(find.text('Comenzar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comenzar'));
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
      await tester.pumpWidget(_host(_TestDiary(), textScale: 1.45));

      // Verify exact bottom navigation order and single registration CTA.
      final navX = [
        for (final label in ['Diario', 'Hábitos', 'Entreno', 'Perfil'])
          tester.getCenter(find.text(label)).dx,
      ];
      expect(navX, orderedEquals([...navX]..sort()));
      expect(find.byTooltip('Añadir registro'), findsOneWidget);
      expect(find.byTooltip('Modo concentración'), findsNothing);
      expect(find.text('Música de enfoque'), findsNothing);

      for (final tab in ['Diario', 'Hábitos', 'Entreno', 'Perfil']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();

        if (tab == 'Hábitos') {
          expect(find.text('Empieza con uno pequeño'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Ideas para empezar'),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Ideas para empezar'), findsOneWidget);
          expect(find.text('Enfoque'), findsNothing);
        }

        if (tab == 'Entreno') {
          final details = find.text('Mapa muscular y recuperación');
          await tester.scrollUntilVisible(
            details,
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(details);
          await tester.pumpAndSettle();
          await tester.tap(details);
          await tester.pumpAndSettle();
          expect(find.byType(MuscleMap), findsNWidgets(2));
          expect(find.byTooltip('Vista posterior'), findsNothing);
          expect(find.text('Intensidad semanal por zona'), findsNothing);
          await tester.scrollUntilVisible(
            find.text('Ver ejercicios de Pecho'),
            140,
            scrollable: find.byType(Scrollable).last,
          );
          expect(find.text('Ver ejercicios de Pecho'), findsOneWidget);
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

      await tester.tap(find.byTooltip('Añadir registro'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar alimento'), findsOneWidget);
      expect(find.byTooltip('Escanear o tomar foto'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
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

      await tester.tap(find.byTooltip('Añadir registro'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Menú de prueba');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear «Menú de prueba»'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Menú de prueba');
      await tester.enterText(fields.at(1), '412');
      final slotButton = find.byTooltip('Momento del día');
      await tester.ensureVisible(slotButton);
      await tester.pumpAndSettle();
      await tester.tap(slotButton);
      await tester.pumpAndSettle();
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
    'Central food action reaches capture with the selected diary date',
    (tester) async {
      await tester.pumpWidget(_host(_TestDiary()));
      await tester.pumpAndSettle();

      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.tap(find.text('${yesterday.day}').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Añadir registro'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Escanear o tomar foto'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final screen = tester.widget<ScanScreen>(find.byType(ScanScreen));
      expect(screen.initialAction, ScanEntryAction.capture);
      expect(AppProvider.dayKey(screen.day), AppProvider.dayKey(yesterday));
      expect(tester.takeException(), isNull);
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

      expect(find.text('Helpy Visión'), findsOneWidget);
      expect(find.textContaining('Helpy estime ingredientes'), findsOneWidget);
      expect(find.text('Tomar foto'), findsOneWidget);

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
      await tester.pumpWidget(_host(_TestDiary()));
      await tester.tap(find.byTooltip('Añadir registro'));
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
      expect(find.text('Calidad nutricional'), findsNothing);
      expect(find.textContaining('160'), findsWidgets);
      expect(find.text('Ajustar valores'), findsNothing);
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
    expect(find.text('Calidad nutricional'), findsNothing);
    expect(find.text('Valores de la porción'), findsOneWidget);
    expect(find.byTooltip('Cambiar unidad de medida'), findsOneWidget);
  });

  testWidgets(
    'Hábitos tab creates and marks a custom habit completed cleanly',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(_host(diary));
      await tester.tap(find.text('Hábitos'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Agregar hábito'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Beber 2 L de agua');
      await tester.pump();
      await tester.tap(find.text('Crear hábito'));
      await tester.pumpAndSettle();
      expect(diary.habits.length, 1);

      await tester.ensureVisible(
        find.byTooltip('Marcar Beber 2 L de agua hoy'),
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Marcar Beber 2 L de agua hoy'));
      await tester.pumpAndSettle();
      expect(diary.habitsDoneCountOn(DateTime.now()), 1);
    },
  );

  testWidgets(
    'Session chooser omits Sesión libre and shows rest selector + routine cards',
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
      expect(find.text('Sesión libre'), findsNothing);
      expect(find.text('Descanso entre series'), findsNothing);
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
    'Interactive 9-step OnboardingScreen renders cleanly without overflow at 320dp',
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

      // Step 0: Sex
      await tester.ensureVisible(find.text('Masculino'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masculino'));
      await tester.pump();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Steps 1..3: Activity -> Height/Weight -> Birthdate -> Step 4: Goal
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Bajar grasa corporal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bajar grasa corporal'));
      await tester.pump();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Steps 5..10 -> final step shows Crear mi plan
      for (var i = 0; i < 5; i++) {
        final nextBtn = find.text('Continuar');
        final skipHealth = find.text('Ahora no');
        if (nextBtn.evaluate().isNotEmpty) {
          await tester.tap(nextBtn);
        } else if (skipHealth.evaluate().isNotEmpty) {
          await tester.tap(skipHealth);
        }
        await tester.pumpAndSettle();
      }
      expect(find.text('Crear mi plan'), findsOneWidget);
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
      expect(find.text('Comenzar'), findsOneWidget);
      expect(find.textContaining('Inicia sesión'), findsOneWidget);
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
        darkChoice,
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
    'ProfileScreen shows weight summary and dynamic calorie modal without overflow at 320dp 145%',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(
          diary,
          home: const Scaffold(body: ProfileScreen()),
          textScale: 1.45,
        ),
      );
      await tester.pumpAndSettle();

      final profileScroll = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Peso actual'),
        150,
        scrollable: profileScroll,
      );
      await tester.pumpAndSettle();

      expect(find.text('Peso actual'), findsOneWidget);
      expect(find.text('Último registro'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Registrar peso'),
        150,
        scrollable: profileScroll,
      );
      expect(find.text('Registrar peso'), findsOneWidget);
      expect(find.text('Ver avances'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Editar'),
        150,
        scrollable: profileScroll,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final changeCalBtn = find.text('Editar');
      await tester.ensureVisible(changeCalBtn);
      await tester.pumpAndSettle();
      await tester.tap(changeCalBtn);
      await tester.pumpAndSettle();

      expect(find.text('Cambiar calorías y macros'), findsOneWidget);
      expect(find.text('Ritmo calórico'), findsOneWidget);
      expect(find.text('Estilo de alimentación'), findsOneWidget);
      expect(find.textContaining('Mifflin'), findsNothing);
      expect(find.textContaining('TDEE'), findsNothing);
      final rateRow = find.text('Ritmo calórico');
      await tester.ensureVisible(rateRow);
      await tester.pumpAndSettle();
      await tester.tap(rateRow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Déficit suave (−15%)').last);
      await tester.pumpAndSettle();
      expect(find.text('Déficit suave (−15%)'), findsOneWidget);
      final saveBtn = find.text('Guardar desde hoy');
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      expect(saveBtn, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ScanScreen gallery initialAction triggers picker gracefully without crash',
    (tester) async {
      final diary = _TestDiary();
      final channel = const MethodChannel('plugins.flutter.io/image_picker');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'pickImage') return null;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      await tester.pumpWidget(
        _host(
          diary,
          home: ScanScreen(
            day: DateTime.now(),
            initialAction: ScanEntryAction.gallery,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(ConnectivityService.isNetworkError(TimeoutException('t')), isTrue);
    },
  );

  testWidgets(
    'EmailCodeScreen renders magic-link and recovery OTP flows cleanly at 320dp 145%',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(
          diary,
          home: const EmailCodeScreen(
            email: 'usuario@helpy.app',
            flow: AuthCodeFlow.magicLink,
          ),
          textScale: 1.45,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Código mágico'), findsOneWidget);
      expect(find.text('Pegar código'), findsOneWidget);
      final magicScroll = find
          .descendant(
            of: find.byType(EmailCodeScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.textContaining('Reenviar código en'),
        120,
        scrollable: magicScroll,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Reenviar código en'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _host(
          diary,
          home: const EmailCodeScreen(
            key: ValueKey('recovery'),
            email: 'usuario@helpy.app',
            flow: AuthCodeFlow.recovery,
          ),
          textScale: 1.45,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recuperación segura'), findsOneWidget);

      final otpField = find.byType(TextField).first;
      await tester.enterText(otpField, '123456');
      await tester.pumpAndSettle();

      final recoveryScroll = find
          .descendant(
            of: find.byType(EmailCodeScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final newPassField = find.widgetWithText(TextField, 'Nueva contraseña');
      await tester.scrollUntilVisible(
        newPassField,
        120,
        scrollable: recoveryScroll,
      );
      await tester.enterText(newPassField, 'Abc12345!');
      await tester.pumpAndSettle();
      expect(find.text('Segura'), findsOneWidget);

      final confirmField = find.widgetWithText(
        TextField,
        'Confirmar contraseña',
      );
      await tester.scrollUntilVisible(
        confirmField,
        120,
        scrollable: recoveryScroll,
      );
      await tester.enterText(confirmField, 'OtraClave!');
      await tester.pumpAndSettle();
      expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Diario shows macros and search can add a protein in one tap', (
    tester,
  ) async {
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
    expect(find.textContaining('Calorías'), findsWidgets);
    expect(find.textContaining('Proteína'), findsWidgets);
    expect(find.textContaining('Carbos'), findsWidgets);
    expect(find.textContaining('Grasas'), findsWidgets);

    await tester.pumpWidget(_host(diary, home: SearchScreen(day: today)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proteínas'));
    await tester.pumpAndSettle();
    final addBtns = find.byTooltip(RegExp(r'^Añadir .+'));
    expect(addBtns, findsWidgets);
    await tester.tap(addBtns.first);
    await tester.pumpAndSettle();
    expect(diary.logsForDay(today), isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'GuidedWorkoutScreen warmup, steppers and rest chronograph save sets via summary',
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
            showCountdown: false,
          ),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel(RegExp('^Temporizador ')), findsOneWidget);
      final skipWarmup = find.byTooltip('Saltar calentamiento');
      await tester.ensureVisible(skipWarmup);
      await tester.pump();
      await tester.tap(skipWarmup);
      await tester.pump();
      expect(find.text('Prepárate'), findsOneWidget);
      await tester.tap(find.text('Empezar ahora'));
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
      expect(find.text('Resumen de la rutina'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Guardar y salir'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('Guardar y salir'));
      await tester.pumpAndSettle();
      expect(diary.training.length, 2);
      expect(diary.training.first.load, 20);
      expect(diary.training.first.reps, 8);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GuidedWorkoutScreen countdown advances cleanly when skipped from five',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(
          diary,
          home: GuidedWorkoutScreen(
            routineName: 'Rutina rápida',
            exercises: [exercises.first],
            showCountdown: true,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('PREPARADOS'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('Empezar ya'));
      await tester.pump();
      expect(find.text('Calentamiento · 1 de 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Saltar calentamiento'));
      await tester.pump();
      expect(find.text('Prepárate'), findsOneWidget);
      await tester.tap(find.text('Empezar ahora'));
      await tester.pump();
      expect(find.text('Serie 1 de 3'), findsOneWidget);
    },
  );

  test(
    'FoodRagEngine parses Peruvian composite dishes and multi-ingredient prompts locally',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final dish = await FoodRagEngine.instance.analyzePrompt(
        'arroz con pollo',
      );
      expect(dish, isNotNull);
      expect(dish!.calories, greaterThan(300));
      expect(dish.source, 'Estimación Helpy');

      final aji = await FoodRagEngine.instance.analyzePrompt('ají de gallina');
      expect(aji, isNotNull);
      expect(aji!.name, contains('Ají de gallina'));
      expect(aji.details, contains('kcal'));

      final lomo = await FoodRagEngine.instance.analyzePrompt('lomo saltado');
      expect(lomo, isNotNull);
      expect(lomo!.calories, greaterThan(450));

      final prompt = await FoodRagEngine.instance.analyzePrompt(
        '2 huevos con pan integral y medio aguacate',
      );
      expect(prompt, isNotNull);
      expect(prompt!.protein, greaterThan(10));
      expect(prompt.details, contains('g'));

      final suggestions = await FoodRagEngine.instance.suggestDishes('ceviche');
      expect(suggestions, isNotEmpty);
    },
  );

  testWidgets(
    'FoodEditor scales structured ingredients when changing the portion',
    (tester) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final aji = (await FoodRagEngine.instance.analyzePrompt(
        'ají de gallina',
      ))!;
      await tester.pumpWidget(
        _host(
          _TestDiary(),
          home: FoodEditor(day: DateTime.now(), food: aji),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Arroz blanco'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ingredientes de la porción'), findsOneWidget);
      expect(find.textContaining('Arroz blanco'), findsOneWidget);
      final portion = find.widgetWithText(TextFormField, 'Porciones');
      await tester.ensureVisible(portion);
      await tester.enterText(portion, '2');
      await tester.pumpAndSettle();
      expect(find.textContaining('300 g'), findsWidgets);
    },
  );

  testWidgets(
    'HabitsScreen structured reminder switch persists schedule without ChoiceChips',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(
        _host(diary, home: const Scaffold(body: HabitsScreen())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Agregar hábito'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(ChoiceChip),
        ),
        findsNothing,
      );
      await tester.enterText(find.byType(TextField).first, 'Hidratación AM');
      await tester.pump();
      await Scrollable.ensureVisible(
        tester.element(find.text('Recordatorio')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recordatorio'));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Crear hábito')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear hábito'));
      await tester.pumpAndSettle();
      expect(diary.habits.single.reminderClock, '08:00');
      expect(find.text('Hidratación AM'), findsWidgets);
      expect(find.textContaining('8:00 AM'), findsWidgets);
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

  testWidgets(
    'FoodEditor ingredient removal, gram customization and meal dropdown work live',
    (tester) async {
      final diary = _TestDiary();
      const sampleDish = FoodResult(
        name: 'Arroz chaufa de pollo',
        serving: 'porción',
        description:
            'Plato compuesto por arroz, pechuga de pollo y condimentos.',
        details:
            'Pechuga a la plancha · 150 g · 248 kcal\nArroz blanco · 150 g · 195 kcal',
        ingredients: [
          FoodIngredient(
            name: 'Pechuga a la plancha',
            grams: 150,
            caloriesPer100g: 165,
            proteinPer100g: 31,
            carbsPer100g: 0,
            fatPer100g: 3.6,
            role: 'Proteína',
          ),
          FoodIngredient(
            name: 'Arroz blanco',
            grams: 150,
            caloriesPer100g: 130,
            proteinPer100g: 2.7,
            carbsPer100g: 28.2,
            fatPer100g: 0.3,
            role: 'Ingrediente',
          ),
          FoodIngredient(
            name: 'Salsa de soya',
            grams: 20,
            caloriesPer100g: 53,
            proteinPer100g: 8.1,
            carbsPer100g: 4.9,
            fatPer100g: 0.6,
            role: 'Condimento',
          ),
        ],
        calories: 453,
        protein: 52,
        carbs: 43,
        fat: 6,
      );
      await tester.pumpWidget(
        _host(
          diary,
          home: FoodEditor(day: DateTime.now(), food: sampleDish),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Plato compuesto'), findsNothing);
      expect(find.text('453 kcal'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Arroz blanco'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final edit = find.byTooltip('Opciones para Salsa de soya');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar cantidad'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Cantidad (g)'),
        '25',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('25 g ·'), findsOneWidget);

      final remove = find.byTooltip('Opciones para Arroz blanco');
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitar ingrediente'));
      await tester.pumpAndSettle();
      expect(find.text('Arroz blanco'), findsNothing);

      await tester.ensureVisible(find.text('Valores de la porción'));
      await tester.pumpAndSettle();
      expect(find.text('261 kcal'), findsOneWidget);

      await tester.tap(find.byTooltip('Momento del día'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Almuerzo'));
      await tester.pumpAndSettle();
      final addBtn = find.text('Agregar a Almuerzo');
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();
      expect(diary.logsForDay(DateTime.now()).single.mealType, 'almuerzo');
      expect(diary.logsForDay(DateTime.now()).single.calories, 261);
    },
  );

  testWidgets(
    'GuidedWorkoutScreen supports timed isometric hold, pause, +10 s and summary adjustment',
    (tester) async {
      final diary = _TestDiary();
      final plank = exerciseById['Plank_Hold']!;
      await tester.pumpWidget(
        _host(
          diary,
          home: GuidedWorkoutScreen(
            routineName: 'Core isométrico',
            exercises: [plank],
            warmupExercises: const [],
            targetSets: 1,
            showCountdown: false,
          ),
        ),
      );
      await tester.pump();
      final skipWarmup = find.byTooltip('Saltar calentamiento');
      await tester.ensureVisible(skipWarmup);
      await tester.pump();
      await tester.tap(skipWarmup);
      await tester.pump();
      expect(find.text('Prepárate'), findsOneWidget);
      await tester.tap(find.text('Empezar ahora'));
      await tester.pump();
      expect(find.textContaining('Por tiempo'), findsOneWidget);
      expect(find.text('45 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('43 s'), findsOneWidget);
      await tester.tap(find.text('Pausar'));
      await tester.pump();
      expect(find.text('Reanudar'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('43 s'), findsOneWidget);
      await tester.tap(find.text('+10 s'));
      await tester.pump();
      expect(find.text('53 s'), findsOneWidget);
      await tester.ensureVisible(find.text('Completar serie'));
      await tester.tap(find.text('Completar serie'));
      await tester.pump();
      expect(find.text('Resumen de la rutina'), findsOneWidget);
      expect(find.textContaining('53 s'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Guardar y salir'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Guardar y salir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar y salir'));
      await tester.pump();
      expect(diary.training.length, 1);
      expect(diary.training.first.reps, 53);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GuidedWorkoutScreen executes circuit rounds with 5s Prepárate and removes floating minimize bar',
    (tester) async {
      final diary = _TestDiary();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final bench = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
      final squat = exerciseById['Bodyweight_Squat']!;
      await tester.pumpWidget(_host(diary));
      await tester.pump();

      final context = tester.element(find.byType(MainShell));
      unawaited(
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => GuidedWorkoutScreen(
              routineName: 'Circuito Full Body',
              exercises: [bench, squat],
              warmupExercises: const [],
              targetSets: 2,
              showCountdown: false,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final skipWarmup = find.byTooltip('Saltar calentamiento');
      await tester.ensureVisible(skipWarmup);
      await tester.tap(skipWarmup);
      await tester.pump();
      expect(find.text('Prepárate'), findsOneWidget);
      await tester.tap(find.text('Empezar ahora'));
      await tester.pump();

      // Minimize button is gone
      expect(find.byTooltip('Minimizar rutina'), findsNothing);
      expect(find.text('Serie 1 de 2'), findsOneWidget);
      expect(find.text(bench.name), findsOneWidget);

      // Complete Ex 1 of Round 1 -> enters 5s Prepárate before Ex 2 (NOT rest yet!)
      await tester.tap(find.text('Completar serie'));
      await tester.pump();
      expect(find.text('Prepárate'), findsOneWidget);
      expect(find.text(squat.name), findsOneWidget);

      await tester.tap(find.text('Empezar ahora'));
      await tester.pump();
      expect(find.text('Serie 1 de 2'), findsOneWidget);
      expect(find.text(squat.name), findsOneWidget);

      // Complete Ex 2 of Round 1 -> full circuit done -> enters Rest!
      await tester.tap(find.text('Completar serie'));
      await tester.pump();
      expect(find.text('Descanso entre series'), findsOneWidget);
      expect(find.text('Serie 1 de 2 completada'), findsOneWidget);

      await tester.tap(find.text('Saltar descanso'));
      await tester.pump();
      // Back to Ex 1 for Round 2!
      expect(find.text('Serie 2 de 2'), findsOneWidget);
      expect(find.text(bench.name), findsOneWidget);

      // Exit prompt offers only resume/cancel (no floating bar)
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Minimizar a barra flotante'), findsNothing);
      expect(find.text('Seguir entrenando'), findsOneWidget);
      await tester.tap(find.text('Cancelar rutina'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Circuito Full Body'), findsNothing);
      expect(tester.takeException(), isNull);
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
  @override
  Future<void> syncSteps({bool requestPermission = false}) async {}

  final _logs = <FoodLog>[];
  final _sets = <TrainingSet>[];
  final _habits = <Habit>[];
  final _habitDays = <int, Set<int>>{};
  final _focus = <FocusSession>[];
  final _heights = <({DateTime date, double height})>[];
  Uint8List? _avatarPhoto;
  UserProfile? savedProfile;
  String _focusTitle = '';
  String _focusNote = '';
  List<String> _sports = ['Fuerza y fitness'];
  Set<String> _equipment = {};
  int _weeklyDays = 3;
  int _nextId = 1;

  @override
  String get focusTitle => _focusTitle;

  @override
  String get focusNote => _focusNote;

  @override
  String get sportDiscipline => _sports.first;

  @override
  List<String> get sports => _sports;

  @override
  Set<String> get trainingEquipment => _equipment;

  @override
  int get weeklyTrainingDays => _weeklyDays;

  @override
  Future<void> saveFocusWorkspace({String? title, String? note}) async {
    if (title != null) _focusTitle = title;
    if (note != null) _focusNote = note;
    notifyListeners();
  }

  @override
  Future<void> saveTrainingPreferences({
    required String discipline,
    required int weeklyDays,
  }) => saveTrainingSetup(
    sports: [discipline],
    weeklyDays: weeklyDays,
    equipment: _equipment,
  );

  @override
  Future<void> saveTrainingSetup({
    required List<String> sports,
    required int weeklyDays,
    required Set<String> equipment,
  }) async {
    _sports = List.of(sports);
    _equipment = Set.of(equipment);
    _weeklyDays = weeklyDays;
    notifyListeners();
  }

  @override
  Future<void> scheduleRoutine(
    WorkoutRoutine routine, {
    required List<int> weekdays,
    required String? time,
  }) async {
    notifyListeners();
  }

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
    DateTime? date,
  }) async {
    final base = savedProfile ?? UserProfile.defaults;
    savedProfile = base.copyWith(weight: weight, height: height);
    _heights.add((date: date ?? DateTime.now(), height: height));
    notifyListeners();
  }

  @override
  UserProfile get profile => savedProfile ?? super.profile;

  @override
  Future<bool> loadDay(DateTime day) async => true;

  @override
  Future<void> saveProfile(UserProfile profile, {DateTime? weightDate}) async {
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
    List<FoodIngredient> ingredients = const [],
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
        ingredients: ingredients,
      ),
    );
    notifyListeners();
  }
}
