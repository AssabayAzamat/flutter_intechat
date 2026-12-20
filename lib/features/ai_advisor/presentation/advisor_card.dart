import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../conference/presentation/conference_list_screen.dart';
import '../data/ai_service.dart';
import '../data/recommendation.dart';
import 'ai_chat_screen.dart';

/// Learning-path suggestion built from the events the user marked.
class AdvisorCard extends StatefulWidget {
  const AdvisorCard({super.key});

  @override
  State<AdvisorCard> createState() => _AdvisorCardState();
}

class _AdvisorCardState extends State<AdvisorCard> {
  final _marked = FirebaseFirestore.instance
      .collection('community_conferences')
      .where(
        'interestedUserIds',
        arrayContains: FirebaseAuth.instance.currentUser!.uid,
      )
      .snapshots();
  final _aiConfigured = AiService.isConfigured();

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _marked,
      builder: (context, snapshot) {
        final suggestion = recommend([
          for (final doc in snapshot.data?.docs ?? const [])
            doc.data()['category'] as String? ?? '',
        ]);
        final buttonStyle = FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1976D2),
        );
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SKILL ADVISOR',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                suggestion.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                suggestion.description,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    style: buttonStyle,
                    onPressed: () => _open(
                      ConferenceListScreen(
                        initialCategory: suggestion.category,
                      ),
                    ),
                    child: const Text('View events'),
                  ),
                  FutureBuilder(
                    future: _aiConfigured,
                    builder: (context, configured) => configured.data == true
                        ? FilledButton(
                            style: buttonStyle,
                            onPressed: () => _open(const AiChatScreen()),
                            child: const Text('Ask AI'),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
