import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'providers/app_provider.dart';
import 'providers/auth_provider.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'widgets/common_widgets.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  const cloudUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://gcczueebdtrasvsfpihu.supabase.co',
  );
  const cloudKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_aMq7y9Kw7kH-lvCz8ilF8A_jJLpuYb-',
  );
  SupabaseClient? cloud;
  if (cloudUrl.isNotEmpty && cloudKey.isNotEmpty) {
    try {
      cloud = (await Supabase.initialize(
        url: cloudUrl,
        publishableKey: cloudKey,
      )).client;
    } catch (_) {
      cloud = null;
    }
  }
  final auth = AuthProvider(cloud: cloud);
  await Future.wait([
    auth.checkSession(),
    HelpyThemeController.instance.load(),
  ]);

  runApp(HelpyApp(authProvider: auth));
}

class HelpyApp extends StatelessWidget {
  final AuthProvider authProvider;
  const HelpyApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProxyProvider<AuthProvider, AppProvider>(
          create: (_) => AppProvider(),
          update: (_, auth, app) => app!..bindUser(auth.userId),
        ),
      ],
      child: ListenableBuilder(
        listenable: HelpyThemeController.instance,
        builder: (context, _) => MaterialApp(
          title: 'Helpy',
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: HelpyThemeController.instance.mode,
          home: const AppEntry(),
        ),
      ),
    );
  }
}

/// Root router: Welcome → Onboarding → Main, driven purely by state.
class AppEntry extends StatelessWidget {
  const AppEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final loggedIn = context.select<AuthProvider, bool>((a) => a.isLoggedIn);
    // select() => only rebuilds when these flags change, not on every data update.
    final (ready, onboarded, failed) = context
        .select<AppProvider, (bool, bool, bool)>(
          (a) => (a.ready, a.hasOnboarded, a.loadFailed),
        );

    final Widget page;
    if (!loggedIn) {
      page = const WelcomeScreen();
    } else if (failed) {
      page = Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No se pudo abrir tu diario.'),
                TextButton(
                  onPressed: context.read<AppProvider>().retryLoad,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (!ready) {
      page = Scaffold(
        backgroundColor: c.canvas,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LogoMark(size: 72),
              const SizedBox(height: 16),
              Text(
                'Helpy',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: c.accent,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (!onboarded) {
      page = const OnboardingScreen();
    } else {
      page = const MainShell();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
    );
  }
}
