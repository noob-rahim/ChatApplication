import 'package:cloud_firestore/cloud_firestore.dart';

class FriendRequestModel {
  final String senderId;
  final String senderName;
  final String senderUsername;
  final String? senderAvatar;
  final String status; // pending, accepted, rejected
  final Timestamp timestamp;

  FriendRequestModel({
    required this.senderId,
    required this.senderName,
    required this.senderUsername,
    this.senderAvatar,
    required this.status,
    required this.timestamp,
  });

  factory FriendRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendRequestModel(
      senderId: data['senderId'] as String,
      senderName: data['senderName'] as String? ?? '',
      senderUsername: data['senderUsername'] as String? ?? '',
      senderAvatar: data['senderAvatar'] as String?,
      status: data['status'] as String? ?? 'pending',
      timestamp: data['timestamp'] as Timestamp? ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'senderName': senderName,
    'senderUsername': senderUsername,
    'senderAvatar': senderAvatar,
    'status': status,
    'timestamp': timestamp,
  };
}
