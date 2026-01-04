import 'dart:io';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chat_link_app/data/models/group_model.dart';
import 'package:chat_link_app/data/repositories/group_repository.dart';
import 'package:chat_link_app/logic/cubits/group/group_state.dart';

/// Cubit for managing group chat operations
/// Handles:
/// - Creating and managing groups
/// - Managing group members
/// - Loading group data
/// - Uploading group photos
class GroupCubit extends Cubit<GroupState> {
  final GroupRepository _groupRepository;

  GroupCubit({required GroupRepository groupRepository})
    : _groupRepository = groupRepository,
      super(const GroupState());

  /// Load all groups for the current user
  Future<void> loadUserGroups(String userId) async {
    try {
      emit(state.copyWith(status: GroupStatus.loading));

      _groupRepository
          .getUserGroups(userId)
          .listen(
            (groups) {
              emit(
                state.copyWith(
                  status: GroupStatus.loaded,
                  groups: groups,
                  error: null,
                ),
              );
            },
            onError: (e) {
              log('Error loading groups: $e');
              emit(
                state.copyWith(
                  status: GroupStatus.error,
                  error: 'Failed to load groups: ${e.toString()}',
                ),
              );
            },
          );
    } catch (e) {
      log('Error in loadUserGroups: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to load groups: ${e.toString()}',
        ),
      );
    }
  }

  /// Load a specific group
  Future<void> loadGroup(String groupId, String currentUserId) async {
    try {
      emit(state.copyWith(status: GroupStatus.loading));

      final group = await _groupRepository.getGroup(groupId);
      final isAdmin = group.isUserAdmin(currentUserId);

      emit(
        state.copyWith(
          status: GroupStatus.loaded,
          group: group,
          isAdmin: isAdmin,
          error: null,
        ),
      );
    } catch (e) {
      log('Error loading group: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to load group: ${e.toString()}',
        ),
      );
    }
  }

  /// Listen to real-time group updates
  void listenToGroup(String groupId, String currentUserId) {
    _groupRepository
        .getGroupStream(groupId)
        .listen(
          (group) {
            final isAdmin = group.isUserAdmin(currentUserId);
            emit(
              state.copyWith(
                status: GroupStatus.loaded,
                group: group,
                isAdmin: isAdmin,
                error: null,
              ),
            );
          },
          onError: (e) {
            log('Error listening to group: $e');
            emit(
              state.copyWith(
                status: GroupStatus.error,
                error: 'Failed to sync group: ${e.toString()}',
              ),
            );
          },
        );
  }

  /// Create a new group
  Future<GroupModel?> createGroup({
    required String groupName,
    required String adminId,
    required List<String> memberIds,
    String? description,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.creating));

      final newGroup = await _groupRepository.createGroup(
        groupName: groupName,
        adminId: adminId,
        memberIds: memberIds,
        description: description,
      );

      emit(
        state.copyWith(
          status: GroupStatus.loaded,
          group: newGroup,
          groups: [...state.groups, newGroup],
          isAdmin: true,
          error: null,
        ),
      );

      return newGroup;
    } catch (e) {
      log('Error creating group: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to create group: ${e.toString()}',
        ),
      );
      return null;
    }
  }

  /// Add a member to the group
  Future<void> addMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      await _groupRepository.addMember(groupId: groupId, userId: userId);

      // Update local group state
      if (state.group != null) {
        final updatedMembers = [...state.group!.members, userId];
        final updatedRoles = {...state.group!.memberRoles};
        updatedRoles[userId] = 'member';

        final updatedGroup = state.group!.copyWith(
          members: updatedMembers,
          memberRoles: updatedRoles,
        );

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error adding member: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to add member: ${e.toString()}',
        ),
      );
    }
  }

  /// Remove a member from the group
  Future<void> removeMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      await _groupRepository.removeMember(groupId: groupId, userId: userId);

      // Update local group state
      if (state.group != null) {
        final updatedMembers = state.group!.members
            .where((id) => id != userId)
            .toList();
        final updatedRoles = {...state.group!.memberRoles};
        updatedRoles.remove(userId);

        final updatedGroup = state.group!.copyWith(
          members: updatedMembers,
          memberRoles: updatedRoles,
        );

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error removing member: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to remove member: ${e.toString()}',
        ),
      );
    }
  }

  /// Update group information
  Future<void> updateGroup({
    required String groupId,
    String? name,
    String? description,
    String? groupPhotoUrl,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      await _groupRepository.updateGroup(
        groupId: groupId,
        name: name,
        description: description,
        groupPhotoUrl: groupPhotoUrl,
      );

      // Update local state
      if (state.group != null) {
        final updatedGroup = state.group!.copyWith(
          name: name ?? state.group!.name,
          description: description ?? state.group!.description,
          groupPhotoUrl: groupPhotoUrl ?? state.group!.groupPhotoUrl,
        );

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error updating group: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to update group: ${e.toString()}',
        ),
      );
    }
  }

  /// Upload group photo
  Future<void> uploadGroupPhoto({
    required String groupId,
    required File imageFile,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      final photoUrl = await _groupRepository.uploadGroupPhoto(
        groupId: groupId,
        imageFile: imageFile,
      );

      // Update local state
      if (state.group != null) {
        final updatedGroup = state.group!.copyWith(groupPhotoUrl: photoUrl);

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error uploading group photo: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to upload photo: ${e.toString()}',
        ),
      );
    }
  }

  /// Promote a member to admin
  Future<void> promoteToAdmin({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _groupRepository.promoteToAdmin(groupId: groupId, userId: userId);

      // Update local state
      if (state.group != null) {
        final updatedRoles = {...state.group!.memberRoles};
        updatedRoles[userId] = 'admin';

        final updatedGroup = state.group!.copyWith(memberRoles: updatedRoles);

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error promoting user: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to promote user: ${e.toString()}',
        ),
      );
    }
  }

  /// Demote an admin to member
  Future<void> demoteToMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _groupRepository.demoteToMember(groupId: groupId, userId: userId);

      // Update local state
      if (state.group != null) {
        final updatedRoles = {...state.group!.memberRoles};
        updatedRoles[userId] = 'member';

        final updatedGroup = state.group!.copyWith(memberRoles: updatedRoles);

        emit(
          state.copyWith(
            status: GroupStatus.loaded,
            group: updatedGroup,
            error: null,
          ),
        );
      }
    } catch (e) {
      log('Error demoting user: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to demote user: ${e.toString()}',
        ),
      );
    }
  }

  /// Leave a group
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      await _groupRepository.leaveGroup(groupId: groupId, userId: userId);

      emit(
        state.copyWith(status: GroupStatus.loaded, group: null, error: null),
      );
    } catch (e) {
      log('Error leaving group: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to leave group: ${e.toString()}',
        ),
      );
    }
  }

  /// Delete a group
  Future<void> deleteGroup(String groupId) async {
    try {
      emit(state.copyWith(status: GroupStatus.updating));

      await _groupRepository.deleteGroup(groupId);

      final updatedGroups = state.groups.where((g) => g.id != groupId).toList();

      emit(
        state.copyWith(
          status: GroupStatus.loaded,
          group: null,
          groups: updatedGroups,
          error: null,
        ),
      );
    } catch (e) {
      log('Error deleting group: $e');
      emit(
        state.copyWith(
          status: GroupStatus.error,
          error: 'Failed to delete group: ${e.toString()}',
        ),
      );
    }
  }

  /// Clear error message
  void clearError() {
    emit(state.copyWith(error: null));
  }
}
