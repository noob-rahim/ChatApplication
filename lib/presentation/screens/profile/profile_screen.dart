import 'dart:io';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/services/service_locator.dart';
import 'package:chat_link_app/logic/cubits/profile/profile_cubit.dart';
import 'package:chat_link_app/logic/cubits/profile/profile_state.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/logic/controllers/friend_request_controller.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/bindings/people_binding.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  final bool isCurrentUser;

  const ProfileScreen({
    super.key,
    required this.userId,
    this.isCurrentUser = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileCubit _profileCubit;
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  File? _selectedImage;
  bool _isFriend = false;
  bool _checkingFriendship = false;

  @override
  void initState() {
    super.initState();
    _profileCubit = getIt<ProfileCubit>();
    _profileCubit.loadUserProfile(widget.userId);
    _profileCubit.listenToUserProfile(widget.userId);

    // Check if this user is a friend (only if not current user)
    if (!widget.isCurrentUser) {
      PeopleBinding().dependencies();
      _checkFriendshipStatus();
    }
  }

  Future<void> _checkFriendshipStatus() async {
    setState(() => _checkingFriendship = true);
    try {
      final currentUserId = Get.find<AuthRepository>().currentUser?.uid ?? '';
      if (currentUserId.isNotEmpty) {
        final contactsRepo = Get.find<ContactsFirestoreRepository>();
        final exists = await contactsRepo.contactExists(
          currentUserId,
          widget.userId,
        );
        setState(() => _isFriend = exists);
      }
    } catch (e) {
      log('Error checking friendship: $e');
    } finally {
      setState(() => _checkingFriendship = false);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (pickedFile != null) {
        final imageFile = File(pickedFile.path);

        // Check if file exists
        if (!await imageFile.exists()) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Image file not found')),
            );
          }
          return;
        }

        if (mounted) {
          setState(() {
            _selectedImage = imageFile;
          });
        }

        // Upload the image
        if (widget.isCurrentUser && mounted) {
          await _profileCubit.uploadProfilePhoto(
            userId: widget.userId,
            imageFile: _selectedImage!,
          );
        }
      } else {
        // User cancelled the picker
        if (mounted) {
          log('Image picker cancelled');
        }
      }
    } catch (e) {
      log('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  Future<void> _unfriend() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unfriend User'),
        content: const Text(
          'Are you sure you want to remove this person from your friends?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Unfriend'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final controller = Get.find<FriendRequestController>();
        await controller.unfriend(widget.userId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Friend removed successfully')),
          );
          setState(() => _isFriend = false);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to unfriend: $e')));
        }
      }
    }
  }

  Future<void> _saveProfile() async {
    final fullName = _fullNameController.text.trim();
    final bio = _bioController.text.trim();

    if (fullName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name cannot be empty')),
      );
      return;
    }

    await _profileCubit.updateProfile(
      userId: widget.userId,
      fullName: fullName,
      bio: bio,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
      _profileCubit.disableEditMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: _profileCubit,
      builder: (context, state) {
        if (state.status == ProfileStatus.loading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (state.status == ProfileStatus.error) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.error ?? 'Error loading profile'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        _profileCubit.loadUserProfile(widget.userId),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final user = state.user;
        if (user == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: const Center(child: Text('User not found')),
          );
        }

        // Update controllers when user data is loaded
        if (!state.isEditingProfile && _fullNameController.text.isEmpty) {
          _fullNameController.text = user.fullName;
          _bioController.text = user.bio ?? '';
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile'),
            actions: widget.isCurrentUser
                ? [
                    if (!state.isEditingProfile)
                      TextButton(
                        onPressed: () => _profileCubit.enableEditMode(),
                        child: const Text('Edit'),
                      )
                    else
                      TextButton(
                        onPressed: _saveProfile,
                        child: const Text('Save'),
                      ),
                  ]
                : null,
          ),
          body: state.isEditingProfile
              ? _buildEditingView(context, user, state)
              : _buildViewOnlyMode(context, user),
        );
      },
    );
  }

  Widget _buildViewOnlyMode(BuildContext context, UserModel user) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Profile header with avatar
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
            ),
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                // Profile photo
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).primaryColor,
                      width: 3,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage: user.profilePhotoUrl != null
                        ? NetworkImage(user.profilePhotoUrl!)
                        : null,
                    backgroundColor: Theme.of(
                      context,
                    ).primaryColor.withOpacity(0.2),
                    child: user.profilePhotoUrl == null
                        ? Text(
                            user.fullName[0].toUpperCase(),
                            style: const TextStyle(fontSize: 40),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                // Full name
                Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Username
                Text(
                  '@${user.username}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
                // Online status
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: user.isOnline ? Colors.green : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      user.isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        color: user.isOnline ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action buttons for non-current user (Add Friend / Unfriend)
          if (!widget.isCurrentUser)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _checkingFriendship
                  ? const Center(child: CircularProgressIndicator())
                  : _isFriend
                  ? SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _unfriend,
                        icon: const Icon(Icons.person_remove),
                        label: const Text('Unfriend'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

          // Profile details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bio section
                if (user.bio != null && user.bio!.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bio',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(user.bio!),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),

                // Contact information
                Text(
                  'Contact Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoTile(
                  icon: Icons.email,
                  label: 'Email',
                  value: user.email,
                ),
                const SizedBox(height: 12),
                _buildInfoTile(
                  icon: Icons.phone,
                  label: 'Phone',
                  value: user.phoneNumber,
                ),
                const SizedBox(height: 24),

                // Account information
                Text(
                  'Account Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoTile(
                  icon: Icons.calendar_today,
                  label: 'Joined',
                  value: _formatDate(user.createdAt.toDate()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditingView(
    BuildContext context,
    UserModel user,
    ProfileState state,
  ) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Profile header with avatar editing
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
            ),
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                // Profile photo with edit button
                Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).primaryColor,
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 60,
                        backgroundImage: _selectedImage != null
                            ? FileImage(_selectedImage!)
                            : (user.profilePhotoUrl != null
                                  ? NetworkImage(user.profilePhotoUrl!)
                                  : null),
                        backgroundColor: Theme.of(
                          context,
                        ).primaryColor.withOpacity(0.2),
                        child:
                            (_selectedImage == null &&
                                user.profilePhotoUrl == null)
                            ? Text(
                                user.fullName[0].toUpperCase(),
                                style: const TextStyle(fontSize: 40),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickProfileImage,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).primaryColor,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.status == ProfileStatus.updating)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      children: [
                        const SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 8),
                        const Text('Uploading...'),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Edit form
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Full name field
                TextField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Bio field
                TextField(
                  controller: _bioController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Bio (Optional)',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: state.status == ProfileStatus.updating
                        ? null
                        : _saveProfile,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: state.status == ProfileStatus.updating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text('Save Changes'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
