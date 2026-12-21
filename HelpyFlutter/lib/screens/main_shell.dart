import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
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
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _startHealthSyncTimer();
        _updateCalendarDay();
        unawaited(context.read<AuthProvider>().refreshCloudSilently());
      },
      onPause: () => _healthSyncTimer?.cancel(),
      onInactive: () => _healthSyncTimer?.cancel(),
    );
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
      HabitsScreen(active: _tab == 1),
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
        bottomNavigationBar: _HelpyBottomBar(
          selectedIndex: _tab,
          onTabSelected: _openTab,
          onCenterPressed: _openAddSheet,
        ),
      ),
    );
  }
}

class _HelpyBottomBar extends StatelessWidget {
  const _HelpyBottomBar({
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onCenterPressed,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCenterPressed;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final compactScale = MediaQuery.textScalerOf(context).scale(12) > 15;
    final barHeight = (compactScale ? 78.0 : 72.0) + bottomPad;

    return SizedBox(
      height: barHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 10,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surfaceElevated,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomPad),
                child: Row(
                  children: [
                    _NavSlot(
                      icon: Icons.auto_stories_outlined,
                      selectedIcon: Icons.auto_stories_rounded,
                      label: 'Diario',
                      selected: selectedIndex == 0,
                      onTap: () => onTabSelected(0),
                    ),
                    _NavSlot(
                      icon: Icons.task_alt_outlined,
                      selectedIcon: Icons.task_alt_rounded,
                      label: 'Hábitos',
                      selected: selectedIndex == 1,
                      onTap: () => onTabSelected(1),
                    ),
                    const SizedBox(width: 68),
                    _NavSlot(
                      icon: Icons.fitness_center_outlined,
                      selectedIcon: Icons.fitness_center_rounded,
                      label: 'Entreno',
                      selected: selectedIndex == 2,
                      onTap: () => onTabSelected(2),
                    ),
                    _NavSlot(
                      icon: Icons.person_outline_rounded,
                      selectedIcon: Icons.person_rounded,
                      label: 'Perfil',
                      selected: selectedIndex == 3,
                      onTap: () => onTabSelected(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomPad),
              child: Semantics(
                button: true,
                label: 'Añadir registro',
                child: Tooltip(
                  message: 'Añadir registro',
                  child: TactileTap(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.canvas, width: 3),
                        boxShadow: [
                          if (!isDark)
                            BoxShadow(
                              color: c.ink.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                        ],
                      ),
                      child: Material(
                        color: c.accent,
                        shape: CircleBorder(
                          side: BorderSide(color: c.border, width: 0.8),
                        ),
                        child: InkWell(
                          onTap: onCenterPressed,
                          customBorder: const CircleBorder(),
                          child: SizedBox.square(
                            dimension: 54,
                            child: Icon(
                              Icons.add_rounded,
                              size: 28,
                              color: c.onAccent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final activeColor = c.accent;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? c.tint : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(
                    selected ? selectedIcon : icon,
                    size: 21,
                    color: selected ? activeColor : c.inkSoft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? activeColor : c.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
