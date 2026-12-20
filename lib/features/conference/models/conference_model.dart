import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityConference {
  final String id;
  final String title;
  final String hostName;
  final String hostId;
  final String platform; // 'zoom', 'meet', 'teams'
  final String meetingLink;
  final String language;
  final DateTime startTime;

  /// When it ends; events saved before this existed last two hours.
  final DateTime? endTime;
  final String timeZone; // e.g., 'UTC'
  final List<String> interestedUserIds;
  final String category;
  final String description;
  final String imageUrl; // Kept from old model just in case, or for UI

  CommunityConference({
    required this.id,
    required this.title,
    required this.hostName,
    required this.hostId,
    required this.platform,
    required this.meetingLink,
    required this.language,
    required this.startTime,
    this.endTime,
    required this.timeZone,
    required this.interestedUserIds,
    required this.category,
    required this.description,
    this.imageUrl = '',
  });

  DateTime get end => endTime ?? startTime.add(const Duration(hours: 2));

  bool get isLive {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(end);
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
      endTime: (data['endTime'] as Timestamp?)?.toDate(),
      timeZone: data['timeZone'] ?? 'UTC',
      interestedUserIds: List<String>.from(data['interestedUserIds'] ?? []),
      category: data['category'] ?? 'General',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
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
      if (endTime != null) 'endTime': Timestamp.fromDate(endTime!),
      'timeZone': timeZone,
      'interestedUserIds': interestedUserIds,
      'category': category,
      'description': description,
      'imageUrl': imageUrl,
    };
  }
}
