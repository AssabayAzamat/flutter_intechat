import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityConference {
  final String id;
  final String title;
  final String hostName;
  final String hostId;
  final String platform; // 'zoom', 'meet', 'teams', 'youtube', etc.
  final String meetingLink;
  final String language;
  final DateTime startTime;
  final String timeZone;
  final List<String> interestedUserIds;
  final String category; // 'Mobile', 'AI', 'Web', 'Cloud'
  final String description;

  CommunityConference({
    required this.id,
    required this.title,
    required this.hostName,
    required this.hostId,
    required this.platform,
    required this.meetingLink,
    required this.language,
    required this.startTime,
    required this.timeZone,
    required this.interestedUserIds,
    required this.category,
    required this.description,
  });

  bool get isLive {
    final now = DateTime.now();
    // determine if conference is live (e.g. within 2 hours of start time? or custom duration?)
    // For simplicity, let's say it's live if it started less than 2 hours ago.
    final diff = now.difference(startTime);
    return diff.inMinutes >= 0 && diff.inMinutes < 120;
  }

  bool get isUpcoming {
    return DateTime.now().isBefore(startTime);
  }

  factory CommunityConference.fromMap(Map<String, dynamic> data, String id) {
    return CommunityConference(
      id: id,
      title: data['title'] ?? '',
      hostName: data['hostName'] ?? 'Unknown Host',
      hostId: data['hostId'] ?? '',
      platform: data['platform'] ?? 'Generic',
      meetingLink: data['meetingLink'] ?? '',
      language: data['language'] ?? 'English',
      startTime: (data['startTime'] as Timestamp).toDate(),
      timeZone: data['timeZone'] ?? 'UTC',
      interestedUserIds: List<String>.from(data['interestedUserIds'] ?? []),
      category: data['category'] ?? 'General',
      description: data['description'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'hostName': hostName,
      'hostId': hostId,
      'platform': platform,
      'meetingLink': meetingLink,
      'language': language,
      'startTime': Timestamp.fromDate(startTime),
      'timeZone': timeZone,
      'interestedUserIds': interestedUserIds,
      'category': category,
      'description': description,
    };
  }
}
