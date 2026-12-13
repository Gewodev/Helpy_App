import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _onNavigateSearch() {
    setState(() => _selectedIndex = 1);
  }

  void _onNavigateProfile() {
    setState(() => _selectedIndex = 3);
  }

  void _onNavigateScan() {
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeScreen(
        onNavigateSearch: _onNavigateSearch,
        onNavigateProfile: _onNavigateProfile,
      ),
      SearchScreen(onNavigateScan: _onNavigateScan),
      const ProgressScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: pureBlack.withValues(alpha: 0.08),
              width: 0.5,
            ),
          ),
        ),
        child: CupertinoTabBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          activeColor: iosBlue,
          inactiveColor: mediumGray,
          backgroundColor: iosCardLight.withValues(alpha: 0.94),
          iconSize: 24,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.house),
              activeIcon: Icon(CupertinoIcons.house_fill),
              label: 'Inicio',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.search),
              activeIcon: Icon(CupertinoIcons.search, color: iosBlue),
              label: 'Buscar',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.chart_bar),
              activeIcon: Icon(CupertinoIcons.chart_bar_fill),
              label: 'Progreso',
            ),
            BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.person),
              activeIcon: Icon(CupertinoIcons.person_fill),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
