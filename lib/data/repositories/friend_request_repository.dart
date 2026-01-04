import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chat_link_app/data/models/friend_request_model.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/services/base_repository.dart';

/// Repository to manage friend requests
/// Firestore structure used:
/// - users/{receiverId}/friend_requests/{senderId}
/// - users/{senderId}/sent_requests/{receiverId}
class FriendRequestRepository extends BaseRepository {
  CollectionReference usersRef() => firestore.collection('users');

  DocumentReference incomingRequestRef(String receiverId, String senderId) {
    return usersRef()
        .doc(receiverId)
        .collection('friend_requests')
        .doc(senderId);
  }

  DocumentReference outgoingRequestRef(String senderId, String receiverId) {
    return usersRef().doc(senderId).collection('sent_requests').doc(receiverId);
  }

  /// Send friend request: creates both incoming and outgoing documents atomically
  Future<void> sendFriendRequest({
    required UserModel sender,
    required UserModel receiver,
  }) async {
    if (sender.uid == receiver.uid)
      throw Exception('Cannot send request to yourself');

    final incomingRef = incomingRequestRef(receiver.uid, sender.uid);
    final outgoingRef = outgoingRequestRef(sender.uid, receiver.uid);

    // Check if already sent
    final exists = await outgoingRef.get();
    if (exists.exists) throw Exception('Friend request already sent');

    final batch = firestore.batch();

    final payload = {
      'senderId': sender.uid,
      'senderName': sender.fullName,
      'senderUsername': sender.username,
      'senderAvatar': sender.profilePhotoUrl,
      'status': 'pending',
      'timestamp': Timestamp.now(),
    };

    batch.set(incomingRef, payload);
    batch.set(outgoingRef, {
      'receiverId': receiver.uid,
      'receiverName': receiver.fullName,
      'receiverUsername': receiver.username,
      'receiverAvatar': receiver.profilePhotoUrl,
      'status': 'pending',
      'timestamp': Timestamp.now(),
    });

    await batch.commit();
  }

  /// Cancel or delete request pair (used for cancel or after acceptance)
  Future<void> deleteRequestPair({
    required String senderId,
    required String receiverId,
  }) async {
    final incomingRef = incomingRequestRef(receiverId, senderId);
    final outgoingRef = outgoingRequestRef(senderId, receiverId);

    final batch = firestore.batch();
    batch.delete(incomingRef);
    batch.delete(outgoingRef);
    await batch.commit();
  }

  /// Reject a request: simply delete the pair
  Future<void> rejectRequest({
    required String senderId,
    required String receiverId,
  }) async {
    await deleteRequestPair(senderId: senderId, receiverId: receiverId);
  }

  /// Stream incoming requests for a user
  Stream<List<FriendRequestModel>> getIncomingRequestsStream(String userId) {
    return usersRef()
        .doc(userId)
        .collection('friend_requests')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => FriendRequestModel.fromFirestore(d))
              .toList(),
        );
  }

  /// Stream outgoing/sent requests for a user
  Stream<List<Map<String, dynamic>>> getOutgoingRequestsStream(String userId) {
    return usersRef()
        .doc(userId)
        .collection('sent_requests')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => d.data() as Map<String, dynamic>).toList(),
        );
  }
}
