import 'package:flutter/material.dart';

import '../../ai_advisor/presentation/advisor_card.dart';
import '../../notifications/notifications_screen.dart';
import '../../search/presentation/search_screen.dart';
import 'widgets/active_discussions.dart';
import 'widgets/profile_menu.dart';
import 'widgets/upcoming_events.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textSecondary = isDark ? const Color(0xFFB0BEC5) : Colors.grey;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: 0.95),
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: const ProfileMenu(),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _open(context, const NotificationsScreen()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 80), // Space for bottom nav
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Material(
                color: isDark ? const Color(0xFF232F48) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  leading: Icon(Icons.search, color: textSecondary),
                  title: Text(
                    'Search people, channels, events',
                    style: TextStyle(color: textSecondary, fontSize: 14),
                  ),
                  onTap: () => _open(context, const SearchScreen()),
                ),
              ),
            ),
            const AdvisorCard(),
            const ActiveDiscussions(),
            const UpcomingEvents(),
          ],
        ),
      ),
    );
  }
}
