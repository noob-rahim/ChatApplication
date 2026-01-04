import 'package:get/get.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/controllers/contacts_controller.dart';

/// Binding for Add Contacts Screen
/// Registers all dependencies needed for adding contacts
class AddContactsBinding extends Bindings {
  @override
  void dependencies() {
    // Register repositories (if not already registered globally)
    Get.lazyPut<ContactsFirestoreRepository>(
      () => ContactsFirestoreRepository(),
      tag: 'contacts_repo',
    );
    Get.lazyPut<ProfileRepository>(
      () => ProfileRepository(),
      tag: 'profile_repo',
    );

    // Register the contacts controller with the dependency
    Get.lazyPut<ContactsController>(
      () => ContactsController(
        contactsRepository: Get.find<ContactsFirestoreRepository>(
          tag: 'contacts_repo',
        ),
      ),
    );
  }
}

/// Global binding for core repositories (register once at app startup)
class CoreBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), tag: 'auth_repo');
    Get.lazyPut<ContactsFirestoreRepository>(
      () => ContactsFirestoreRepository(),
    );
    Get.lazyPut<ProfileRepository>(() => ProfileRepository());
  }
}
