import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/app_links.dart';
import '../widgets/common_widgets.dart';
import 'habits_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'training_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.now = DateTime.now});

  final DateTime Function() now;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const List<HelpyTab> _tabs = [
    (
      icon: CupertinoIcons.book,
      selectedIcon: CupertinoIcons.book_fill,
      label: 'Diario',
    ),
    (
      icon: CupertinoIcons.checkmark_circle,
      selectedIcon: CupertinoIcons.checkmark_circle_fill,
      label: 'Hábitos',
    ),
    (
      icon: Icons.fitness_center_rounded,
      selectedIcon: Icons.fitness_center_rounded,
      label: 'Entreno',
    ),
    (
      icon: CupertinoIcons.person,
      selectedIcon: CupertinoIcons.person_fill,
      label: 'Perfil',
    ),
  ];

  int _tab = 0;
  final _visited = {0};
  DateTime? _selectedDay;
  int _dateRequest = 0;
  late int _lastTodayKey;
  Timer? _midnightTimer;
  Timer? _healthSyncTimer;
  int? _lastUserId;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final now = widget.now();
    _lastTodayKey = AppProvider.dayKey(now);
    _scheduleMidnight(now);
    _startHealthSyncTimer();
    _saveBackupIfDue();
    helpyTabRequest.addListener(_onTabRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTabRequest());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _startHealthSyncTimer();
        _updateCalendarDay();
        unawaited(context.read<AuthProvider>().refreshCloudSilently());
        _saveBackupIfDue();
      },
      onPause: () => _healthSyncTimer?.cancel(),
      onInactive: () => _healthSyncTimer?.cancel(),
    );
  }

  /// Un aviso o un widget pide abrir una pestaña.
  void _onTabRequest() {
    final tab = helpyTabRequest.value;
    if (!mounted || tab == null) return;
    helpyTabRequest.value = null;
    _openTab(tab);
  }

  void _saveBackupIfDue() {
    final backup = context.read<AuthProvider>().backup;
    // Sin conexión o sin sesión se reintenta la próxima vez que se abra.
    unawaited(backup?.saveIfDue().catchError((Object _) {}));
  }

  void _startHealthSyncTimer() {
    _healthSyncTimer?.cancel();
    _healthSyncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      unawaited(context.read<AppProvider>().syncStepsIfStale());
    });
  }

  void _scheduleMidnight(DateTime now) {
    _midnightTimer?.cancel();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      midnight.difference(now) + const Duration(milliseconds: 5),
      _updateCalendarDay,
    );
  }

  void _updateCalendarDay() {
    if (!mounted) return;
    final now = widget.now();
    _scheduleMidnight(now);
    final todayKey = AppProvider.dayKey(now);
    final app = context.read<AppProvider>();
    if (todayKey == _lastTodayKey) {
      app.syncSteps();
      return;
    }
    setState(() {
      _lastTodayKey = todayKey;
      if (_selectedDay case final selected?
          when AppProvider.dayKey(selected) >= todayKey) {
        _selectedDay = null;
      }
    });
    unawaited(
      app.refreshAll(day: _selectedDay ?? now).catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _healthSyncTimer?.cancel();
    _lifecycle.dispose();
    helpyTabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  Future<void> _selectDay(DateTime day) async {
    final request = ++_dateRequest;
    try {
      final loaded = await context.read<AppProvider>().loadDay(day);
      if (!mounted || request != _dateRequest) return;
      if (!loaded) {
        showToast(context, 'No se pudo cargar este día.', error: true);
        return;
      }
      setState(() => _selectedDay = isSameDay(day, widget.now()) ? null : day);
    } catch (_) {
      if (mounted && request == _dateRequest) {
        showToast(context, 'No se pudo cargar este día.', error: true);
      }
    }
  }

  void _openTab(int tab) {
    setState(() {
      _tab = tab;
      _visited.add(tab);
    });
    if (tab == 0) {
      unawaited(context.read<AppProvider>().syncSteps());
    }
  }

  Future<void> _openAddSheet() async {
    final now = widget.now();
    final day = _selectedDay ?? now;
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => SearchScreen(day: day)));
    if (mounted && saved == true) showToast(context, 'Alimento registrado');
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthProvider, int?>((auth) => auth.userId);
    if (_lastUserId != userId) {
      _lastUserId = userId;
    }
    final now = widget.now();
    final day = _selectedDay ?? now;
    final tabs = [
      HomeScreen(day: day, today: now, onDateChanged: _selectDay),
      const HabitsScreen(),
      const TrainingScreen(),
      const ProfileScreen(),
    ];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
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
        // El contenido pasa por debajo de la barra flotante. Cada pestaña deja
        // libre MediaQuery.paddingOf(context).bottom al final de su lista.
        extendBody: true,
        bottomNavigationBar: HelpyTabBar(
          tabs: _tabs,
          index: _tab,
          onSelected: _openTab,
          onAdd: _openAddSheet,
          addTooltip: 'Añadir registro',
        ),
      ),
    );
  }
}
