import 'package:chat_link_app/data/models/contact_model.dart';

enum ContactsStatus { initial, loading, loaded, error }

class ContactsState {
  final ContactsStatus status;
  final List<ContactModel> contacts;
  final String? error;

  const ContactsState({
    this.status = ContactsStatus.initial,
    this.contacts = const [],
    this.error,
  });

  ContactsState copyWith({
    ContactsStatus? status,
    List<ContactModel>? contacts,
    String? error,
  }) {
    return ContactsState(
      status: status ?? this.status,
      contacts: contacts ?? this.contacts,
      error: error ?? this.error,
    );
  }
}
