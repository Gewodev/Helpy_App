import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'habits_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'search_screen.dart';
import 'training_screen.dart';
import 'food_editor.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _visited = {0};
  final _habitsSection = ValueNotifier<int>(0);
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
    _habitsSection.dispose();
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

  void _openTab(int tab, {int? habitsSection}) {
    if (habitsSection != null) {
      _habitsSection.value = habitsSection;
    }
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
      builder: (sheet) => SafeArea(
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
                        const Text(
                          'Registrar comida',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSameDay(day, now) ? 'Hoy · $date' : date,
                          style: const TextStyle(color: inkSoft, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(sheet),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SheetActionTile(
                icon: Icons.photo_camera_outlined,
                title: 'Tomar foto',
                subtitle: 'Captura directa o estimación visual editable',
                highlighted: true,
                onTap: () => Navigator.pop(sheet, _AddOption.camera),
              ),
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.search_rounded,
                title: 'Buscar alimento',
                subtitle: 'Catálogo offline, recientes y código de barras',
                onTap: () => Navigator.pop(sheet, _AddOption.search),
              ),
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.qr_code_scanner_rounded,
                title: 'Escanear código',
                subtitle: 'Lector de código de barras o etiqueta',
                onTap: () => Navigator.pop(sheet, _AddOption.barcode),
              ),
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.photo_library_outlined,
                title: 'Elegir de la galería',
                subtitle: 'Importa una foto ya tomada',
                onTap: () => Navigator.pop(sheet, _AddOption.gallery),
              ),
              const SizedBox(height: 8),
              _SheetActionTile(
                icon: Icons.edit_outlined,
                title: 'Crear alimento',
                subtitle: 'Ingresa nombre, calorías y macros a mano',
                onTap: () => Navigator.pop(sheet, _AddOption.manual),
              ),
            ],
          ),
        ),
      ),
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
    final now = DateTime.now();
    final day = _selectedDay ?? now;
    final tabs = [
      HomeScreen(
        day: day,
        today: now,
        onDateChanged: _selectDay,
        onOpenHabits: () => _openTab(1, habitsSection: 0),
        onOpenFocus: () => _openTab(1, habitsSection: 1),
      ),
      HabitsScreen(sectionNotifier: _habitsSection),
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
  Widget build(BuildContext context) => AppCard(
    color: highlighted ? fill : surface,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    onTap: onTap,
    child: Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: highlighted ? lime : fill,
            borderRadius: BorderRadius.circular(12),
            border: highlighted ? Border.all(color: limeBorder) : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, size: 22, color: accent),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12.5, color: inkSoft),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: inkSoft),
      ],
    ),
  );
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
              decoration: const BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: line)),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomPad),
                child: Row(
                  children: [
                    _NavSlot(
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                      label: 'Inicio',
                      selected: selectedIndex == 0,
                      onTap: () => onTabSelected(0),
                    ),
                    _NavSlot(
                      icon: Icons.check_circle_outline_rounded,
                      selectedIcon: Icons.check_circle_rounded,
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
                  child: Material(
                    color: lime,
                    shape: const CircleBorder(
                      side: BorderSide(color: limeBorder, width: 1.5),
                    ),
                    elevation: 2,
                    shadowColor: accent.withValues(alpha: 0.18),
                    child: InkWell(
                      onTap: onCenterPressed,
                      customBorder: const CircleBorder(),
                      child: const SizedBox.square(
                        dimension: 54,
                        child: Icon(Icons.add_rounded, size: 28, color: accent),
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
  Widget build(BuildContext context) => Expanded(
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
              Icon(
                selected ? selectedIcon : icon,
                size: 22,
                color: selected ? accent : inkFaint,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? accent : inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
