// import 'package:flutter/material.dart';
// import 'package:chat_link_app/data/repositories/auth_repository.dart';
// import 'package:chat_link_app/data/repositories/chat_repository.dart';
// import 'package:chat_link_app/data/repositories/contact_repository.dart';
// import 'package:chat_link_app/data/services/service_locator.dart';
// import 'package:chat_link_app/logic/cubits/auth/auth_cubit.dart';
// import 'package:chat_link_app/presentation/chat/chat_message_screen.dart';
// import 'package:chat_link_app/presentation/screens/auth/login_screen.dart';
// import 'package:chat_link_app/presentation/screens/profile/profile_screen.dart';
// import 'package:chat_link_app/presentation/widgets/chat_list_tile.dart';
// import 'package:chat_link_app/router/app_router.dart';
// import 'package:chat_link_app/presentation/screens/people/people_screen.dart';
// import 'package:chat_link_app/presentation/screens/people/incoming_requests_screen.dart';

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> {
//   late final ContactRepository _contactRepository;
//   late final ChatRepository _chatRepository;
//   late final String _currentUserId;

//   @override
//   void initState() {
//     _contactRepository = getIt<ContactRepository>();
//     _chatRepository = getIt<ChatRepository>();
//     _currentUserId = getIt<AuthRepository>().currentUser?.uid ?? "";

//     super.initState();
//   }

//   void _showContactsList(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//       ),
//       builder: (context) {
//         return Container(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             children: [
//               // Handle bar
//               Container(
//                 width: 40,
//                 height: 4,
//                 margin: const EdgeInsets.only(bottom: 16),
//                 decoration: BoxDecoration(
//                   color: Colors.grey[300],
//                   borderRadius: BorderRadius.circular(2),
//                 ),
//               ),
//               const Text(
//                 "Contacts",
//                 style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 16),
//               Expanded(
//                 child: FutureBuilder<List<Map<String, dynamic>>>(
//                   future: _contactRepository.getRegisteredContacts(),
//                   builder: (context, snapshot) {
//                     if (snapshot.hasError) {
//                       return Center(child: Text("Error: ${snapshot.error}"));
//                     }
//                     if (!snapshot.hasData) {
//                       return const Center(child: CircularProgressIndicator());
//                     }
//                     final contacts = snapshot.data!;
//                     if (contacts.isEmpty) {
//                       return const Center(child: Text("No contacts found"));
//                     }
//                     return ListView.builder(
//                       itemCount: contacts.length,
//                       itemBuilder: (context, index) {
//                         final contact = contacts[index];
//                         return ListTile(
//                           leading: CircleAvatar(
//                             backgroundColor: Theme.of(
//                               context,
//                             ).primaryColor.withOpacity(0.1),
//                             child: Text(contact["name"][0].toUpperCase()),
//                           ),
//                           title: Text(contact["name"]),
//                           onTap: () {
//                             getIt<AppRouter>().push(
//                               ChatMessageScreen(
//                                 receiverId: contact['id'],
//                                 receiverName: contact['name'],
//                               ),
//                             );
//                           },
//                         );
//                       },
//                     );
//                   },
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Messages"),
//         actions: [
//           InkWell(
//             onTap: () {
//               getIt<AppRouter>().push(
//                 ProfileScreen(userId: _currentUserId, isCurrentUser: true),
//               );
//             },
//             child: const Padding(
//               padding: EdgeInsets.all(8.0),
//               child: Icon(Icons.person_outline),
//             ),
//           ),
//           InkWell(
//             onTap: () {
//               getIt<AppRouter>().push(const PeopleScreen());
//             },
//             child: const Padding(
//               padding: EdgeInsets.all(8.0),
//               child: Icon(Icons.people_outline),
//             ),
//           ),
//           InkWell(
//             onTap: () {
//               getIt<AppRouter>().push(const IncomingRequestsScreen());
//             },
//             child: const Padding(
//               padding: EdgeInsets.all(8.0),
//               child: Icon(Icons.mail_outline),
//             ),
//           ),
//           PopupMenuButton(
//             itemBuilder: (BuildContext context) => [
//               PopupMenuItem(
//                 child: const Text('Logout'),
//                 onTap: () async {
//                   await getIt<AuthCubit>().signOut();
//                   if (mounted) {
//                     getIt<AppRouter>().pushAndRemoveUntil(const LoginScreen());
//                   }
//                 },
//               ),
//             ],
//           ),
//         ],
//       ),
//       body: StreamBuilder(
//         stream: _chatRepository.getChatRooms(_currentUserId),
//         builder: (context, snapshot) {
//           if (snapshot.hasError) {
//             return Center(child: Text("Error: ${snapshot.error}"));
//           }
//           if (!snapshot.hasData) {
//             return const Center(child: CircularProgressIndicator());
//           }
//           final chats = snapshot.data!;
//           if (chats.isEmpty) {
//             return const Center(child: Text("No conversations yet"));
//           }
//           return ListView.builder(
//             itemCount: chats.length,
//             itemBuilder: (context, index) {
//               final chat = chats[index];
//               return ChatListTile(
//                 chat: chat,
//                 currentUserId: _currentUserId,
//                 onTap: () {
//                   final otherUserId = chat.participants.firstWhere(
//                     (id) => id != _currentUserId,
//                   );
//                   final otherUserName =
//                       chat.participantsName?[otherUserId] ?? "Unknown";
//                   getIt<AppRouter>().push(
//                     ChatMessageScreen(
//                       receiverId: otherUserId,
//                       receiverName: otherUserName,
//                     ),
//                   );
//                 },
//               );
//             },
//           );
//         },
//       ),
//       floatingActionButton: FloatingActionButton(
//         onPressed: () => _showContactsList(context),
//         child: const Icon(Icons.add_comment_outlined),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/repositories/contact_repository.dart';
import 'package:chat_link_app/data/services/service_locator.dart';
import 'package:chat_link_app/logic/cubits/auth/auth_cubit.dart';
import 'package:chat_link_app/presentation/chat/chat_message_screen.dart';
import 'package:chat_link_app/presentation/screens/auth/login_screen.dart';
import 'package:chat_link_app/presentation/screens/profile/profile_screen.dart';
import 'package:chat_link_app/presentation/widgets/chat_list_tile.dart';
import 'package:chat_link_app/router/app_router.dart';
import 'package:chat_link_app/presentation/screens/people/people_screen.dart';
import 'package:chat_link_app/presentation/screens/people/incoming_requests_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ContactRepository _contactRepository;
  late final ChatRepository _chatRepository;
  late final String _currentUserId;
  int _selectedIndex = 0; // 0 for Home, 1 for Notifications

  @override
  void initState() {
    _contactRepository = getIt<ContactRepository>();
    _chatRepository = getIt<ChatRepository>();
    _currentUserId = getIt<AuthRepository>().currentUser?.uid ?? "";
    super.initState();
  }

  void _showContactsList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                "New Chat",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _contactRepository.getRegisteredContacts(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError)
                      return Center(child: Text("Error: ${snapshot.error}"));
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final contacts = snapshot.data!;
                    if (contacts.isEmpty)
                      return const Center(child: Text("No contacts found"));

                    return ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.1),
                            child: Text(contact["name"][0].toUpperCase()),
                          ),
                          title: Text(contact["name"]),
                          onTap: () {
                            Navigator.pop(context);
                            getIt<AppRouter>().push(
                              ChatMessageScreen(
                                receiverId: contact['id'],
                                receiverName: contact['name'],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Chat Link",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black, size: 28),
            onPressed: () {
              // Use the app-wide router to navigate for consistency
              getIt<AppRouter>().push(const PeopleScreen());
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Text('Logout'),
                onTap: () async {
                  await getIt<AuthCubit>().signOut();
                  if (mounted) {
                    getIt<AppRouter>().pushAndRemoveUntil(const LoginScreen());
                  }
                },
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // --- Upper Section: Horizontal Friends (Stories) ---
          SizedBox(
            height: 110,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              children: [
                _buildStoryAvatar(
                  "Add story",
                  Icons.add,
                  isMe: true,
                  onTap: () => _showContactsList(context),
                ),
                _buildStoryAvatar("Terry", null),
                _buildStoryAvatar("Craig", null),
                _buildStoryAvatar("Roger", null),
                _buildStoryAvatar("Nolan", null),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Chats",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // --- Middle Section: Chat Rooms List ---
          Expanded(
            child: StreamBuilder(
              stream: _chatRepository.getChatRooms(_currentUserId),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return Center(child: Text("Error: ${snapshot.error}"));
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                final chats = snapshot.data!;
                if (chats.isEmpty)
                  return const Center(child: Text("No conversations yet"));

                return ListView.builder(
                  itemCount: chats.length,
                  itemBuilder: (context, index) {
                    final chat = chats[index];
                    return ChatListTile(
                      chat: chat,
                      currentUserId: _currentUserId,
                      onTap: () {
                        final otherUserId = chat.participants.firstWhere(
                          (id) => id != _currentUserId,
                        );
                        final otherUserName =
                            chat.participantsName?[otherUserId] ?? "Unknown";
                        getIt<AppRouter>().push(
                          ChatMessageScreen(
                            receiverId: otherUserId,
                            receiverName: otherUserName,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // --- Bottom Section: Navigation ---
      bottomNavigationBar: BottomAppBar(
        elevation: 10,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Home Option
              _buildNavItem(
                Icons.home_filled,
                0,
                () => setState(() => _selectedIndex = 0),
              ),

              // People Option (Center pill button)
              GestureDetector(
                onTap: () => getIt<AppRouter>().push(const PeopleScreen()),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        "People",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Notification Option (using profile_outline as in reference or notification)
              _buildNavItem(Icons.notifications_none_outlined, 1, () {
                setState(() => _selectedIndex = 1);
                getIt<AppRouter>().push(const IncomingRequestsScreen());
              }),

              // Profile Option
              _buildNavItem(Icons.person_outline, 2, () {
                getIt<AppRouter>().push(
                  ProfileScreen(userId: _currentUserId, isCurrentUser: true),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoryAvatar(
    String name,
    IconData? icon, {
    bool isMe = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.grey[200],
              child: isMe
                  ? Icon(icon, color: Colors.black)
                  : const Icon(Icons.person, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index, VoidCallback onTap) {
    bool isSelected = _selectedIndex == index;
    return IconButton(
      onPressed: onTap,
      icon: Icon(
        icon,
        color: isSelected ? Colors.black : Colors.grey[400],
        size: 28,
      ),
    );
  }
}
