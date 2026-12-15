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
import 'food_editor.dart';
import 'workout_screen.dart';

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
  int? _lastUserId;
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
      final loaded = await context.read<AppProvider>().loadDay(day);
      if (!mounted || request != _dateRequest) return;
      if (!loaded) {
        showToast(context, 'No se pudo cargar este día.', error: true);
        return;
      }
      setState(
        () => _selectedDay = isSameDay(day, DateTime.now()) ? null : day,
      );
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
    final now = DateTime.now();
    final day = _selectedDay ?? now;
    final date = '${day.day} de ${kSpanishMonths[day.month - 1]}';
    final choice = await showModalBottomSheet<_AddOption>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Añadir alimento',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSameDay(day, now) ? 'Hoy · $date' : date,
                            style: TextStyle(color: c.inkSoft, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.tint,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.border),
                      ),
                      child: IconButton(
                        tooltip: 'Cerrar',
                        onPressed: () => Navigator.pop(sheet),
                        icon: Icon(Icons.close_rounded, color: c.ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SheetActionTile(
                  icon: Icons.photo_camera_outlined,
                  title: 'Tomar foto',
                  subtitle: 'Captura tu comida',
                  highlighted: true,
                  onTap: () => Navigator.pop(sheet, _AddOption.camera),
                ),
                const SizedBox(height: 12),
                GroupedSurface(
                  children: [
                    _SheetActionTile(
                      icon: Icons.search_rounded,
                      title: 'Buscar alimento',
                      subtitle: 'Alimento, marca o código',
                      onTap: () => Navigator.pop(sheet, _AddOption.search),
                    ),
                    _SheetActionTile(
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'Escanear código',
                      subtitle: 'Código de barras del producto',
                      onTap: () => Navigator.pop(sheet, _AddOption.barcode),
                    ),
                    _SheetActionTile(
                      icon: Icons.photo_library_outlined,
                      title: 'Elegir de la galería',
                      subtitle: 'Usa una foto que ya tienes',
                      onTap: () => Navigator.pop(sheet, _AddOption.gallery),
                    ),
                    _SheetActionTile(
                      icon: Icons.edit_outlined,
                      title: 'Crear alimento',
                      subtitle: 'Completa sus valores nutricionales',
                      onTap: () => Navigator.pop(sheet, _AddOption.manual),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;

    final messenger = ScaffoldMessenger.of(context);
    bool saved = false;
    switch (choice) {
      case _AddOption.camera:
        saved =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) =>
                    ScanScreen(day: day, initialAction: ScanEntryAction.camera),
              ),
            ) ??
            false;
      case _AddOption.search:
        saved =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => SearchScreen(day: day)),
            ) ??
            false;
      case _AddOption.barcode:
        saved =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ScanScreen(
                  day: day,
                  initialAction: ScanEntryAction.barcode,
                ),
              ),
            ) ??
            false;
      case _AddOption.gallery:
        saved =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ScanScreen(
                  day: day,
                  initialAction: ScanEntryAction.gallery,
                ),
              ),
            ) ??
            false;
      case _AddOption.manual:
        saved = await openFoodEditor(context, day);
    }
    if (mounted && saved) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Alimento registrado')),
      );
    }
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
    final now = DateTime.now();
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
          onCenterPressed: _openAddSheet,
        ),
      ),
    );
  }
}

enum _AddOption { camera, search, barcode, gallery, manual }

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final fg = highlighted ? c.onAccent : c.ink;
    final sub = highlighted ? c.onAccent.withValues(alpha: 0.74) : c.inkSoft;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 22, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                Text(subtitle, style: TextStyle(fontSize: 12.5, color: sub)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: sub),
        ],
      ),
    );
    if (!highlighted) return InkWell(onTap: onTap, child: row);
    return AppCard(
      color: c.accent,
      borderColor: c.accent,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: row,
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
                label: 'Añadir alimento',
                child: Tooltip(
                  message: 'Añadir alimento',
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
