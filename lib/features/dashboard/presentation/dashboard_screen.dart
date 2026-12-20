import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../ai_advisor/presentation/advisor_card.dart';
import '../../auth/models/user_model.dart';
import '../../conference/categories.dart';
import '../../events/my_schedule_screen.dart';
import '../../notifications/notifications_screen.dart';
import '../../search/search_screen.dart';
import '../../settings/presentation/profile_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../channels/models/channel_model.dart';
import '../../channels/data/channel_service.dart';
import '../../channels/presentation/channel_discovery_screen.dart';
import '../../channels/presentation/channel_chat_screen.dart';
import '../../conference/data/conference_service.dart';
import '../../conference/models/conference_model.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  UserModel? _currentUser;
  StreamSubscription<Object?>? _userSubscription;
  bool _isLoading = true;
  bool _showProfileDropdown = false;
  late AnimationController _dropdownController;
  late Animation<double> _dropdownAnimation;

  final _channelReads = ChannelService().readTimes(
    FirebaseAuth.instance.currentUser!.uid,
  );

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  void initState() {
    super.initState();
    _dropdownController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _dropdownAnimation = CurvedAnimation(
      parent: _dropdownController,
      curve: Curves.easeOut,
    );
    _watchUser();
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    _dropdownController.dispose();
    super.dispose();
  }

  // A live subscription: the name and photo also follow profile edits.
  void _watchUser() {
    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .snapshots()
        .listen(
          (doc) {
            final data = doc.data();
            if (!mounted || data == null || data['name'] == null) return;
            setState(() {
              _currentUser = UserModel.fromMap(data, doc.id);
              _isLoading = false;
            });
          },
          onError: (Object e) {
            debugPrint('Error loading user data: $e');
            if (mounted) setState(() => _isLoading = false);
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // IT Hub Color Palette
    final primaryBlue = const Color(0xFF2196F3);
    final textSecondary = isDark ? const Color(0xFFB0BEC5) : Colors.grey;
    final inputColor = isDark ? const Color(0xFF232F48) : Colors.white;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor.withOpacity(0.95),
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            title: GestureDetector(
              onTap: () {
                setState(() {
                  _showProfileDropdown = !_showProfileDropdown;
                  if (_showProfileDropdown) {
                    _dropdownController.forward();
                  } else {
                    _dropdownController.reverse();
                  }
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Profile - REAL user photo or default
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: primaryBlue, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundImage: _currentUser?.photoUrl.isNotEmpty == true
                          ? NetworkImage(_currentUser!.photoUrl)
                          : const NetworkImage(
                                  'https://i.pravatar.cc/150?img=11',
                                )
                                as ImageProvider,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            _isLoading
                                ? 'Loading...'
                                : (_currentUser?.name ?? 'User'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.textTheme.titleLarge?.color,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _showProfileDropdown
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 20,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => _open(const NotificationsScreen()),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 80), // Space for bottom nav
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Material(
                    color: inputColor,
                    borderRadius: BorderRadius.circular(12),
                    child: ListTile(
                      leading: Icon(Icons.search, color: textSecondary),
                      title: Text(
                        'Search people, channels, events',
                        style: TextStyle(color: textSecondary, fontSize: 14),
                      ),
                      onTap: () => _open(const SearchScreen()),
                    ),
                  ),
                ),

                const AdvisorCard(),

                // Active Discussions
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Active Discussions',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ChannelDiscoveryScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'See All',
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Real Channel Lists
                StreamBuilder<List<Channel>>(
                  stream: ChannelService().getUserChannels(
                    FirebaseAuth.instance.currentUser?.uid ?? '',
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final channels = snapshot.data ?? [];

                    if (channels.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 32,
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 48,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No active discussions yet',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ChannelDiscoveryScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.explore),
                                label: const Text('Browse Channels'),
                                style: TextButton.styleFrom(
                                  foregroundColor: primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Show up to 2 channels
                    final userId = FirebaseAuth.instance.currentUser!.uid;
                    return StreamBuilder<Map<String, DateTime>>(
                      stream: _channelReads,
                      builder: (context, reads) => Column(
                        children: [
                          for (final channel in channels.take(2))
                            _buildChannelDiscussionItem(
                              context,
                              channel: channel,
                              unread:
                                  reads.hasData &&
                                  channel.hasUnread(
                                    userId,
                                    reads.data![channel.id],
                                  ),
                            ),
                        ],
                      ),
                    );
                  },
                ),

                // Upcoming Events
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Upcoming Events',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _open(const MyScheduleScreen()),
                        child: Text(
                          'Calendar',
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Event Cards - Real Data
                StreamBuilder<List<CommunityConference>>(
                  stream: ConferenceService().getUserInterestedUpcomingEvents(
                    FirebaseAuth.instance.currentUser?.uid ?? '',
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1A2332)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red[300]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Error loading events',
                                  style: TextStyle(
                                    color: theme.textTheme.bodyMedium?.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final events = snapshot.data ?? [];

                    if (events.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1A2332)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.event_busy,
                                size: 48,
                                color: theme.textTheme.bodySmall?.color
                                    ?.withOpacity(0.5),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No interested events upcoming',
                                style: TextStyle(
                                  color: theme.textTheme.bodyMedium?.color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Browse Events to mark your interest',
                                style: TextStyle(
                                  color: theme.textTheme.bodySmall?.color,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Display up to 2 events
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: events
                            .map(
                              (event) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildRealEventCard(context, event),
                              ),
                            )
                            .toList(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        // Tap outside to close dropdown (MUST BE BEFORE DROPDOWN)
        if (_showProfileDropdown)
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showProfileDropdown = false;
                  _dropdownController.reverse();
                });
              },
              child: Container(color: Colors.transparent),
            ),
          ),

        // Profile Dropdown Menu Overlay (MUST BE LAST TO BE ON TOP)
        if (_showProfileDropdown)
          Positioned(
            top: kToolbarHeight + MediaQuery.of(context).padding.top,
            left: 16,
            child: GestureDetector(
              onTap: () {
                // Tap on the dropdown itself should not close it
              },
              child: ScaleTransition(
                scale: _dropdownAnimation,
                alignment: Alignment.topLeft,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 240,
                    decoration: BoxDecoration(
                      color: theme.brightness == Brightness.dark
                          ? const Color(0xFF1A2332)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildDropdownItem(
                          context,
                          icon: Icons.edit_outlined,
                          text: 'Edit Profile',
                          onTap: () async {
                            setState(() {
                              _showProfileDropdown = false;
                              _dropdownController.reverse();
                            });

                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EditProfileScreen(),
                              ),
                            );
                          },
                        ),
                        Divider(height: 1, color: Colors.grey.withOpacity(0.3)),
                        _buildDropdownItem(
                          context,
                          icon: Icons.settings_outlined,
                          text: 'Settings',
                          onTap: () {
                            setState(() {
                              _showProfileDropdown = false;
                              _dropdownController.reverse();
                            });
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                        Divider(height: 1, color: Colors.grey.withOpacity(0.3)),
                        _buildDropdownItem(
                          context,
                          icon: Icons.logout,
                          text: 'Log Out',
                          isDestructive: true,
                          onTap: () async {
                            setState(() {
                              _showProfileDropdown = false;
                              _dropdownController.reverse();
                            });

                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Log Out'),
                                content: const Text(
                                  'Are you sure you want to log out?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.red,
                                    ),
                                    child: const Text('Log Out'),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true && mounted) {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                              await FirebaseAuth.instance.signOut();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Build event card from real CommunityConference data
  Widget _buildRealEventCard(BuildContext context, CommunityConference event) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2333) : Colors.white;
    final textSecondary = isDark ? const Color(0xFF92A4C9) : Colors.grey;
    final borderColor = isDark
        ? Colors.white.withOpacity(0.05)
        : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: categoryColor(
                              event.category,
                            ).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            event.category.toUpperCase(),
                            style: TextStyle(
                              color: categoryColor(event.category),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          event.platform,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      event.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.textTheme.titleMedium?.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatEventDate(event.startTime),
                    style: TextStyle(
                      color: theme.textTheme.titleMedium?.color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    _formatEventTime(event.startTime),
                    style: TextStyle(color: textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 28,
                    child: ElevatedButton(
                      onPressed: () async {
                        final link = event.meetingLink;
                        if (link.isNotEmpty) {
                          final uri = Uri.parse(link);
                          try {
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } else {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not open meeting link',
                                    ),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No meeting link available'),
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: const Text(
                        'Join',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Show remote indicator or attendee count
              if (event.platform.toLowerCase() == 'zoom' ||
                  event.platform.toLowerCase() == 'meet' ||
                  event.platform.toLowerCase() == 'teams') ...[
                Icon(Icons.videocam, size: 16, color: textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Remote Only',
                  style: TextStyle(color: textSecondary, fontSize: 12),
                ),
              ] else ...[
                Row(
                  children: [
                    Icon(Icons.people, size: 16, color: textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${event.interestedUserIds.length}',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatEventDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  String _formatEventTime(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final ampm = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  // Helper method to build dropdown menu items
  Widget _buildDropdownItem(
    BuildContext context, {
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDestructive
                  ? Colors.red
                  : (isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(width: 12),
            Text(
              text,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: isDestructive
                    ? Colors.red
                    : (isDark ? Colors.white : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChannelDiscussionItem(
    BuildContext context, {
    required Channel channel,
    required bool unread,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textSecondary = isDark ? const Color(0xFF92A4C9) : Colors.grey;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChannelChatScreen(channel: channel),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Channel Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: channel.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  channel.iconEmoji,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.displayName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  Text(
                    channel.lastMessageText ?? 'No messages yet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textSecondary, fontSize: 14),
                  ),
                  Text(
                    '${channel.memberIds.length} members',
                    style: TextStyle(color: textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (channel.lastMessageTime != null)
                  Text(
                    _formatTime(channel.lastMessageTime!),
                    style: TextStyle(color: textSecondary, fontSize: 12),
                  ),
                if (unread)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      size: 12,
                      color: Color(0xFF2196F3),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${time.month}/${time.day}';
  }
}
