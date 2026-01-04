import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a group chat
/// Stores all group-related information including members, settings, and metadata
class GroupModel {
  final String id;
  final String name;
  final String? description;
  final String? groupPhotoUrl;
  final String adminId; // Creator/admin of the group
  final List<String> members;
  final Map<String, String> memberRoles; // userId -> role (admin|member)
  final String? lastMessage;
  final String? lastMessageSenderId;
  final Timestamp? lastMessageTime;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  GroupModel({
    required this.id,
    required this.name,
    this.description,
    this.groupPhotoUrl,
    required this.adminId,
    required this.members,
    Map<String, String>? memberRoles,
    this.lastMessage,
    this.lastMessageSenderId,
    this.lastMessageTime,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) : memberRoles = memberRoles ?? {adminId: 'admin'},
       createdAt = createdAt ?? Timestamp.now(),
       updatedAt = updatedAt ?? Timestamp.now();

  /// Check if a user is an admin of the group
  bool isUserAdmin(String userId) {
    return memberRoles[userId] == 'admin';
  }

  /// Check if user is a member of the group
  bool isMember(String userId) {
    return members.contains(userId);
  }

  /// Create a copy of this model with updated fields
  GroupModel copyWith({
    String? id,
    String? name,
    String? description,
    String? groupPhotoUrl,
    String? adminId,
    List<String>? members,
    Map<String, String>? memberRoles,
    String? lastMessage,
    String? lastMessageSenderId,
    Timestamp? lastMessageTime,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      groupPhotoUrl: groupPhotoUrl ?? this.groupPhotoUrl,
      adminId: adminId ?? this.adminId,
      members: members ?? this.members,
      memberRoles: memberRoles ?? this.memberRoles,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert model to Firestore document map
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'groupPhotoUrl': groupPhotoUrl,
      'adminId': adminId,
      'members': members,
      'memberRoles': memberRoles,
      'lastMessage': lastMessage,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageTime': lastMessageTime,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  /// Create model from Firestore document
  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'],
      groupPhotoUrl: data['groupPhotoUrl'],
      adminId: data['adminId'] ?? '',
      members: List<String>.from(data['members'] ?? []),
      memberRoles: Map<String, String>.from(data['memberRoles'] ?? {}),
      lastMessage: data['lastMessage'],
      lastMessageSenderId: data['lastMessageSenderId'],
      lastMessageTime: data['lastMessageTime'],
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  @override
  String toString() =>
      'GroupModel(id: $id, name: $name, members: ${members.length})';
}
