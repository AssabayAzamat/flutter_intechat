import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// AI Skill Advisor Banner - Suggests learning paths based on user's conference interests
class AISkillAdvisorBanner extends StatelessWidget {
  const AISkillAdvisorBanner({super.key});

  Future<Map<String, dynamic>?> _getUserLearningPath() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return null;

    // Fetch conferences user is interested in
    final conferencesSnapshot = await FirebaseFirestore.instance
        .collection('community_conferences')
        .where('interestedUserIds', arrayContains: userId)
        .get();

    if (conferencesSnapshot.docs.length < 3) return null;

    // Count categories
    final categoryCount = <String, int>{};
    for (final doc in conferencesSnapshot.docs) {
      final category = doc.data()['category'] as String?;
      if (category != null) {
        categoryCount[category] = (categoryCount[category] ?? 0) + 1;
      }
    }

    // Find dominant category (3+ interests)
    final dominantCategory =
        categoryCount.entries.where((e) => e.value >= 3).toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    if (dominantCategory.isEmpty) return null;

    final category = dominantCategory.first.key;
    final count = dominantCategory.first.value;

    // Map categories to learning paths
    final pathMap = {
      'AI & Machine Learning': 'AI Engineering Mastery',
      'Web Development': 'Full-Stack Web Development',
      'Mobile Development': 'Cross-Platform Mobile Expert',
      'DevOps': 'Cloud Infrastructure Architect',
      'Cybersecurity': 'Security Engineering Path',
      'Data Science': 'Data Science \u0026 Analytics',
      'Blockchain': 'Web3 Developer Journey',
      'UI/UX Design': 'Product Design Excellence',
    };

    return {
      'category': category,
      'count': count,
      'path': pathMap[category] ?? '$category Expert Path',
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getUserLearningPath(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!;
        final category = data['category'] as String;
        final count = data['count'] as int;
        final path = data['path'] as String;

        return Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.lightbulb_outline,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AI Learning Advisor',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You\'re interested in $count $category conferences',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Text(
                              'Suggested Path: ',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                path,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white.withOpacity(0.7),
                    size: 16,
                  ),
                ],
              ),
            )
            .animate()
            .fadeIn(duration: 600.ms, curve: Curves.easeOut)
            .slideY(
              begin: -0.2,
              end: 0,
              duration: 600.ms,
              curve: Curves.easeOut,
            );
      },
    );
  }
}
