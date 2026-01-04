import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:developer';
import 'package:chat_link_app/data/models/chat_message.dart';
import 'package:chat_link_app/data/models/chat_room_model.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/services/base_repository.dart';

class ChatRepository extends BaseRepository {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference get _chatRooms => firestore.collection("chatRooms");

  CollectionReference getChatRoomMessages(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).collection("messages");
  }

  Future<ChatRoomModel> getOrCreateChatRoom(
    String currentUserId,
    String otherUserId,
  ) async {
    // Prevent creating a chat room with yourself
    if (currentUserId == otherUserId) {
      throw Exception("Cannot create a chat room with yourself");
    }

    final users = [currentUserId, otherUserId]..sort();
    final roomId = users.join("_");

    final roomDoc = await _chatRooms.doc(roomId).get();

    if (roomDoc.exists) {
      return ChatRoomModel.fromFirestore(roomDoc);
    }

    final currentUserData =
        (await firestore.collection("users").doc(currentUserId).get()).data()
            as Map<String, dynamic>;
    final otherUserData =
        (await firestore.collection("users").doc(otherUserId).get()).data()
            as Map<String, dynamic>;
    final participantsName = {
      currentUserId: currentUserData['fullName']?.toString() ?? "",
      otherUserId: otherUserData['fullName']?.toString() ?? "",
    };

    final newRoom = ChatRoomModel(
      id: roomId,
      participants: users,
      participantsName: participantsName,
      lastReadTime: {
        currentUserId: Timestamp.now(),
        otherUserId: Timestamp.now(),
      },
    );

    await _chatRooms.doc(roomId).set(newRoom.toMap());
    return newRoom;
  }

  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String content,
    MessageType type = MessageType.text,
  }) async {
    //batch
    final batch = firestore.batch();

    //get message sub collection

    final messageRef = getChatRoomMessages(chatRoomId);
    final messageDoc = messageRef.doc();

    //chatmessage

    final message = ChatMessage(
      id: messageDoc.id,
      chatRoomId: chatRoomId,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      type: type,
      timestamp: Timestamp.now(),
      readBy: [senderId],
    );

    //add message to sub collection
    batch.set(messageDoc, message.toMap());

    //update chatroom

    batch.update(_chatRooms.doc(chatRoomId), {
      "lastMessage": content,
      "lastMessageSenderId": senderId,
      "lastMessageTime": message.timestamp,
    });
    // Update contacts: set last message for sender and receiver, increment unread for receiver
    final senderContactRef = firestore
        .collection('users')
        .doc(senderId)
        .collection('contacts')
        .doc(receiverId);
    final receiverContactRef = firestore
        .collection('users')
        .doc(receiverId)
        .collection('contacts')
        .doc(senderId);

    batch.set(senderContactRef, {
      'lastMessage': content,
      'lastMessageTime': message.timestamp,
      'name':
          (await firestore.collection('users').doc(receiverId).get())
              .data()?['fullName'] ??
          '',
      'username':
          (await firestore.collection('users').doc(receiverId).get())
              .data()?['username'] ??
          '',
      'avatar': (await firestore.collection('users').doc(receiverId).get())
          .data()?['profilePhotoUrl'],
    }, SetOptions(merge: true));

    batch.set(receiverContactRef, {
      'lastMessage': content,
      'lastMessageTime': message.timestamp,
      'unreadCount': FieldValue.increment(1),
      'name':
          (await firestore.collection('users').doc(senderId).get())
              .data()?['fullName'] ??
          '',
      'username':
          (await firestore.collection('users').doc(senderId).get())
              .data()?['username'] ??
          '',
      'avatar': (await firestore.collection('users').doc(senderId).get())
          .data()?['profilePhotoUrl'],
    }, SetOptions(merge: true));
    await batch.commit();
  }

  //a--> b
  Stream<List<ChatMessage>> getMessages(
    String chatRoomId, {
    DocumentSnapshot? lastDocument,
  }) {
    var query = getChatRoomMessages(
      chatRoomId,
    ).orderBy('timestamp', descending: true).limit(20);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }
    return query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList(),
    );
  }

  Future<List<ChatMessage>> getMoreMessages(
    String chatRoomId, {
    required DocumentSnapshot lastDocument,
  }) async {
    final query = getChatRoomMessages(chatRoomId)
        .orderBy('timestamp', descending: true)
        .startAfterDocument(lastDocument)
        .limit(20);
    print("comingg");
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
  }

  Stream<List<ChatRoomModel>> getChatRooms(String userId) {
    return _chatRooms
        .where("participants", arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatRoomModel.fromFirestore(doc))
              .toList(),
        );
  }

  Stream<int> getUnreadCount(String chatRoomId, String userId) {
    return getChatRoomMessages(chatRoomId)
        .where("receiverId", isEqualTo: userId)
        .where('status', isEqualTo: MessageStatus.sent.toString())
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markMessagesAsRead(String chatRoomId, String userId) async {
    try {
      final batch = firestore.batch();

      //get all unread messages where user is receviver

      final unreadMessages = await getChatRoomMessages(chatRoomId)
          .where("receiverId", isEqualTo: userId)
          .where('status', isEqualTo: MessageStatus.sent.toString())
          .get();
      print("found ${unreadMessages.docs.length} unread messages");

      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {
          'readBy': FieldValue.arrayUnion([userId]),
          'status': MessageStatus.read.toString(),
        });

        await batch.commit();

        print("Marked messaegs as read for user $userId");
      }
    } catch (e) {}
  }

  Stream<Map<String, dynamic>> getUserOnlineStatus(String userId) {
    return firestore.collection("users").doc(userId).snapshots().map((
      snapshot,
    ) {
      final data = snapshot.data();
      return {
        'isOnline': data?['isOnline'] ?? false,
        'lastSeen': data?['lastSeen'],
      };
    });
  }

  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    await firestore.collection("users").doc(userId).update({
      'isOnline': isOnline,
      'lastSeen': Timestamp.now(),
    });
  }

  Future<void> updateTypingStatus(
    String chatRoomId,
    String userId,
    bool isTyping,
  ) async {
    try {
      final doc = await _chatRooms.doc(chatRoomId).get();
      if (!doc.exists) {
        print("chat room does not exist");
        return;
      }
      await _chatRooms.doc(chatRoomId).update({
        'isTyping': isTyping,
        'typingUserId': isTyping ? userId : null,
      });
    } catch (e) {
      print("error updating typing status");
    }
  }

  Stream<Map<String, dynamic>> getTypingStatus(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return {'isTyping': false, 'typingUserId': null};
      }
      final data = snapshot.data() as Map<String, dynamic>;
      return {
        "isTyping": data['isTyping'] ?? false,
        "typingUserId": data['typingUserId'],
      };
    });
  }

  Future<void> blockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      'blockedUsers': FieldValue.arrayUnion([blockedUserId]),
    });
  }

  Future<void> unBlockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      'blockedUsers': FieldValue.arrayRemove([blockedUserId]),
    });
  }

  Stream<bool> isUserBlocked(String currentUserId, String otherUserId) {
    return firestore.collection("users").doc(currentUserId).snapshots().map((
      doc,
    ) {
      final userData = UserModel.fromFirestore(doc);
      return userData.blockedUsers.contains(otherUserId);
    });
  }

  Stream<bool> amIBlocked(String currentUserId, String otherUserId) {
    return firestore.collection("users").doc(otherUserId).snapshots().map((
      doc,
    ) {
      final userData = UserModel.fromFirestore(doc);
      return userData.blockedUsers.contains(currentUserId);
    });
  }

  /// Upload image/media file to Firebase Storage
  /// Returns the download URL and optional thumbnail URL for images
  ///
  /// [chatRoomId] - The chat room ID for storage path
  /// [file] - The file to upload
  /// [messageType] - Type of media (image, file, video)
  /// Returns: {url, thumbnailUrl?, fileName, fileSize, mimeType}
  Future<Map<String, dynamic>> uploadChatMedia({
    required String chatRoomId,
    required File file,
    required MessageType messageType,
  }) async {
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final path = 'chatMedia/$chatRoomId/$fileName';
      final ref = _storage.ref().child(path);

      // Upload file
      final uploadTask = await ref.putFile(
        file,
        SettableMetadata(contentType: _getMimeType(messageType)),
      );

      final downloadUrl = await uploadTask.ref.getDownloadURL();
      final metadata = await uploadTask.ref.getMetadata();

      log('Chat media uploaded successfully: $downloadUrl');

      return {
        'url': downloadUrl,
        'fileName': fileName,
        'fileSize': metadata.size ?? 0,
        'mimeType': metadata.contentType,
      };
    } catch (e) {
      log('Error uploading chat media: $e');
      rethrow;
    }
  }

  /// Send a media message (image, file, video, etc.)
  Future<void> sendMediaMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String mediaUrl,
    required MessageType type,
    String? thumbnailUrl,
    String? fileName,
    int? fileSize,
    String? mimeType,
    String caption = '',
  }) async {
    try {
      final batch = firestore.batch();
      final messageRef = getChatRoomMessages(chatRoomId);
      final messageDoc = messageRef.doc();

      final message = ChatMessage(
        id: messageDoc.id,
        chatRoomId: chatRoomId,
        senderId: senderId,
        receiverId: receiverId,
        content: caption.isNotEmpty
            ? caption
            : 'Shared a ${type.toString().split('.').last}',
        type: type,
        timestamp: Timestamp.now(),
        readBy: [senderId],
        mediaUrl: mediaUrl,
        thumbnailUrl: thumbnailUrl,
        fileName: fileName,
        fileSize: fileSize,
        mimeType: mimeType,
      );

      batch.set(messageDoc, message.toMap());
      batch.update(_chatRooms.doc(chatRoomId), {
        "lastMessage": message.content,
        "lastMessageSenderId": senderId,
        "lastMessageTime": message.timestamp,
      });

      // also update contacts for media messages
      final senderContactRef2 = firestore
          .collection('users')
          .doc(senderId)
          .collection('contacts')
          .doc(receiverId);
      final receiverContactRef2 = firestore
          .collection('users')
          .doc(receiverId)
          .collection('contacts')
          .doc(senderId);

      batch.set(senderContactRef2, {
        'lastMessage': message.content,
        'lastMessageTime': message.timestamp,
        'name':
            (await firestore.collection('users').doc(receiverId).get())
                .data()?['fullName'] ??
            '',
        'username':
            (await firestore.collection('users').doc(receiverId).get())
                .data()?['username'] ??
            '',
        'avatar': (await firestore.collection('users').doc(receiverId).get())
            .data()?['profilePhotoUrl'],
      }, SetOptions(merge: true));

      batch.set(receiverContactRef2, {
        'lastMessage': message.content,
        'lastMessageTime': message.timestamp,
        'unreadCount': FieldValue.increment(1),
        'name':
            (await firestore.collection('users').doc(senderId).get())
                .data()?['fullName'] ??
            '',
        'username':
            (await firestore.collection('users').doc(senderId).get())
                .data()?['username'] ??
            '',
        'avatar': (await firestore.collection('users').doc(senderId).get())
            .data()?['profilePhotoUrl'],
      }, SetOptions(merge: true));

      await batch.commit();
      log('Media message sent successfully');
    } catch (e) {
      log('Error sending media message: $e');
      rethrow;
    }
  }

  /// Delete a media file from Firebase Storage
  Future<void> deleteChatMedia(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
      log('Chat media deleted successfully');
    } catch (e) {
      log('Error deleting chat media: $e');
      // Don't rethrow - this is not critical
    }
  }

  /// Get MIME type for message type
  String _getMimeType(MessageType type) {
    switch (type) {
      case MessageType.image:
        return 'image/jpeg';
      case MessageType.video:
        return 'video/mp4';
      case MessageType.file:
        return 'application/octet-stream';
      case MessageType.text:
      default:
        return 'text/plain';
    }
  }
}
