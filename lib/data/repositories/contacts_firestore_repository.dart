import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chat_link_app/data/models/contact_model.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/services/base_repository.dart';

class ContactsFirestoreRepository extends BaseRepository {
  CollectionReference usersRef() => firestore.collection('users');

  DocumentReference contactDocRef(String ownerId, String contactId) {
    return usersRef().doc(ownerId).collection('contacts').doc(contactId);
  }

  Future<bool> contactExists(String ownerId, String contactId) async {
    final doc = await contactDocRef(ownerId, contactId).get();
    return doc.exists;
  }

  /// Add a contact BIDIRECTIONALLY
  /// When User A adds User B, User B also sees User A in their contacts
  ///
  /// Parameters:
  /// - ownerId: The user who is adding the contact (User A's UID)
  /// - ownerData: Full data of User A (needed for User B's contact list)
  /// - otherUser: The user being added (User B's full data)
  ///
  /// Validations:
  /// - User cannot add themselves
  /// - User A cannot add User B if A is in B's blockedUsers list
  /// - User A cannot add User B if A has blocked B
  /// - Prevent duplicate contacts
  Future<void> addContactFromUser({
    required String ownerId,
    required UserModel ownerData,
    required UserModel otherUser,
  }) async {
    // Validation 1: User cannot add themselves
    if (ownerId == otherUser.uid) {
      throw Exception("Cannot add yourself as contact");
    }

    // Validation 2: Check if User A is blocked by User B
    if (otherUser.blockedUsers.contains(ownerId)) {
      throw Exception(
        "Cannot add this user. They may have blocked you or restricted their contacts.",
      );
    }

    // Validation 3: Check if User A has blocked User B
    if (ownerData.blockedUsers.contains(otherUser.uid)) {
      throw Exception("Cannot add a blocked user");
    }

    // Check 4: Prevent duplicate - if A already has B as contact, skip
    final docRef1 = contactDocRef(ownerId, otherUser.uid);
    final exists1 = await docRef1.get();
    if (exists1.exists) {
      throw Exception("This user is already in your contacts");
    }

    // BIDIRECTIONAL: Create contact in BOTH users' lists
    // Use Firestore batch to ensure both writes succeed or both fail
    final batch = firestore.batch();

    // Step 1: Add User B to User A's contacts
    batch.set(docRef1, {
      'name': otherUser.fullName,
      'username': otherUser.username,
      'avatar': otherUser.profilePhotoUrl,
      'lastMessage': null,
      'lastMessageTime': null,
      'unreadCount': 0,
    });

    // Step 2: ALSO add User A to User B's contacts (BIDIRECTIONAL)
    final docRef2 = contactDocRef(otherUser.uid, ownerId);
    batch.set(docRef2, {
      'name': ownerData.fullName,
      'username': ownerData.username,
      'avatar': ownerData.profilePhotoUrl,
      'lastMessage': null,
      'lastMessageTime': null,
      'unreadCount': 0,
    });

    // Execute both writes atomically
    await batch.commit();
  }

  Stream<List<ContactModel>> getContactsStream(String ownerId) {
    return usersRef()
        .doc(ownerId)
        .collection('contacts')
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ContactModel.fromFirestore(d)).toList(),
        );
  }

  /// Remove contact bidirectionally (Unfriend)
  /// Removes both users from each other's contacts list atomically
  Future<void> removeContactBidirectionally({
    required String userId1,
    required String userId2,
  }) async {
    final batch = firestore.batch();

    // Remove userId2 from userId1's contacts
    final ref1 = contactDocRef(userId1, userId2);
    batch.delete(ref1);

    // Remove userId1 from userId2's contacts
    final ref2 = contactDocRef(userId2, userId1);
    batch.delete(ref2);

    // Execute both deletions atomically
    await batch.commit();
  }
}
