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
import 'scan_screen.dart';
import 'search_screen.dart';
import 'training_screen.dart';
import 'workout_screen.dart';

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
  int? _lastUserId;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final now = widget.now();
    _lastTodayKey = AppProvider.dayKey(now);
    _scheduleMidnight(now);
    _lifecycle = AppLifecycleListener(onResume: _updateCalendarDay);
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
  }

  Future<void> _openAddSheet() async {
    final now = widget.now();
    final day = _selectedDay ?? now;
    final date = '${day.day} de ${kSpanishMonths[day.month - 1]}';
    final choice = await showGeneralDialog<_AddOption>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar acciones de comida',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .025),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      pageBuilder: (dialog, _, _) {
        final c = HelpyTokens.of(dialog);
        return SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 76),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Material(
                  color: c.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: c.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Registrar comida',
                          style: Theme.of(dialog).textTheme.titleMedium,
                        ),
                        Text(
                          isSameDay(day, now) ? 'Hoy' : date,
                          style: Theme.of(dialog).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _FoodQuickAction(
                                icon: Icons.search_rounded,
                                title: 'Buscar comida',
                                onTap: () =>
                                    Navigator.pop(dialog, _AddOption.search),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FoodQuickAction(
                                icon: Icons.camera_alt_outlined,
                                title: 'Tomar foto',
                                onTap: () =>
                                    Navigator.pop(dialog, _AddOption.camera),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => choice == _AddOption.search
            ? SearchScreen(day: day)
            : ScanScreen(day: day, initialAction: ScanEntryAction.capture),
      ),
    );
    if (mounted && saved == true) showToast(context, 'Alimento registrado');
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthProvider, int?>((auth) => auth.userId);
    if (_lastUserId != userId) {
      _lastUserId = userId;
      if (activeGuidedWorkoutNotifier.value != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          activeGuidedWorkoutNotifier.value = null;
        });
      }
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
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    TickerMode(
                      enabled: _tab == i,
                      child: _visited.contains(i)
                          ? tabs[i]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
            ValueListenableBuilder<MinimizedGuidedWorkout?>(
              valueListenable: activeGuidedWorkoutNotifier,
              builder: (context, workout, _) {
                if (workout == null) return const SizedBox.shrink();
                return _MinimizedWorkoutBar(
                  workout: workout,
                  onResume: () {
                    activeGuidedWorkoutNotifier.value = null;
                    Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => GuidedWorkoutScreen(
                          routineName: workout.routineName,
                          exercises: workout.exercises,
                          warmupExercises: workout.warmupExercises,
                          cooldownExercises: workout.cooldownExercises,
                          exerciseSpecs: workout.exerciseSpecs,
                          targetSets: workout.targetSets,
                          targetReps: workout.targetReps,
                          defaultLoadKg: workout.defaultLoadKg,
                          restSeconds: workout.restSeconds,
                          showCountdown: false,
                          resumeSnapshot: workout,
                        ),
                      ),
                    );
                  },
                  onDismiss: () => activeGuidedWorkoutNotifier.value = null,
                );
              },
            ),
          ],
        ),
        bottomNavigationBar: _HelpyBottomBar(
          selectedIndex: _tab,
          onTabSelected: _openTab,
          onCenterPressed: () async {
            final saved = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) =>
                    SearchScreen(day: _selectedDay ?? widget.now()),
              ),
            );
            if (mounted && saved == true) {
              showToast(context, 'Alimento registrado');
            }
          },
        ),
      ),
    );
  }
}

enum _AddOption { search, camera }

class _FoodQuickAction extends StatelessWidget {
  const _FoodQuickAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Ink(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: c.accent, size: 24),
                const SizedBox(height: 4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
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
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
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
                    color: selected ? activeColor : c.inkFaint,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? activeColor : c.inkFaint,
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

class _MinimizedWorkoutBar extends StatelessWidget {
  const _MinimizedWorkoutBar({
    required this.workout,
    required this.onResume,
    required this.onDismiss,
  });

  final MinimizedGuidedWorkout workout;
  final VoidCallback onResume;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: c.surface,
        borderColor: c.accent.withValues(alpha: 0.35),
        onTap: onResume,
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: c.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workout.routineName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    '${workout.currentExerciseName} · Serie ${workout.setIndex}/${workout.currentTargetSets}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: c.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onResume,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Reanudar'),
            ),
            IconButton(
              tooltip: 'Cancelar rutina en curso',
              onPressed: onDismiss,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.close_rounded, size: 18, color: c.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}
