import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/contact_model.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';

enum ContactsStatus { initial, loading, loaded, error }

class ContactsController extends GetxController {
  final ContactsFirestoreRepository _contactsRepository;

  late final String currentUserId;
  final Rx<ContactsStatus> status = ContactsStatus.initial.obs;
  final RxList<ContactModel> contacts = <ContactModel>[].obs;
  final Rx<String?> error = Rx<String?>(null);

  StreamSubscription? _subscription;

  ContactsController({required ContactsFirestoreRepository contactsRepository})
    : _contactsRepository = contactsRepository;

  @override
  void onInit() {
    super.onInit();
    // Get current user ID from auth or wherever you store it
    // For now, we'll expect it to be injected or fetched during setup
    ever(status, (_) {
      // Optional: handle status changes globally
    });
  }

  /// Initialize controller with current user ID and load contacts
  void initializeUser(String userId) {
    currentUserId = userId;
    loadContacts();
  }

  /// Load contacts stream
  void loadContacts() {
    status.value = ContactsStatus.loading;
    _subscription?.cancel();

    _subscription = _contactsRepository
        .getContactsStream(currentUserId)
        .listen(
          (contactsList) {
            contacts.assignAll(contactsList);
            status.value = ContactsStatus.loaded;
            error.value = null;
          },
          onError: (e) {
            status.value = ContactsStatus.error;
            error.value = e.toString();
          },
        );
  }

  /// Add a user as a contact (BIDIRECTIONAL)
  ///
  /// This method requires the current user's full data and the other user's full data
  /// to ensure proper bidirectional contact creation and validation.
  ///
  /// Parameters:
  /// - currentUserData: Full UserModel of the logged-in user
  /// - otherUser: Full UserModel of the user being added
  Future<void> addContactFromUser({
    required UserModel currentUserData,
    required UserModel otherUser,
  }) async {
    try {
      // Validate that we have valid data
      if (currentUserId.isEmpty) {
        throw Exception("User ID is not initialized");
      }

      // Call repository with FULL user data (not just IDs)
      await _contactsRepository.addContactFromUser(
        ownerId: currentUserId,
        ownerData: currentUserData,
        otherUser: otherUser,
      );

      // Reload contacts to reflect the new addition
      loadContacts();

      // Show success message
      Get.snackbar(
        'Success',
        '${otherUser.fullName} added to your contacts',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      // Log the error for debugging
      error.value = e.toString();

      // Show user-friendly error message
      Get.snackbar(
        'Error',
        'Failed to add contact: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );

      // Re-throw for calling code if needed
      rethrow;
    }
  }

  /// Cleanup resources
  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
