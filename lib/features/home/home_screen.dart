import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../dashboard/presentation/dashboard_screen.dart';
import '../home/chat_list_screen.dart';
import '../conference/presentation/conference_list_screen.dart';
import '../settings/presentation/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const ChatListScreen(),
    const ConferenceListScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      // Background handled by individual screens to allow specific designs
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade200,
              width: 1,
            ),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: isDark
                ? const Color(0xFF0A1929)
                : Colors.white.withOpacity(0.9),
            indicatorColor: Colors.transparent, // No pill indicator
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const TextStyle(
                  color: Color(0xFF2196F3), // IT Hub Primary Blue
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                );
              }
              return TextStyle(
                color: const Color(0xFF6B7A90),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: Color(0xFF2196F3), size: 24);
              }
              return const IconThemeData(color: Color(0xFF6B7A90), size: 24);
            }),
            height: 70,
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() => _currentIndex = index);
            },
            destinations: const [
              NavigationDestination(icon: Icon(Icons.grid_view), label: 'Home'),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: 'Messages',
              ),
              NavigationDestination(
                icon: Icon(Icons.event_outlined),
                selectedIcon: Icon(Icons.event),
                label: 'Events',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ).animate().slideY(begin: 1, end: 0, duration: 300.ms),
    );
  }
}
