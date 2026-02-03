class ChatMessage {
  final String text;
  final bool isMe;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isMe,
    required this.timestamp,
  });
}

class ChatPreview {
  final String id;
  final String name;
  final String lastMessage;
  final String time;
  final String avatarUrl;
  final int unreadCount;

  ChatPreview({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.time,
    required this.avatarUrl,
    this.unreadCount = 0,
  });
}

final List<ChatPreview> mockChats = [
  ChatPreview(
    id: '1',
    name: 'Jane Doe',
    lastMessage: 'Hey! Are we still on for later?',
    time: '10:30 AM',
    avatarUrl: 'https://i.pravatar.cc/150?u=1',
    unreadCount: 2,
  ),
  ChatPreview(
    id: '2',
    name: 'John Smith',
    lastMessage: 'Sent you the files.',
    time: 'Yesterday',
    avatarUrl: 'https://i.pravatar.cc/150?u=2',
  ),
  ChatPreview(
    id: '3',
    name: 'Team Alpha',
    lastMessage: 'Alice: Great work everyone!',
    time: 'Yesterday',
    avatarUrl: 'https://i.pravatar.cc/150?u=3',
    unreadCount: 5,
  ),
];
