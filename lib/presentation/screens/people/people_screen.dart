import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/models/friend_request_model.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/data/repositories/friend_request_repository.dart';
import 'package:chat_link_app/logic/controllers/friend_request_controller.dart';
import 'package:chat_link_app/logic/bindings/people_binding.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({Key? key}) : super(key: key);

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  final _searchController = TextEditingController();
  late final ProfileRepository _profileRepo;
  late final ContactsFirestoreRepository _contactsRepo;
  late final FriendRequestController _friendReqController;
  late final FriendRequestRepository _friendReqRepo;

  List<UserModel> _users = [];
  List<UserModel> _filteredUsers = [];
  List<FriendRequestModel> _incomingRequests = [];
  List<_PeopleRow> _rows = [];
  String _searchQuery = '';
  List<String> _contactIds = [];
  List<String> _sentRequestIds = [];
  bool _loading = false;

  // Stream subscriptions to properly dispose
  StreamSubscription? _contactsSubscription;
  StreamSubscription? _requestsSubscription;
  StreamSubscription? _incomingRequestsSubscription;

  @override
  void initState() {
    super.initState();
    PeopleBinding().dependencies();
    _profileRepo = Get.find<ProfileRepository>();
    _contactsRepo = Get.find<ContactsFirestoreRepository>();
    _friendReqController = Get.find<FriendRequestController>();
    _friendReqRepo = Get.find<FriendRequestRepository>();

    _loadAll();

    // Listen to contacts stream to update excluded users
    final currentUserId = Get.find<AuthRepository>().currentUser?.uid ?? '';
    if (currentUserId.isNotEmpty) {
      _contactsSubscription = _contactsRepo
          .getContactsStream(currentUserId)
          .listen((list) {
            if (mounted) {
              setState(() {
                _contactIds = list.map((c) => c.uid).toList();
                _rows = _buildRows();
              });
            }
          });

      // Listen to outgoing requests
      _requestsSubscription = Get.find<FriendRequestRepository>()
          .getOutgoingRequestsStream(currentUserId)
          .listen((list) {
            if (mounted) {
              setState(() {
                _sentRequestIds = list
                    .map((m) => m['receiverId'] as String)
                    .toList();
                _rows = _buildRows();
              });
            }
          });

      // Listen to incoming friend requests
      _incomingRequestsSubscription = _friendReqRepo
          .getIncomingRequestsStream(currentUserId)
          .listen((list) {
            if (mounted) {
              setState(() {
                _incomingRequests = list;
                _rows = _buildRows();
              });
            }
          });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _contactsSubscription?.cancel();
    _requestsSubscription?.cancel();
    _incomingRequestsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final currentUserId = Get.find<AuthRepository>().currentUser?.uid ?? '';
      final allUsers = await _profileRepo.getAllUsers();
      // Exclude current user, contacts and sent requests
      setState(() {
        _users = allUsers.where((u) => u.uid != currentUserId).toList();
      });
      _performSearch(_searchQuery);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to load users: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  /// Perform local search and sorting on loaded users
  void _performSearch(String query) {
    if (query.isEmpty) {
      // No search - show all users sorted alphabetically
      setState(() {
        _filteredUsers = List.from(_users)
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
        _searchQuery = query;
        _rows = _buildRows();
      });
    } else {
      // Filter by partial match (case-insensitive) and sort alphabetically
      final queryLower = query.toLowerCase();
      final filtered = _users
          .where(
            (user) =>
                user.fullName.toLowerCase().contains(queryLower) ||
                user.username.toLowerCase().contains(queryLower),
          )
          .toList();

      setState(() {
        _filteredUsers = filtered
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
        _searchQuery = query;
        _rows = _buildRows();
      });
    }
  }

  Future<void> _sendRequest(UserModel user) async {
    try {
      await _friendReqController.sendRequest(user);
      Get.snackbar(
        'Success',
        'Friend request sent',
        snackPosition: SnackPosition.BOTTOM,
      );
      setState(() {
        _sentRequestIds.add(user.uid);
        _rows = _buildRows();
      });
    } catch (e) {
      Get.snackbar(
        'Error',
        'Could not send request: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _acceptRequest(String senderId) async {
    try {
      await _friendReqController.acceptRequest(senderId);
      Get.snackbar(
        'Success',
        'Friend added',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to accept: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _rejectRequest(String senderId) async {
    try {
      await _friendReqController.rejectRequest(senderId);
      Get.snackbar(
        'Success',
        'Request rejected',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to reject: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _openChat(UserModel user) {
    Get.toNamed('/chat', arguments: user);
  }

  List<_PeopleRow> _buildRows() {
    final contacts =
        _filteredUsers.where((u) => _contactIds.contains(u.uid)).toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));

    final nonContacts =
        _filteredUsers.where((u) => !_contactIds.contains(u.uid)).toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));

    final requestRows = _incomingRequests
        .map((r) => _PeopleRow.request(r))
        .toList();

    return [
      ...contacts.map(_PeopleRow.contact),
      ...nonContacts.map(_PeopleRow.nonContact),
      ...requestRows,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('People')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _performSearch,
              decoration: InputDecoration(
                hintText: 'Search users',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: _filteredUsers.isEmpty && _searchQuery.isNotEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_search,
                            size: 48,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No users found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try searching with a different name or username',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _rows.length,
                      itemBuilder: (context, index) {
                        final row = _rows[index];
                        switch (row.type) {
                          case _PeopleRowType.contact:
                            final user = row.user!;
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundImage: user.profilePhotoUrl != null
                                    ? NetworkImage(user.profilePhotoUrl!)
                                    : null,
                                child: user.profilePhotoUrl == null
                                    ? Text(
                                        user.fullName.isNotEmpty
                                            ? user.fullName[0]
                                            : user.username[0],
                                      )
                                    : null,
                              ),
                              title: Text(user.fullName),
                              subtitle: Text('@${user.username}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chat_bubble_outline),
                                    onPressed: () => _openChat(user),
                                    tooltip: 'Chat',
                                  ),
                                  const Text('Friend'),
                                ],
                              ),
                            );
                          case _PeopleRowType.nonContact:
                            final user = row.user!;
                            final requested = _sentRequestIds.contains(
                              user.uid,
                            );
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundImage: user.profilePhotoUrl != null
                                    ? NetworkImage(user.profilePhotoUrl!)
                                    : null,
                                child: user.profilePhotoUrl == null
                                    ? Text(
                                        user.fullName.isNotEmpty
                                            ? user.fullName[0]
                                            : user.username[0],
                                      )
                                    : null,
                              ),
                              title: Text(user.fullName),
                              subtitle: Text('@${user.username}'),
                              trailing: requested
                                  ? const Text('Requested')
                                  : ElevatedButton.icon(
                                      onPressed: () => _sendRequest(user),
                                      icon: const Icon(Icons.person_add_alt_1),
                                      label: const Text('Add Friend'),
                                    ),
                            );
                          case _PeopleRowType.request:
                            final request = row.request!;
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundImage: request.senderAvatar != null
                                    ? NetworkImage(request.senderAvatar!)
                                    : null,
                                child: request.senderAvatar == null
                                    ? Text(
                                        request.senderName.isNotEmpty
                                            ? request.senderName[0]
                                            : request.senderUsername[0],
                                      )
                                    : null,
                              ),
                              title: Text(request.senderName),
                              subtitle: Text('@${request.senderUsername}'),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'confirm') {
                                    _acceptRequest(request.senderId);
                                  } else if (value == 'reject') {
                                    _rejectRequest(request.senderId);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'confirm',
                                    child: Text('Confirm'),
                                  ),
                                  PopupMenuItem(
                                    value: 'reject',
                                    child: Text('Reject'),
                                  ),
                                ],
                                child: const Icon(Icons.more_vert),
                              ),
                            );
                        }
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PeopleRowType { contact, nonContact, request }

class _PeopleRow {
  _PeopleRow({required this.type, this.user, this.request});

  factory _PeopleRow.contact(UserModel user) =>
      _PeopleRow(type: _PeopleRowType.contact, user: user);

  factory _PeopleRow.nonContact(UserModel user) =>
      _PeopleRow(type: _PeopleRowType.nonContact, user: user);

  factory _PeopleRow.request(FriendRequestModel request) =>
      _PeopleRow(type: _PeopleRowType.request, request: request);

  final _PeopleRowType type;
  final UserModel? user;
  final FriendRequestModel? request;
}
