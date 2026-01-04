import 'dart:io';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:chat_link_app/data/models/chat_message.dart';
import 'package:chat_link_app/data/models/group_model.dart';
import 'package:chat_link_app/data/services/base_repository.dart';

/// Repository for handling group chat operations including:
/// - Creating and deleting groups
/// - Managing group members
/// - Sending group messages
/// - Uploading group photos
class GroupRepository extends BaseRepository {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference get _groups => firestore.collection('groups');

  CollectionReference getGroupMessagesCollection(String groupId) {
    return _groups.doc(groupId).collection('messages');
  }

  /// Create a new group chat
  /// Returns the created GroupModel
  Future<GroupModel> createGroup({
    required String groupName,
    required String adminId,
    required List<String> memberIds,
    String? description,
  }) async {
    try {
      // Create group document
      final groupRef = _groups.doc();

      // Ensure admin is in the member list
      if (!memberIds.contains(adminId)) {
        memberIds = [...memberIds, adminId];
      }

      final memberRoles = {
        for (var memberId in memberIds)
          memberId: memberId == adminId ? 'admin' : 'member',
      };

      final newGroup = GroupModel(
        id: groupRef.id,
        name: groupName,
        description: description,
        adminId: adminId,
        members: memberIds,
        memberRoles: memberRoles,
      );

      await groupRef.set(newGroup.toMap());
      log('Group created successfully: $groupName');

      return newGroup;
    } catch (e) {
      log('Error creating group: $e');
      rethrow;
    }
  }

  /// Get a group by ID
  Future<GroupModel> getGroup(String groupId) async {
    try {
      final doc = await _groups.doc(groupId).get();

      if (!doc.exists) {
        throw 'Group not found';
      }

      return GroupModel.fromFirestore(doc);
    } catch (e) {
      log('Error fetching group: $e');
      rethrow;
    }
  }

  /// Stream to listen for real-time group changes
  Stream<GroupModel> getGroupStream(String groupId) {
    return _groups.doc(groupId).snapshots().map((doc) {
      if (!doc.exists) {
        throw 'Group not found';
      }
      return GroupModel.fromFirestore(doc);
    });
  }

  /// Get all groups for a user (where user is a member)
  Stream<List<GroupModel>> getUserGroups(String userId) {
    return _groups
        .where('members', arrayContains: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GroupModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Add a member to a group
  /// Only group admin can add members
  Future<void> addMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _groups.doc(groupId).update({
        'members': FieldValue.arrayUnion([userId]),
        'memberRoles.$userId': 'member',
        'updatedAt': Timestamp.now(),
      });
      log('Member added to group: $userId');
    } catch (e) {
      log('Error adding member: $e');
      rethrow;
    }
  }

  /// Remove a member from a group
  /// Admin can remove any member, members can only leave
  Future<void> removeMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      final batch = firestore.batch();

      batch.update(_groups.doc(groupId), {
        'members': FieldValue.arrayRemove([userId]),
        'updatedAt': Timestamp.now(),
      });

      // Update nested field (memberRoles)
      await _groups.doc(groupId).update({
        'memberRoles.$userId': FieldValue.delete(),
      });

