import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/conference_service.dart';

class DeleteAIConferencesScreen extends StatefulWidget {
  const DeleteAIConferencesScreen({super.key});

  @override
  State<DeleteAIConferencesScreen> createState() =>
      _DeleteAIConferencesScreenState();
}

class _DeleteAIConferencesScreenState extends State<DeleteAIConferencesScreen> {
  bool _isDeleting = false;
  String _statusMessage = '';

  Future<void> _deleteAllAIConferences() async {
    setState(() {
      _isDeleting = true;
      _statusMessage = 'Searching for AI-generated conferences...';
    });

    try {
      final service = ConferenceService();
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

      // Get all conferences
      final snapshot = await service.getAllConferences();

      int deletedCount = 0;
      for (var conference in snapshot) {
        // Delete conferences not owned by current user or with known AI hostIds
        if (conference.hostId != currentUserId ||
            conference.hostId == 'google' ||
            conference.hostId == 'antigravity') {
          await service.deleteConference(conference.id);
          deletedCount++;
          setState(() {
            _statusMessage = 'Deleted $deletedCount conference(s)...';
          });
        }
      }

      setState(() {
        _statusMessage =
            'Done! Deleted $deletedCount AI-generated conference(s).';
        _isDeleting = false;
      });

      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: $e';
        _isDeleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1929),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Clean Up Conferences',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cleaning_services,
                size: 80,
                color: Colors.orange,
              ),
              const SizedBox(height: 24),
              const Text(
                'Delete AI-Generated Conferences',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'This will remove all conferences created by the AI seed data (Google, Antigravity, etc.)',
                style: TextStyle(color: Colors.grey[400], fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (_statusMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _statusMessage,
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isDeleting ? null : _deleteAllAIConferences,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isDeleting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Delete AI Conferences',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
