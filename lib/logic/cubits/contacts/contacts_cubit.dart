import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/logic/cubits/contacts/contacts_state.dart';

class ContactsCubit extends Cubit<ContactsState> {
  final ContactsFirestoreRepository _contactsRepository;
  final ProfileRepository? _profileRepository;
  StreamSubscription? _subscription;
  final String currentUserId;

  ContactsCubit({
    required ContactsFirestoreRepository contactsRepository,
    ProfileRepository? profileRepository,
    required this.currentUserId,
  }) : _contactsRepository = contactsRepository,
       _profileRepository = profileRepository,
       super(const ContactsState());

  void load() {
    emit(state.copyWith(status: ContactsStatus.loading));
    _subscription?.cancel();
    _subscription = _contactsRepository.getContactsStream(currentUserId).listen(
      (contacts) {
        emit(state.copyWith(status: ContactsStatus.loaded, contacts: contacts));
      },
      onError: (e) => emit(
        state.copyWith(status: ContactsStatus.error, error: e.toString()),
      ),
    );
  }

  Future<void> addContactFromUser({required UserModel otherUser}) async {
    try {
      // Ensure we have the owner's full profile data for bidirectional write
      if (_profileRepository == null) {
        throw Exception(
          'ProfileRepository is required to fetch current user data. Provide `profileRepository` when creating ContactsCubit.',
        );
      }

      final ownerData = await _profileRepository!.getUserProfile(currentUserId);

      await _contactsRepository.addContactFromUser(
        ownerId: currentUserId,
        ownerData: ownerData,
        otherUser: otherUser,
      );
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