      log('Member removed from group: $userId');
    } catch (e) {
      log('Error removing member: $e');
      rethrow;
    }
  }

  /// Update group information (name, description, photo)
  /// Only group admin can update
  Future<void> updateGroup({
    required String groupId,
    String? name,
    String? description,
    String? groupPhotoUrl,
  }) async {
    try {
      final updates = <String, dynamic>{'updatedAt': Timestamp.now()};

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (groupPhotoUrl != null) updates['groupPhotoUrl'] = groupPhotoUrl;

      await _groups.doc(groupId).update(updates);
      log('Group updated successfully');
    } catch (e) {
      log('Error updating group: $e');
      rethrow;
    }
  }

  /// Upload group photo to Firebase Storage
  /// Returns the download URL
  Future<String> uploadGroupPhoto({
    required String groupId,
    required File imageFile,
  }) async {
    try {
      final fileName = 'group_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('groupPhotos/$groupId/$fileName');

      await ref.putFile(imageFile);
      final downloadUrl = await ref.getDownloadURL();

      // Update group document with new photo URL
      await _groups.doc(groupId).update({
        'groupPhotoUrl': downloadUrl,
        'updatedAt': Timestamp.now(),
      });

      log('Group photo uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      log('Error uploading group photo: $e');
      rethrow;
    }
  }

  /// Delete group photo from Firebase Storage
  Future<void> deleteGroupPhoto({required String photoUrl}) async {
    try {
      if (!photoUrl.contains('groupPhotos')) return;

      final ref = _storage.refFromURL(photoUrl);
      await ref.delete();
      log('Group photo deleted');
    } catch (e) {
      log('Error deleting group photo: $e');
    }
  }

  /// Send a message to a group
  Future<void> sendGroupMessage({
    required String groupId,
    required String senderId,
    required String content,
    MessageType type = MessageType.text,
    String? mediaUrl,
    String? fileName,
    int? fileSize,
    String? thumbnailUrl,
    String? mimeType,
  }) async {
    try {
      final batch = firestore.batch();
      final messageRef = getGroupMessagesCollection(groupId);
      final messageDoc = messageRef.doc();

      final message = ChatMessage(
        id: messageDoc.id,
        chatRoomId: groupId, // Use group ID as chat room ID
        senderId: senderId,
        receiverId: groupId, // Group ID as receiver for group messages
        content: content,
        type: type,
        timestamp: Timestamp.now(),
        readBy: [senderId],
        mediaUrl: mediaUrl,
        fileName: fileName,
        fileSize: fileSize,
        thumbnailUrl: thumbnailUrl,
        mimeType: mimeType,
      );

      batch.set(messageDoc, message.toMap());
      batch.update(_groups.doc(groupId), {
        'lastMessage': content,
        'lastMessageSenderId': senderId,
        'lastMessageTime': message.timestamp,
        'updatedAt': Timestamp.now(),
      });

      await batch.commit();
      log('Group message sent');
    } catch (e) {
      log('Error sending group message: $e');
      rethrow;
    }
  }

  /// Get messages from a group with pagination
  Stream<List<ChatMessage>> getGroupMessages(
    String groupId, {
    DocumentSnapshot? lastDocument,
  }) {
    var query = getGroupMessagesCollection(
      groupId,
    ).orderBy('timestamp', descending: true).limit(20);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    return query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList(),
    );
  }

  /// Get more group messages (for pagination)
  Future<List<ChatMessage>> getMoreGroupMessages(
    String groupId, {
    required DocumentSnapshot lastDocument,
  }) async {
    try {
      final query = getGroupMessagesCollection(groupId)
          .orderBy('timestamp', descending: true)
          .startAfterDocument(lastDocument)
          .limit(20);

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => ChatMessage.fromFirestore(doc))
          .toList();
    } catch (e) {
      log('Error fetching more group messages: $e');
      rethrow;
    }
  }

  /// Delete a group (only admin can delete)
  Future<void> deleteGroup(String groupId) async {
    try {
      // Delete all messages first
      final messages = await getGroupMessagesCollection(groupId).get();
      final batch = firestore.batch();

      for (var doc in messages.docs) {
        batch.delete(doc.reference);
      }

      // Delete group document
      batch.delete(_groups.doc(groupId));
      await batch.commit();

      log('Group deleted successfully');
    } catch (e) {
      log('Error deleting group: $e');
      rethrow;
    }
  }

  /// Leave a group (remove current user from members)
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    try {
      final group = await getGroup(groupId);

      // If user is the only admin, prevent leaving
      final adminCount = group.memberRoles.values
          .where((role) => role == 'admin')
          .length;
      final isLastAdmin = group.isUserAdmin(userId) && adminCount == 1;

      if (isLastAdmin) {
        throw 'Cannot leave group - you are the only admin. Please assign another admin first.';
      }

      await removeMember(groupId: groupId, userId: userId);
    } catch (e) {
      log('Error leaving group: $e');
      rethrow;
    }
  }

  /// Promote a member to admin
  /// Only current admin can promote
  Future<void> promoteToAdmin({
    required String groupId,
    required String userId,
  }) async {
    try {
      await _groups.doc(groupId).update({
        'memberRoles.$userId': 'admin',
        'updatedAt': Timestamp.now(),
      });
      log('User promoted to admin: $userId');
    } catch (e) {
      log('Error promoting user: $e');
      rethrow;
    }
  }

  /// Demote an admin to member
  /// Can't demote the last admin
  Future<void> demoteToMember({
    required String groupId,
    required String userId,
  }) async {
    try {
      final group = await getGroup(groupId);
      final adminCount = group.memberRoles.values
          .where((role) => role == 'admin')
          .length;

      if (adminCount <= 1) {
        throw 'Cannot demote - this is the last admin in the group';
      }

      await _groups.doc(groupId).update({
        'memberRoles.$userId': 'member',
        'updatedAt': Timestamp.now(),
      });
      log('User demoted to member: $userId');
    } catch (e) {
      log('Error demoting user: $e');
      rethrow;
    }
  }
}
