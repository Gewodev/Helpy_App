import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'home_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'search_screen.dart';
import 'training_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _visited = {0};
  DateTime? _selectedDay;
  int _dateRequest = 0;
  int _lastTodayKey = AppProvider.dayKey(DateTime.now());
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        final now = DateTime.now();
        final todayKey = AppProvider.dayKey(now);
        final app = context.read<AppProvider>();
        if (todayKey != _lastTodayKey) {
          _lastTodayKey = todayKey;
          if (_selectedDay != null && isSameDay(_selectedDay!, now)) {
            _selectedDay = null;
          }
          setState(() {});
          unawaited(
            app.refreshAll(day: _selectedDay).catchError((Object _) {}),
          );
        } else {
          setState(() {});
          app.syncSteps();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _selectDay(DateTime day) async {
    final request = ++_dateRequest;
    try {
      await context.read<AppProvider>().loadDay(day);
      if (!mounted || request != _dateRequest) return;
      setState(
        () => _selectedDay = isSameDay(day, DateTime.now()) ? null : day,
      );
    } catch (_) {
      if (mounted && request == _dateRequest) {
        showToast(context, 'No se pudo cargar este día.', error: true);
      }
    }
  }

  Future<void> _addFood({bool capture = false}) async {
    final day = _selectedDay ?? DateTime.now();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => capture ? ScanScreen(day: day) : SearchScreen(day: day),
      ),
    );
    if (mounted && saved == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Alimento registrado')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final day = _selectedDay ?? now;
    final tabs = [
      HomeScreen(
        day: day,
        today: now,
        onDateChanged: _selectDay,
        onAdd: _addFood,
        onCapture: () => _addFood(capture: true),
      ),
      const ProgressScreen(),
      const TrainingScreen(),
      const ProfileScreen(),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            for (var i = 0; i < tabs.length; i++)
              TickerMode(
                enabled: _tab == i,
                child: _visited.contains(i) ? tabs[i] : const SizedBox.shrink(),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (tab) => setState(() {
            _tab = tab;
            _visited.add(tab);
          }),
          indicatorColor: fill,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Diario',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Progreso',
            ),
            NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined),
              selectedIcon: Icon(Icons.fitness_center_rounded),
              label: 'Entreno',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
