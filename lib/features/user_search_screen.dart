import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth/models/user_model.dart';
import 'chat/chat_screen.dart';
import 'chat/data/message_service.dart';
import 'chat/create_group_screen.dart';

class UserSearchScreen extends StatefulWidget {
  final bool isSelectionMode;
  final List<String>? excludedUserIds;
  final Function(List<UserModel>)? onUsersSelected;

  const UserSearchScreen({
    super.key,
    this.isSelectionMode = false,
    this.excludedUserIds,
    this.onUsersSelected,
  });

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<UserModel> _searchResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;

  // Multi-select mode
  late bool _isMultiSelectMode;
  Set<String> _selectedUserIds = {};
  Map<String, UserModel> _selectedUsers = {};

  @override
  void initState() {
    super.initState();
    _isMultiSelectMode = widget.isSelectionMode;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleMultiSelect() {
    // If in selection mode, don't allow toggling off multi-select purely
    if (widget.isSelectionMode) return;

    setState(() {
      _isMultiSelectMode = !_isMultiSelectMode;
      if (!_isMultiSelectMode) {
        _selectedUserIds.clear();
        _selectedUsers.clear();
      }
    });
  }

  void _toggleUserSelection(UserModel user) {
    setState(() {
      if (_selectedUserIds.contains(user.id)) {
        _selectedUserIds.remove(user.id);
        _selectedUsers.remove(user.id);
      } else {
        _selectedUserIds.add(user.id);
        _selectedUsers[user.id] = user;
      }
    });
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      // Remove @ symbol if present and convert to lowercase
      String queryLower = query.trim().toLowerCase();
      if (queryLower.startsWith('@')) {
        queryLower = queryLower.substring(1);
      }

      // Search by username (more precise)
      QuerySnapshot usernameSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: queryLower)
          .limit(20)
          .get();

      List<UserModel> results = [];
      final excludedIds = widget.excludedUserIds ?? [];

      // Add username matches
      for (var doc in usernameSnapshot.docs) {
        if (doc.id != currentUserId && !excludedIds.contains(doc.id)) {
          results.add(
            UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id),
          );
        }
      }

      // Also search by name (contains)
      if (results.isEmpty) {
        QuerySnapshot nameSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .orderBy('name')
            .startAt([queryLower])
            .endAt(['$queryLower\uf8ff'])
            .limit(20)
            .get();

        for (var doc in nameSnapshot.docs) {
          if (doc.id != currentUserId && !excludedIds.contains(doc.id)) {
            final user = UserModel.fromMap(
              doc.data() as Map<String, dynamic>,
              doc.id,
            );
            if (!results.any((u) => u.id == user.id)) {
              results.add(user);
            }
          }
        }
      }

      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      setState(() {
        _isSearching = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Search error: $e')));
      }
    }
  }

  Future<void> _startChat(UserModel user) async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Opening chat...')));
      }

      // Import MessageService
      final messageService = MessageService();

      // Get or create chat
      final chatId = await messageService.getOrCreateChat(
        otherUserId: user.id,
        otherUserName: user.name,
        otherUserPhotoUrl: user.photoUrl,
        otherUsername: user.username,
      );

      // Navigate to chat screen
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatId: chatId,
              otherUserId: user.id,
              otherUserName: user.name,
              otherUserPhotoUrl: user.photoUrl.isNotEmpty
                  ? user.photoUrl
                  : 'https://i.pravatar.cc/150?img=${user.id.hashCode % 70}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1929),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1929),
        title: Text(
          _isMultiSelectMode
              ? '${_selectedUserIds.length} selected'
              : 'Find Users',
        ),
        elevation: 0,
        actions: [
          if (!widget.isSelectionMode)
            IconButton(
              icon: Icon(
                _isMultiSelectMode ? Icons.close : Icons.group_add,
                color: Colors.white,
              ),
              onPressed: _toggleMultiSelect,
              tooltip: _isMultiSelectMode ? 'Cancel' : 'Select Multiple',
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search by @username or name',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF2196F3)),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          _searchUsers('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF1A2332),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF2196F3),
                    width: 2,
                  ),
                ),
              ),
              onChanged: (value) {
                // Debounce search
                Future.delayed(const Duration(milliseconds: 500), () {
                  if (_searchController.text == value) {
                    _searchUsers(value);
                  }
                });
              },
              onSubmitted: _searchUsers,
            ),
          ),

          // Search Results
          Expanded(
            child: _isSearching
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF2196F3)),
                  )
                : _hasSearched && _searchResults.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_search,
                          size: 80,
                          color: Colors.grey[700],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No users found',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try searching with a different username',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : !_hasSearched
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_alt_outlined,
                          size: 80,
                          color: Colors.grey[700],
                          key: const Key('search_icon'),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Search for users',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enter a username or name above',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final user = _searchResults[index];
                      final isSelected = _selectedUserIds.contains(user.id);

                      return Card(
                        color: isSelected
                            ? const Color(0xFF1E3A5F)
                            : const Color(0xFF1A2332),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isSelected
                              ? const BorderSide(
                                  color: Color(0xFF2196F3),
                                  width: 2,
                                )
                              : BorderSide.none,
                        ),
                        child: ListTile(
                          onTap: _isMultiSelectMode
                              ? () => _toggleUserSelection(user)
                              : () => _startChat(user),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: _isMultiSelectMode
                              ? Checkbox(
                                  value: isSelected,
                                  onChanged: (bool? value) {
                                    _toggleUserSelection(user);
                                  },
                                  activeColor: const Color(0xFF2196F3),
                                )
                              : CircleAvatar(
                                  radius: 28,
                                  backgroundImage: user.photoUrl.isNotEmpty
                                      ? NetworkImage(user.photoUrl)
                                      : NetworkImage(
                                              'https://i.pravatar.cc/150?img=${user.id.hashCode % 70}',
                                            )
                                            as ImageProvider,
                                ),
                          title: Text(
                            user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '@${user.username}',
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 14,
                                ),
                              ),
                              if (user.bio.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  user.bio,
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                          trailing: _isMultiSelectMode
                              ? null
                              : ElevatedButton(
                                  onPressed: () => _startChat(user),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2196F3),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('Chat'),
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _isMultiSelectMode && _selectedUserIds.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2332),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Min 2 users logic only for creating group, not for adding participants
                    if (!widget.isSelectionMode &&
                        _selectedUserIds.length < 2) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Select at least 2 users for a group'),
                        ),
                      );
                      return;
                    }

                    if (widget.isSelectionMode) {
                      if (widget.onUsersSelected != null) {
                        widget.onUsersSelected!(_selectedUsers.values.toList());
                      }
                      Navigator.pop(context);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              CreateGroupScreen(selectedUsers: _selectedUsers),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    widget.isSelectionMode
                        ? Icons.add_circle_outline
                        : Icons.group,
                  ),
                  label: Text(
                    widget.isSelectionMode
                        ? 'Add ${_selectedUserIds.length} Members'
                        : 'Create Group (${_selectedUserIds.length} members)',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
