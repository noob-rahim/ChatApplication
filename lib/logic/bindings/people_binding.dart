import 'package:get/get.dart';
import 'package:chat_link_app/data/repositories/friend_request_repository.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/controllers/friend_request_controller.dart';

class PeopleBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FriendRequestRepository>(() => FriendRequestRepository());
    Get.lazyPut<FriendRequestController>(
      () => FriendRequestController(
        friendRequestRepo: Get.find(),
        profileRepo: Get.find(),
        contactsRepo: Get.find(),
        chatRepo: Get.find(),
        authRepo: Get.find(),
      ),
    );
  }
}
