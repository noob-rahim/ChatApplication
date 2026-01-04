import 'package:cloud_firestore/cloud_firestore.dart';

class ContactModel {
  final String uid;
  final String name;
  final String username;
  final String? avatar;
  final String? lastMessage;
  final Timestamp? lastMessageTime;
  final int unreadCount;

  ContactModel({
    required this.uid,
    required this.name,
    required this.username,
    this.avatar,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
  });

  factory ContactModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ContactModel(
      uid: doc.id,
      name: data['name'] ?? '',
      username: data['username'] ?? '',
      avatar: data['avatar'],
      lastMessage: data['lastMessage'],
      lastMessageTime: data['lastMessageTime'],
      unreadCount: (data['unreadCount'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'username': username,
      'avatar': avatar,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime,
      'unreadCount': unreadCount,
    };
  }
}
