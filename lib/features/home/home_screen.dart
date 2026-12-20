import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../dashboard/presentation/dashboard_screen.dart';
import '../home/chat_list_screen.dart';
import '../chat/data/message_service.dart';
import '../presence/presence.dart';
import '../conference/presentation/conference_list_screen.dart';
import '../settings/presentation/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  late final Stream<int> _unread = MessageService().getUserChatsStream().map(
    (chats) => chats
        .where((chat) => !chat.isMuted)
        .fold(0, (total, chat) => total + chat.unreadCount),
  );

  final List<Widget> _screens = const [
    DashboardScreen(),
    ChatListScreen(),
    ConferenceListScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PresenceTracker(child: _shell(theme, isDark));
  }

  Widget _shell(ThemeData theme, bool isDark) {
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
          child: StreamBuilder<int>(
            stream: _unread,
            builder: (context, snapshot) => _bar(snapshot.data ?? 0),
          ),
        ),
      ).animate().slideY(begin: 1, end: 0, duration: 300.ms),
    );
  }

  Widget _badge(IconData icon, int count) =>
      Badge.count(count: count, isLabelVisible: count > 0, child: Icon(icon));

  Widget _bar(int unread) {
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) {
        setState(() => _currentIndex = index);
      },
      destinations: [
        const NavigationDestination(icon: Icon(Icons.grid_view), label: 'Home'),
        NavigationDestination(
          icon: _badge(Icons.chat_bubble_outline, unread),
          selectedIcon: _badge(Icons.chat_bubble, unread),
          label: 'Messages',
        ),
        const NavigationDestination(
          icon: Icon(Icons.event_outlined),
          selectedIcon: Icon(Icons.event),
          label: 'Events',
        ),
        const NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Settings',
        ),
      ],
    );
  }
}
