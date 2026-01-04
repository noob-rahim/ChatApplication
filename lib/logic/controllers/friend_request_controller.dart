import 'package:get/get.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/friend_request_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/data/models/chat_room_model.dart';

class FriendRequestController extends GetxController {
  final FriendRequestRepository _friendRequestRepo;
  final ProfileRepository _profileRepo;
  final ContactsFirestoreRepository _contactsRepo;
  final ChatRepository _chatRepo;
  final AuthRepository _authRepo;

  FriendRequestController({
    required FriendRequestRepository friendRequestRepo,
    required ProfileRepository profileRepo,
    required ContactsFirestoreRepository contactsRepo,
    required ChatRepository chatRepo,
    required AuthRepository authRepo,
  }) : _friendRequestRepo = friendRequestRepo,
       _profileRepo = profileRepo,
       _contactsRepo = contactsRepo,
       _chatRepo = chatRepo,
       _authRepo = authRepo;

  /// Send a friend request from current user to target user
  Future<void> sendRequest(UserModel target) async {
    final currentUser = _authRepo.currentUser;
    if (currentUser == null) throw Exception('Not authenticated');

    // Get full current user data
    final currentUserData = await _profileRepo.getUserProfile(currentUser.uid);

    await _friendRequestRepo.sendFriendRequest(
      sender: currentUserData,
      receiver: target,
    );
  }

  /// Cancel outgoing request
  Future<void> cancelRequest(String receiverId) async {
    final currentUser = _authRepo.currentUser;
    if (currentUser == null) throw Exception('Not authenticated');
    await _friendRequestRepo.deleteRequestPair(
      senderId: currentUser.uid,
      receiverId: receiverId,
    );
  }

  /// Accept incoming request from senderId
  /// Returns ChatRoomModel if chat room created
  Future<ChatRoomModel?> acceptRequest(String senderId) async {
    final currentUser = _authRepo.currentUser;
    if (currentUser == null) throw Exception('Not authenticated');

    final currentUserData = await _profileRepo.getUserProfile(currentUser.uid);
    final senderData = await _profileRepo.getUserProfile(senderId);

    // Create bidirectional friendship using existing contacts repository
    await _contactsRepo.addContactFromUser(
      ownerId: currentUser.uid,
      ownerData: currentUserData,
      otherUser: senderData,
    );

    // Remove request docs (both incoming and outgoing)
    await _friendRequestRepo.deleteRequestPair(
      senderId: senderId,
      receiverId: currentUser.uid,
    );

    // Create or get chat room for the two users
    final chatRoom = await _chatRepo.getOrCreateChatRoom(
      currentUser.uid,
      senderId,
    );
    return chatRoom;
  }

  /// Reject incoming request
  Future<void> rejectRequest(String senderId) async {
    final currentUser = _authRepo.currentUser;
    if (currentUser == null) throw Exception('Not authenticated');

    await _friendRequestRepo.rejectRequest(
      senderId: senderId,
      receiverId: currentUser.uid,
    );
  }
}
