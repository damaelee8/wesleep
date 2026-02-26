import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:Testapp/providers/sleep_provider.dart';
import 'package:Testapp/screens/dashboard_screen.dart';
import 'package:Testapp/screens/tracker_screen.dart';
import 'package:Testapp/screens/history_screen.dart';
import 'package:Testapp/screens/settings_screen.dart';
import 'package:Testapp/utils/theme.dart';

void main() {
  runApp(const SleepMonitorApp());
}

class SleepMonitorApp extends StatelessWidget {
  const SleepMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SleepProvider(),
      child: MaterialApp(
        title: 'Sleep Monitor',
        theme: AppTheme.lightTheme(),
        darkTheme: AppTheme.darkTheme(),
        themeMode: ThemeMode.system,
        debugShowCheckedModeBanner: false,
        home: const MainNavigationScreen(),
        routes: {
          '/dashboard': (context) => const DashboardScreen(),
          '/tracker': (context) => const TrackerScreen(),
          '/history': (context) => const HistoryScreen(),
          '/settings': (context) => const SettingsScreen(),
        },
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  static final List<Widget> _screens = [
    const DashboardScreen(),
    const TrackerScreen(),
    const HistoryScreen(),
    const SettingsScreen(),
  ];

  static final List<String> _screenTitles = [
    'Dashboard',
    'Tracker',
    'History',
    'Settings',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.timer),
            label: 'Tracker',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).bottomNavigationBarTheme.backgroundColor,
        elevation: 8,
        onTap: _onItemTapped,
      ),
      appBar: AppBar(
        title: Text(_screenTitles[_selectedIndex]),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).colorScheme.onBackground,
        actions: _selectedIndex == 0
            ? [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    // Refresh data
                    final provider = Provider.of<SleepProvider>(context, listen: false);
                    provider.refreshData();
                  },
                ),
              ]
            : null,
      ),
    );
  }
}
