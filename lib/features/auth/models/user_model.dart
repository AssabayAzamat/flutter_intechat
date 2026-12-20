class UserModel {
  final String id;
  final String email;
  final String name;
  final String username;
  final String bio;
  final String photoUrl; // NEW: profile picture URL
  final String techStack; // NEW: user's tech stack/role
  final DateTime? createdAt; // NEW: account creation time
  final DateTime? lastSeen; // NEW: last activity time
  final String headline;
  final List<String> skills;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.username,
    required this.bio,
    this.photoUrl = '',
    this.techStack = '',
    this.createdAt,
    this.lastSeen,
    this.headline = '',
    this.skills = const [],
  });

  // Create from Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      id: documentId,
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      username: map['username'] ?? '',
      bio: map['bio'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      techStack: map['techStack'] ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : null,
      lastSeen: map['lastSeen'] != null
          ? DateTime.parse(map['lastSeen'])
          : null,
      headline: map['headline'] ?? '',
      skills: List<String>.from(map['skills'] ?? const []),
    );
  }

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'nameLower': name.toLowerCase(),
      'username': username,
      'bio': bio,
      'photoUrl': photoUrl,
      'techStack': techStack,
      'createdAt': createdAt?.toIso8601String(),
      'lastSeen': lastSeen?.toIso8601String(),
    };
  }
}
