import 'dart:io';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/logic/cubits/profile/profile_state.dart';

/// Cubit for managing user profile operations
/// Handles:
/// - Loading user profile data
/// - Updating profile information
/// - Uploading profile photos
/// - Searching for users
class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _profileRepository;

  ProfileCubit({required ProfileRepository profileRepository})
    : _profileRepository = profileRepository,
      super(const ProfileState());

  /// Load user profile by userId
  Future<void> loadUserProfile(String userId) async {
    try {
      emit(state.copyWith(status: ProfileStatus.loading));

      final userProfile = await _profileRepository.getUserProfile(userId);

      emit(state.copyWith(status: ProfileStatus.loaded, user: userProfile));
    } catch (e) {
      log('Error loading profile: $e');
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          error: 'Failed to load profile: ${e.toString()}',
        ),
      );
    }
  }

  /// Listen to real-time profile updates for a user
  void listenToUserProfile(String userId) {
    _profileRepository
        .getUserProfileStream(userId)
        .listen(
          (updatedUser) {
            emit(
              state.copyWith(status: ProfileStatus.loaded, user: updatedUser),
            );
          },
          onError: (e) {
            log('Error listening to profile updates: $e');
            emit(
              state.copyWith(
                status: ProfileStatus.error,
                error: 'Failed to sync profile: ${e.toString()}',
              ),
            );
          },
        );
  }

  /// Update user profile (bio, full name, etc.)
  /// Does not handle profile photo
  Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? bio,
  }) async {
    try {
      emit(state.copyWith(status: ProfileStatus.updating));

      await _profileRepository.updateProfile(
        userId: userId,
        fullName: fullName,
        bio: bio,
      );

      // Update local state with new values
      final updatedUser = state.user?.copyWith(
        fullName: fullName ?? state.user?.fullName,
        bio: bio ?? state.user?.bio,
      );

      emit(state.copyWith(status: ProfileStatus.loaded, user: updatedUser));
    } catch (e) {
      log('Error updating profile: $e');
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          error: 'Failed to update profile: ${e.toString()}',
        ),
      );
    }
  }

  /// Upload profile photo
  /// Handles old photo deletion and new photo upload
  Future<void> uploadProfilePhoto({
    required String userId,
    required File imageFile,
  }) async {
    try {
      emit(state.copyWith(status: ProfileStatus.updating));

      // Delete old profile photo if it exists
      if (state.user?.profilePhotoUrl != null) {
        await _profileRepository.deleteProfilePhoto(
          userId: userId,
          photoUrl: state.user!.profilePhotoUrl!,
        );
      }

      // Upload new photo
      final photoUrl = await _profileRepository.uploadProfilePhoto(
        userId: userId,
        imageFile: imageFile,
      );

      // Update local state with new photo URL
      final updatedUser = state.user?.copyWith(profilePhotoUrl: photoUrl);

      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          user: updatedUser,
          uploadProgress: null,
        ),
      );
    } catch (e) {
      log('Error uploading profile photo: $e');
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          error: 'Failed to upload photo: ${e.toString()}',
          uploadProgress: null,
        ),
      );
    }
  }

  /// Enable edit mode for profile
  void enableEditMode() {
    emit(state.copyWith(isEditingProfile: true));
  }

  /// Disable edit mode for profile
  void disableEditMode() {
    emit(state.copyWith(isEditingProfile: false));
  }

  /// Clear error message
  void clearError() {
    emit(state.copyWith(error: null));
  }
}
