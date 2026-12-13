import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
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
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        setState(() {});
        context.read<AppProvider>().syncSteps();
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

  Future<void> _addFood() async {
    final day = _selectedDay ?? DateTime.now();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Registrar alimento',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.search_rounded),
                title: const Text('Buscar alimento'),
                onTap: () => Navigator.pop(sheet, 0),
              ),
              ListTile(
                leading: const Icon(Icons.qr_code_scanner_rounded),
                title: const Text('Escanear código o etiqueta'),
                onTap: () => Navigator.pop(sheet, 1),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Ingresar manualmente'),
                onTap: () => Navigator.pop(sheet, 2),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    final saved = switch (choice) {
      0 => await navigator.push<bool>(
        MaterialPageRoute(builder: (_) => SearchScreen(day: day)),
      ),
      1 => await navigator.push<bool>(
        MaterialPageRoute(builder: (_) => ScanScreen(day: day)),
      ),
      _ => await navigator.push<bool>(
        MaterialPageRoute(builder: (_) => FoodEditor(day: day)),
      ),
    };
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
      ),
      const ProgressScreen(),
      const TrainingScreen(),
      const ProfileScreen(),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarIconBrightness: _tab == 2 ? Brightness.light : Brightness.dark,
        statusBarBrightness: _tab == 2 ? Brightness.dark : Brightness.light,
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
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today_rounded),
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
