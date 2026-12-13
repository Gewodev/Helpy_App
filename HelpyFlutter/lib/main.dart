import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'providers/auth_provider.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  ));
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  try {
    await dotenv.load(fileName: 'assets/.env');
  } catch (e) {
    debugPrint('No assets/.env found: APIs with keys disabled ($e)');
  }

  final auth = AuthProvider();
  await auth.checkSession();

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
      child: MaterialApp(
        title: 'Helpy',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        // Clamp system font scaling so large accessibility fonts don't break layouts.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.3),
            ),
            child: child!,
          );
        },
        home: const AppEntry(),
      ),
    );
  }
}

/// Root router: Welcome → Onboarding → Main, driven purely by state.
class AppEntry extends StatelessWidget {
  const AppEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AuthProvider, bool>((a) => a.isLoggedIn);
    // select() => only rebuilds when these flags change, not on every data update.
    final (ready, onboarded) =
        context.select<AppProvider, (bool, bool)>((a) => (a.ready, a.hasOnboarded));

    final Widget page;
    if (!loggedIn) {
      page = const WelcomeScreen();
    } else if (!ready) {
      page = const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2, color: ink)),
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
