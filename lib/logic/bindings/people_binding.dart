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
    // Controllers are now registered globally in main.dart
    // This binding is kept for compatibility but doesn't register anything new
    // The dependencies are already available via Get.find()

    // Verify dependencies are available (will throw if not found)
    Get.find<FriendRequestRepository>();
    Get.find<FriendRequestController>();
  }
}
