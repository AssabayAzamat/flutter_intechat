import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../data/conference_service.dart';
import '../models/conference_model.dart';
import 'widgets/conference_card.dart';
import 'create_conference_screen.dart';
import 'delete_ai_conferences_screen.dart';
import '../../../core/widgets/shimmer_loading.dart';

class ConferenceListScreen extends StatefulWidget {
  const ConferenceListScreen({super.key});

  @override
  State<ConferenceListScreen> createState() => _ConferenceListScreenState();
}

class _ConferenceListScreenState extends State<ConferenceListScreen> {
  final ConferenceService _conferenceService = ConferenceService();
  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Mobile',
    'AI',
    'Web',
    'Cloud',
    'DevOps',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Background handled by Home
      appBar: AppBar(
        title: const Text(
          'Upcoming Conferences',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.cleaning_services, color: Colors.orange),
            tooltip: 'Clean Up AI Conferences',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DeleteAIConferencesScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Create Conference',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateConferenceScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    selectedColor: const Color(0xFF2196F3),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade400,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    checkmarkColor: Colors.white,
                    backgroundColor: const Color(0xFF1E293B),
                    side: BorderSide(
                      color: isSelected
                          ? const Color(0xFF2196F3)
                          : Colors.grey.shade800,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: StreamBuilder<List<CommunityConference>>(
              stream: _conferenceService.getConferences(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    itemCount: 3,
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (context, index) =>
                        const ConferenceCardShimmer(),
                  );
                }

                final conferences = snapshot.data ?? [];

                final filteredConferences = _selectedCategory == 'All'
                    ? conferences
                    : conferences
                          .where((c) => c.category == _selectedCategory)
                          .toList();

                // Smart sorting: LIVE first, then upcoming by start time
                filteredConferences.sort((a, b) {
                  // LIVE events always first
                  if (a.isLive && !b.isLive) return -1;
                  if (!a.isLive && b.isLive) return 1;
                  // If both LIVE or both not, sort by start time (nearest first)
                  return a.startTime.compareTo(b.startTime);
                });

                if (filteredConferences.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy,
                          size: 64,
                          color: Colors.grey[700],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No conferences found',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredConferences.length,
                  itemBuilder: (context, index) {
                    final conference = filteredConferences[index];
                    return ConferenceCard(conference: conference)
                        .animate()
                        .fadeIn(duration: 400.ms, delay: (index * 100).ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
