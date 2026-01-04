import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/friend_request_model.dart';
import 'package:chat_link_app/data/repositories/friend_request_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/controllers/friend_request_controller.dart';
import 'package:chat_link_app/logic/bindings/people_binding.dart';

class IncomingRequestsScreen extends StatefulWidget {
  const IncomingRequestsScreen({Key? key}) : super(key: key);

  @override
  State<IncomingRequestsScreen> createState() => _IncomingRequestsScreenState();
}

class _IncomingRequestsScreenState extends State<IncomingRequestsScreen> {
  late final FriendRequestController _controller;
  late final _repo = Get.find<FriendRequestRepository>();
  List<FriendRequestModel> _requests = [];

  @override
  void initState() {
    super.initState();
    PeopleBinding().dependencies();
    _controller = Get.find<FriendRequestController>();

    final currentUserId = Get.find<AuthRepository>().currentUser?.uid ?? '';
    if (currentUserId.isNotEmpty) {
      _repo.getIncomingRequestsStream(currentUserId).listen((list) {
        setState(() => _requests = list);
      });
    }
  }

  Future<void> _accept(String senderId) async {
    try {
      final chatRoom = await _controller.acceptRequest(senderId);
      Get.snackbar(
        'Success',
        'Friend added',
        snackPosition: SnackPosition.BOTTOM,
      );
      // Optionally navigate to chat room screen if you have one
      // if (chatRoom != null) Get.toNamed('/chat', arguments: chatRoom.id);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to accept: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _reject(String senderId) async {
    try {
      await _controller.rejectRequest(senderId);
      Get.snackbar(
        'Success',
        'Request rejected',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to reject: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incoming Requests')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: _requests.isEmpty
            ? const Center(child: Text('No incoming requests'))
            : ListView.builder(
                itemCount: _requests.length,
                itemBuilder: (context, index) {
                  final r = _requests[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: r.senderAvatar != null
                          ? NetworkImage(r.senderAvatar!)
                          : null,
                      child: r.senderAvatar == null
                          ? Text(
                              r.senderName.isNotEmpty
                                  ? r.senderName[0]
                                  : r.senderUsername[0],
                            )
                          : null,
                    ),
                    title: Text(r.senderName),
                    subtitle: Text('@${r.senderUsername}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _reject(r.senderId),
                          child: const Text('Reject'),
                        ),
                        ElevatedButton(
                          onPressed: () => _accept(r.senderId),
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
