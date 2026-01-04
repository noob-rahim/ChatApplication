import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/controllers/contacts_controller.dart';
import 'package:chat_link_app/logic/bindings/add_contacts_binding.dart';

class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _searchController = TextEditingController();
  late final ContactsController _contactsController;
  late final ProfileRepository _profileRepo;
  late final AuthRepository _authRepo;
  List<UserModel> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Initialize binding for this screen
    AddContactsBinding().dependencies();

    // Get the controller and repositories from GetX
    _contactsController = Get.find<ContactsController>();
    _profileRepo = Get.find<ProfileRepository>();
    _authRepo = Get.find<AuthRepository>();

    // Initialize controller with current user ID if not already initialized
    final currentUserId = _authRepo.currentUser?.uid ?? '';
    if (_contactsController.currentUserId.isEmpty) {
      _contactsController.initializeUser(currentUserId);
    }
  }

  Future<void> _search() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) {
      setState(() => _results = []);
      return;
    }

    setState(() => _loading = true);
    try {
      final currentUserId = _authRepo.currentUser?.uid ?? '';
      final users = await _profileRepo.searchUsers(
        query: q,
        currentUserId: currentUserId,
      );
      setState(() => _results = users);
    } catch (e) {
      Get.snackbar(
        'Search Error',
        'Error: $e',
        snackPosition: SnackPosition.BOTTOM,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Contact')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // Search bar
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by username or full name',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.search), onPressed: _search),
              ],
            ),
            const SizedBox(height: 12),

            // Loading indicator
            if (_loading) const LinearProgressIndicator(),

            // Results list
            Expanded(
              child: _results.isEmpty
                  ? Center(
                      child: Text(
                        _searchController.text.isEmpty
                            ? 'Search to find users'
                            : 'No results found',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final user = _results[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.1),
                            backgroundImage: user.profilePhotoUrl != null
                                ? NetworkImage(user.profilePhotoUrl!)
                                : null,
                            child: user.profilePhotoUrl == null
                                ? Text(
                                    user.fullName.isNotEmpty
                                        ? user.fullName[0].toUpperCase()
                                        : user.username[0].toUpperCase(),
                                  )
                                : null,
                          ),
                          title: Text(user.fullName),
                          subtitle: Text('@${user.username}'),
                          trailing: ElevatedButton(
                            onPressed: () => _addContact(user),
                            child: const Text('Add'),
                          ),
                        );
                      },
                    ),
            ),

            // Contacts observer (reactive UI)
            const SizedBox(height: 12),
            Obx(() {
              if (_contactsController.status.value == ContactsStatus.error) {
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    'Error: ${_contactsController.error.value}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }
              return const SizedBox();
            }),
          ],
        ),
      ),
    );
  }

  /// Add a contact after fetching current user's full data
  /// This ensures bidirectional contact creation with proper validation
  Future<void> _addContact(UserModel userToAdd) async {
    try {
      // Show loading indicator
      setState(() => _loading = true);

      // Fetch current user's FULL data (not just ID)
      final currentUserId = _authRepo.currentUser?.uid;
      if (currentUserId == null || currentUserId.isEmpty) {
        throw Exception("User is not authenticated");
      }

      // Get current user's complete profile (includes blockedUsers list)
      final currentUserData = await _profileRepo.getUserProfile(currentUserId);

      // Call controller with BOTH users' full data
      await _contactsController.addContactFromUser(
        currentUserData: currentUserData,
        otherUser: userToAdd,
      );

      // Remove from search results on success
      setState(() => _results.removeWhere((u) => u.uid == userToAdd.uid));
    } catch (e) {
      // Error messages are already shown by controller's snackbar
      debugPrint('Error adding contact: $e');
    } finally {
      // Hide loading indicator
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }
}
