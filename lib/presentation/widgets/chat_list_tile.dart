// import 'package:flutter/material.dart';
// import 'package:chat_link_app/data/models/chat_room_model.dart';
// import 'package:chat_link_app/data/repositories/chat_repository.dart';
// import 'package:chat_link_app/data/services/service_locator.dart';

// class ChatListTile extends StatelessWidget {
//   final ChatRoomModel chat;
//   final String currentUserId;
//   final VoidCallback onTap;

//   const ChatListTile({
//     super.key,
//     required this.chat,
//     required this.currentUserId,
//     required this.onTap,
//   });

//   String _getOtherUsername() {
//     try {
//       final otherUserId = chat.participants.firstWhere(
//         (id) => id != currentUserId,
//         orElse: () => 'Unknown',
//       );
//       return chat.participantsName?[otherUserId] ?? 'Unknown User';
//     } catch (_) {
//       return 'Unknown User';
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final otherUsername = _getOtherUsername();
//     final theme = Theme.of(context);

//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(18),
//       splashColor: theme.colorScheme.primary.withOpacity(0.08),
//       highlightColor: Colors.transparent,
//       child: Container(
//         margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(18),
//           color: theme.cardColor,
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.05),
//               blurRadius: 14,
//               offset: const Offset(0, 6),
//             ),
//           ],
//         ),
//         child: Row(
//           children: [
//             // 🌈 Avatar
//             Container(
//               width: 56,
//               height: 56,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 gradient: LinearGradient(
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                   colors: [
//                     theme.colorScheme.primary,
//                     theme.colorScheme.secondary,
//                   ],
//                 ),
//                 boxShadow: [
//                   BoxShadow(
//                     color: theme.colorScheme.primary.withOpacity(0.4),
//                     blurRadius: 10,
//                     offset: const Offset(0, 4),
//                   ),
//                 ],
//               ),
//               child: Center(
//                 child: Text(
//                   otherUsername.isNotEmpty
//                       ? otherUsername[0].toUpperCase()
//                       : '?',
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 22,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),

//             const SizedBox(width: 14),

//             // 💬 Chat info
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     otherUsername,
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                     style: theme.textTheme.titleMedium?.copyWith(
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                   const SizedBox(height: 6),
//                   Text(
//                     chat.lastMessage ?? 'No messages yet',
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                     style: theme.textTheme.bodySmall?.copyWith(
//                       color: Colors.grey[600],
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             const SizedBox(width: 10),

//             // 🔔 Unread badge
//             StreamBuilder<int>(
//               stream: getIt<ChatRepository>().getUnreadCount(
//                 chat.id,
//                 currentUserId,
//               ),
//               builder: (context, snapshot) {
//                 final unreadCount = snapshot.data ?? 0;
//                 if (unreadCount == 0) return const SizedBox.shrink();

//                 return AnimatedContainer(
//                   duration: const Duration(milliseconds: 250),
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 10,
//                     vertical: 6,
//                   ),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       colors: [
//                         theme.colorScheme.primary,
//                         theme.colorScheme.secondary,
//                       ],
//                     ),
//                     borderRadius: BorderRadius.circular(20),
//                   ),
//                   child: Text(
//                     unreadCount > 99 ? '99+' : unreadCount.toString(),
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }






import 'package:flutter/material.dart';
import 'package:chat_link_app/data/models/chat_room_model.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/services/service_locator.dart';

class ChatListTile extends StatelessWidget {
  final ChatRoomModel chat;
  final String currentUserId;
  final VoidCallback onTap;

  const ChatListTile({
    super.key,
    required this.chat,
    required this.currentUserId,
    required this.onTap,
  });

  String _getOtherUsername() {
    try {
      final otherUserId = chat.participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => 'Unknown',
      );
      return chat.participantsName?[otherUserId] ?? 'Unknown User';
    } catch (_) {
      return 'Unknown User';
    }
  }

  @override
  Widget build(BuildContext context) {
    final otherUsername = _getOtherUsername();
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 55,
        height: 55,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
          ),
        ),
        child: Center(
          child: Text(
            otherUsername.isNotEmpty ? otherUsername[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      title: Text(
        otherUsername,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      subtitle: Text(
        chat.lastMessage ?? 'No messages yet',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey[600]),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text("02:11", style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 5),
          StreamBuilder<int>(
            stream: getIt<ChatRepository>().getUnreadCount(chat.id, currentUserId),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              if (unreadCount == 0) return const SizedBox(height: 20);
              return Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Color(0xFFFFC107), shape: BoxShape.circle),
                child: Text(
                  unreadCount.toString(),
                  style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}