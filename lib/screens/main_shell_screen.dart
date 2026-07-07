import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'activity_history_screen.dart';
import 'dashboard_screen.dart';
import 'new_activity_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  Key _dashboardKey = UniqueKey();

  Future<void> _openNewActivity() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NewActivityScreen()),
    );
    if (!mounted) return;
    // Force Dashboard to rebuild from scratch so its stats reflect the
    // activity that was just recorded.
    setState(() => _dashboardKey = UniqueKey());
  }

  @override
  Widget build(BuildContext context) {
    final page = _selectedIndex == 0
        ? DashboardScreen(key: _dashboardKey)
        : const ActivityHistoryScreen();

    return Scaffold(
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: AppColors.background,
        onDestinationSelected: (index) {
          if (index == 1) {
            _openNewActivity();
            return;
          }
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.add_circle,
              color: AppColors.systemGreen,
              size: 32,
            ),
            label: 'Start',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
