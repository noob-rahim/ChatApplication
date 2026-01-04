import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/user_model.dart';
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

  List<UserModel> _users = [];
  List<String> _contactIds = [];
  List<String> _sentRequestIds = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    PeopleBinding().dependencies();
    _profileRepo = Get.find<ProfileRepository>();
    _contactsRepo = Get.find<ContactsFirestoreRepository>();
    _friendReqController = Get.find<FriendRequestController>();

    _loadAll();

    // Listen to contacts stream to update excluded users
    final currentUserId = Get.find<AuthRepository>().currentUser?.uid ?? '';
    if (currentUserId.isNotEmpty) {
      _contactsRepo.getContactsStream(currentUserId).listen((list) {
        setState(() {
          _contactIds = list.map((c) => c.uid).toList();
        });
      });

      // Listen to outgoing requests
      Get.find<FriendRequestRepository>()
          .getOutgoingRequestsStream(currentUserId)
          .listen((list) {
            setState(() {
              _sentRequestIds = list
                  .map((m) => m['receiverId'] as String)
                  .toList();
            });
          });
    }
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
      });
    } catch (e) {
      Get.snackbar(
        'Error',
        'Could not send request: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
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
              decoration: InputDecoration(
                hintText: 'Search users',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () async {
                    final q = _searchController.text.trim();
                    if (q.isEmpty) {
                      await _loadAll();
                    } else {
                      setState(() => _loading = true);
                      final currentUserId =
                          Get.find<AuthRepository>().currentUser?.uid ?? '';
                      final results = await _profileRepo.searchUsers(
                        query: q,
                        currentUserId: currentUserId,
                      );
                      setState(() => _users = results);
                      setState(() => _loading = false);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: ListView.builder(
                itemCount: _users.length,
                itemBuilder: (context, index) {
                  final user = _users[index];
                  final isFriend = _contactIds.contains(user.uid);
                  final requested = _sentRequestIds.contains(user.uid);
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
                    trailing: isFriend
                        ? const Text('Friend')
                        : requested
                        ? const Text('Requested')
                        : ElevatedButton(
                            onPressed: () => _sendRequest(user),
                            child: const Text('Add Friend'),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
