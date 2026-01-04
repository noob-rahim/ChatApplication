╔════════════════════════════════════════════════════════════════════════════════╗
║                    FLUTTER CHAT APP: USER & CONTACT FLOW                      ║
║                         (Beginner-Friendly Explanation)                        ║
╚════════════════════════════════════════════════════════════════════════════════╝

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📱 PART 1: HOW USERS ARE STORED
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

WHERE: Firebase Firestore (Google's database in the cloud)

COLLECTION: "users"

STRUCTURE IN FIRESTORE:
┌─────────────────────────────────────────────────────────────────────┐
│ Firestore Database                                                  │
│                                                                     │
│ users/                          ← Collection name                  │
│   ├── user123/                  ← Document (using Firebase Auth UID)
│   │   ├── uid: "user123"                                           │
│   │   ├── username: "john_doe"                                     │
│   │   ├── fullName: "John Doe"                                     │
│   │   ├── email: "john@example.com"                                │
│   │   ├── phoneNumber: "1234567890"                                │
│   │   ├── bio: "Flutter developer"                                 │
│   │   ├── profilePhotoUrl: "https://..."                           │
│   │   ├── isOnline: true                                           │
│   │   ├── lastSeen: timestamp                                      │
│   │   ├── createdAt: timestamp                                     │
│   │   └── blockedUsers: ["user456"]                                │
│   │                                                                 │
│   └── user456/                  ← Another user                     │
│       ├── uid: "user456"                                           │
│       ├── username: "jane_smith"                                   │
│       └── ... (same fields as above)                               │
└─────────────────────────────────────────────────────────────────────┘

CODE FILE: lib/data/models/user_model.dart

class UserModel {
  final String uid;           // User's unique ID from Firebase Auth
  final String username;      // @username
  final String fullName;      // Display name
  final String email;         // Email address
  final String phoneNumber;   // Phone
  final String? bio;          // Optional bio
  final String? profilePhotoUrl;  // Optional profile picture
  final bool isOnline;        // Is user currently online?
  final Timestamp lastSeen;   // When was user last active?
  final Timestamp createdAt;  // When did user join?
  final String? fcmToken;     // For push notifications
  final List<String> blockedUsers;  // List of blocked user IDs
}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📇 PART 2: HOW CONTACTS/FRIENDS ARE STORED
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

WHERE: Firebase Firestore (same as users, but in a subcollection)

STRUCTURE IN FIRESTORE:
┌─────────────────────────────────────────────────────────────────────┐
│ Firestore Database                                                  │
│                                                                     │
│ users/                                ← Users collection            │
│   ├── user123/                        ← A specific user             │
│   │   ├── uid: "user123"                                           │
│   │   ├── username: "john_doe"                                     │
│   │   ├── fullName: "John Doe"                                     │
│   │   │   ...other user fields...                                  │
│   │   │                                                             │
│   │   └── contacts/                   ← Subcollection inside user! │
│   │       ├── user456/                ← Contact #1                 │
│   │       │   ├── name: "Jane Smith"                               │
│   │       │   ├── username: "jane_smith"                           │
│   │       │   ├── avatar: "https://..."                            │
│   │       │   ├── lastMessage: "Hey!"                              │
│   │       │   ├── lastMessageTime: timestamp                       │
│   │       │   └── unreadCount: 2                                   │
│   │       │                                                         │
│   │       └── user789/                ← Contact #2                 │
│   │           ├── name: "Bob Johnson"                              │
│   │           ├── username: "bob_j"                                │
│   │           └── ... (same fields)                                │
│   │                                                                 │
│   └── user456/                        ← Another user (Jane)        │
│       ├── uid: "user456"                                           │
│       ├── username: "jane_smith"                                   │
│       └── contacts/                   ← HER contacts               │
│           ├── user123/                ← She added John too         │
│           └── ... (john's info)                                    │
└─────────────────────────────────────────────────────────────────────┘

✅ KEY INSIGHT:
→ Each user has their own list of contacts
→ user123's contacts list is: users/user123/contacts/
→ user456's contacts list is: users/user456/contacts/
→ They are SEPARATE (one-way relationship, but people usually add each other)

CODE FILE: lib/data/models/contact_model.dart

class ContactModel {
  final String uid;           // Contact's UID (doc ID)
  final String name;          // Contact's full name
  final String username;      // Contact's username
  final String? avatar;       // Contact's profile picture
  final String? lastMessage;  // Last message from this contact
  final Timestamp? lastMessageTime;  // When was last message sent?
  final int unreadCount;      // How many unread messages from them?
}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔗 PART 3: FULL FLOW - ADDING A CONTACT
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

SCENARIO: John (user123) wants to add Jane (user456) as a contact

STEP-BY-STEP FLOW:

┌──────────────────────────────────────────────────────────────────────┐
│ STEP 1: USER TAPS "ADD CONTACT" BUTTON                              │
└──────────────────────────────────────────────────────────────────────┘

FILE: lib/presentation/screens/contacts/add_contact_screen.dart

  Future<void> _addContact(UserModel user) async {
    // 'user' is the UserModel object of Jane (user456)
    
    try {
      // Call the controller to add Jane as a contact
      await _contactsController.addContactFromUser(otherUser: user);
      
      Get.snackbar(
        'Success',
        'Contact added successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      
      // Remove Jane from search results
      setState(() => _results.removeWhere((u) => u.uid == user.uid));
    } catch (e) {
      // Show error if adding failed
      Get.snackbar(
        'Error',
        'Failed to add contact: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

┌──────────────────────────────────────────────────────────────────────┐
│ STEP 2: CONTROLLER RECEIVES THE REQUEST                             │
└──────────────────────────────────────────────────────────────────────┘

FILE: lib/logic/controllers/contacts_controller.dart

  /// Add a user as a contact
  Future<void> addContactFromUser({required UserModel otherUser}) async {
    try {
      // Call the repository to actually save to Firestore
      await _contactsRepository.addContactFromUser(
        ownerId: currentUserId,  // John's ID (user123)
        otherUser: otherUser,    // Jane's info (user456)
      );
      
      // Reload the contacts list so we see the new contact
      loadContacts();
      
    } catch (e) {
      // Show error message
      error.value = e.toString();
      Get.snackbar(
        'Error',
        'Failed to add contact: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

┌──────────────────────────────────────────────────────────────────────┐
│ STEP 3: REPOSITORY SAVES TO FIRESTORE                               │
└──────────────────────────────────────────────────────────────────────┘

FILE: lib/data/repositories/contacts_firestore_repository.dart

  Future<void> addContactFromUser({
    required String ownerId,           // John's ID: "user123"
    required UserModel otherUser,      // Jane's data
  }) async {
    
    // Security check: don't allow adding yourself
    if (ownerId == otherUser.uid) {
      throw Exception("Cannot add yourself as contact");
    }

    // Get reference to: users/user123/contacts/user456
    final docRef = contactDocRef(ownerId, otherUser.uid);
    
    // Check if contact already exists (prevent duplicates)
    final exists = await docRef.get();
    if (exists.exists) return; // Already a contact, don't add again

    // ✅ SAVE TO FIRESTORE
    await docRef.set({
      'name': otherUser.fullName,          // Jane's full name
      'username': otherUser.username,      // jane_smith
      'avatar': otherUser.profilePhotoUrl, // Jane's profile pic
      'lastMessage': null,                 // No messages yet
      'lastMessageTime': null,             // No messages yet
      'unreadCount': 0,                    // No unread messages
    });
  }

┌──────────────────────────────────────────────────────────────────────┐
│ FIRESTORE DATABASE AFTER ADD (VISUAL)                               │
└──────────────────────────────────────────────────────────────────────┘

BEFORE:
  users/
    user123/
      uid: "user123"
      username: "john_doe"
      fullName: "John Doe"
      contacts/
        (empty - no contacts yet)

AFTER (when John adds Jane):
  users/
    user123/
      uid: "user123"
      username: "john_doe"
      fullName: "John Doe"
      contacts/
        user456/                ← NEW DOCUMENT CREATED HERE!
          name: "Jane Smith"
          username: "jane_smith"
          avatar: "https://..."
          lastMessage: null
          lastMessageTime: null
          unreadCount: 0

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔍 PART 4: TECHNICAL BREAKDOWN (FOR BEGINNERS)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUESTION: What files talk to each other?

ANSWER:

1️⃣ SCREEN (UI Layer)
   File: add_contact_screen.dart
   Job: Shows the UI, handles button clicks
   Action: When user clicks "Add", it calls: _contactsController.addContactFromUser()

2️⃣ CONTROLLER (Logic Layer)
   File: contacts_controller.dart
   Job: Decides what to do (business logic)
   Action: When adding contact, it calls: _contactsRepository.addContactFromUser()

3️⃣ REPOSITORY (Data Layer)
   File: contacts_firestore_repository.dart
   Job: Talks to Firestore, saves/loads data
   Action: When adding contact, it calls: docRef.set(data)

4️⃣ FIRESTORE (Database Layer)
   Location: Google Cloud
   Job: Stores data permanently
   Action: Saves the contact document

FLOW DIAGRAM:

  Screen        Controller      Repository      Firestore
  ┌────┐         ┌────────┐     ┌──────────┐   ┌─────────┐
  │Add ├────────▶│Add     ├────▶│Add       ├──▶│Save to  │
  │Contact       │Contact │     │Contact   │   │Cloud    │
  └────┘         └────────┘     └──────────┘   └─────────┘
   UI             Business         Data         Database
                  Logic           Access

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ PART 5: WHAT'S WORKING?
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

✓ User search is working (ProfileRepository.searchUsers())
✓ Contact is being saved to Firestore (ContactsFirestoreRepository.addContactFromUser())
✓ Contacts can be loaded/viewed (ContactsFirestoreRepository.getContactsStream())
✓ Duplicate prevention works (checks if contact exists before adding)
✓ Error handling is implemented (try-catch blocks)
✓ GetX state management is set up correctly (GetxController + Obx)
✓ Binding registration is correct (AddContactsBinding)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
⚠️ PART 6: POTENTIAL ISSUES & GAPS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

ISSUE 1: ONE-WAY FRIENDSHIP
━━━━━━━━━━━━━━━━━━━━━━━━━━

CURRENT BEHAVIOR:
  When John adds Jane:
  ✓ users/user123/contacts/user456 is created (John sees Jane)
  ✗ users/user456/contacts/user123 is NOT created (Jane doesn't see John)

  Result: Unbalanced friendship! John can see Jane, but Jane can't see John.

BEST PRACTICE SOLUTION:
  When John adds Jane, ALSO add John to Jane's contacts:
  
  // In ContactsFirestoreRepository.addContactFromUser()
  
  // Add Jane to John's contacts
  await docRef.set({...});
  
  // ✅ ALSO add John to Jane's contacts (MISSING!)
  final janeContactRef = contactDocRef(otherUser.uid, ownerId);
  await janeContactRef.set({
    'name': ownerName,      // Need to pass owner's name!
    'username': ownerUsername,
    'avatar': ownerProfilePicUrl,
    'lastMessage': null,
    'lastMessageTime': null,
    'unreadCount': 0,
  });


ISSUE 2: MISSING USER DATA WHEN ADDING BIDIRECTIONAL
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

CURRENT:
  Function only receives otherUser, not the owner's data

SOLUTION:
  Pass owner's UserModel or data as well:
  
  Future<void> addContactFromUser({
    required String ownerId,
    required UserModel ownerData,     // ← ADD THIS
    required UserModel otherUser,
  }) async {
    // Now we have both users' data!
  }


ISSUE 3: CONTACTS NOT SHOWING IN UI IMMEDIATELY
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

CURRENT:
  After adding contact, it waits for Firestore stream
  
POTENTIAL FIX:
  ✓ Already calling loadContacts() after adding
  ✓ Should work if stream is set up correctly


ISSUE 4: No Validation
━━━━━━━━━━━━━━

Currently missing:
  ✗ Check if user being added still exists
  ✗ Check if user is blocked
  ✗ Permission checks
  
RECOMMENDED:
  Add these checks before saving to Firestore


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔧 PART 7: EXACT CODE FIXES NEEDED
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

FIX #1: Make Friendship Bidirectional
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

FILE: lib/data/repositories/contacts_firestore_repository.dart

CURRENT CODE (incomplete):

  Future<void> addContactFromUser({
    required String ownerId,
    required UserModel otherUser,
  }) async {
    if (ownerId == otherUser.uid) {
      throw Exception("Cannot add yourself as contact");
    }

    final docRef = contactDocRef(ownerId, otherUser.uid);
    final exists = await docRef.get();
    if (exists.exists) return;

    await docRef.set({
      'name': otherUser.fullName,
      'username': otherUser.username,
      'avatar': otherUser.profilePhotoUrl,
      'lastMessage': null,
      'lastMessageTime': null,
      'unreadCount': 0,
    });
    // ❌ MISSING: Adding reverse friendship!
  }


FIXED CODE (complete):

  Future<void> addContactFromUser({
    required String ownerId,
    required UserModel ownerData,     // ← ADD THIS
    required UserModel otherUser,
  }) async {
    if (ownerId == otherUser.uid) {
      throw Exception("Cannot add yourself as contact");
    }

    // Step 1: Add otherUser to ownerId's contacts
    final docRef1 = contactDocRef(ownerId, otherUser.uid);
    final exists = await docRef1.get();
    if (exists.exists) return; // Already added

    await docRef1.set({
      'name': otherUser.fullName,
      'username': otherUser.username,
      'avatar': otherUser.profilePhotoUrl,
      'lastMessage': null,
      'lastMessageTime': null,
      'unreadCount': 0,
    });

    // Step 2: ALSO add ownerId to otherUser's contacts (bidirectional)
    final docRef2 = contactDocRef(otherUser.uid, ownerId);
    final alreadyAdded = await docRef2.get();
    if (!alreadyAdded.exists) {
      // Only add if not already there
      await docRef2.set({
        'name': ownerData.fullName,
        'username': ownerData.username,
        'avatar': ownerData.profilePhotoUrl,
        'lastMessage': null,
        'lastMessageTime': null,
        'unreadCount': 0,
      });
    }
  }


CHANGES REQUIRED IN CONTROLLER:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

FILE: lib/logic/controllers/contacts_controller.dart

CURRENT CODE:

  Future<void> addContactFromUser({required UserModel otherUser}) async {
    try {
      await _contactsRepository.addContactFromUser(
        ownerId: currentUserId,
        otherUser: otherUser,
      );
      // ...
    }
  }


FIXED CODE:

  Future<void> addContactFromUser({
    required UserModel otherUser,
    required UserModel? currentUserData,  // ← ADD THIS
  }) async {
    try {
      await _contactsRepository.addContactFromUser(
        ownerId: currentUserId,
        ownerData: currentUserData ?? UserModel(...),  // ← ADD THIS
        otherUser: otherUser,
      );
      // ...
    }
  }


CHANGES IN SCREEN:
━━━━━━━━━━━━━━━━━

FILE: lib/presentation/screens/contacts/add_contact_screen.dart

CURRENT CODE:

  Future<void> _addContact(UserModel user) async {
    try {
      await _contactsController.addContactFromUser(otherUser: user);
      // ...
    }
  }


FIXED CODE:

  Future<void> _addContact(UserModel user) async {
    try {
      // Get current user's data
      final currentUserData = await _profileRepo.getUserProfile(
        _authRepo.currentUser?.uid ?? '',
      );
      
      await _contactsController.addContactFromUser(
        otherUser: user,
        currentUserData: currentUserData,  // ← ADD THIS
      );
      // ...
    }
  }


FIX #2: Add Better Error Handling
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

ADD TO: lib/data/repositories/contacts_firestore_repository.dart

  Future<void> addContactFromUser({
    required String ownerId,
    required UserModel ownerData,
    required UserModel otherUser,
  }) async {
    // Validation checks
    if (ownerId.isEmpty) {
      throw Exception("Owner ID is empty");
    }
    
    if (ownerId == otherUser.uid) {
      throw Exception("Cannot add yourself as contact");
    }
    
    // Check if user is blocked
    if (ownerData.blockedUsers.contains(otherUser.uid)) {
      throw Exception("You cannot add a blocked user");
    }

    try {
      // ... rest of code
    } catch (e) {
      throw Exception("Failed to add contact: ${e.toString()}");
    }
  }


━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📋 PART 8: SUMMARY TABLE
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

┌──────────────────┬──────────────────┬──────────────────┬─────────────────┐
│ Component        │ File             │ Job              │ Status          │
├──────────────────┼──────────────────┼──────────────────┼─────────────────┤
│ UserModel        │ user_model.dart  │ Define user data │ ✓ Complete      │
│ ContactModel     │ contact_model.   │ Define contact   │ ✓ Complete      │
│                  │ dart             │ data             │                 │
│ Firestore Auth   │ auth_repository  │ Login/Signup     │ ✓ Complete      │
│ User Profile     │ profile_repo.    │ Get user by ID   │ ✓ Complete      │
│                  │ dart             │                  │                 │
│ Contact Add      │ contacts_        │ Save contact to  │ ⚠️ One-way      │
│                  │ firestore_repo.  │ Firestore        │ (not bidirectional)
│                  │ dart             │                  │                 │
│ Contact List     │ contacts_        │ Load contacts    │ ✓ Complete      │
│                  │ firestore_repo.  │ stream           │                 │
│                  │ dart             │                  │                 │
│ Add UI          │ add_contact_     │ Search & Add UI  │ ✓ Complete      │
│                  │ screen.dart      │                  │                 │
│ Controller      │ contacts_        │ Manage add flow  │ ⚠️ Missing owner │
│                  │ controller.dart  │                  │ data param      │
│ Binding         │ add_contacts_    │ Register deps    │ ✓ Complete      │
│                  │ binding.dart     │                  │                 │
└──────────────────┴──────────────────┴──────────────────┴─────────────────┘

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🎯 QUICK REFERENCE: FILE LOCATIONS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

User Storage:
  - UserModel: lib/data/models/user_model.dart
  - AuthRepository: lib/data/repositories/auth_repository.dart

Contact Storage:
  - ContactModel: lib/data/models/contact_model.dart
  - ContactsFirestoreRepository: lib/data/repositories/contacts_firestore_repository.dart

Adding Contacts:
  - Screen: lib/presentation/screens/contacts/add_contact_screen.dart
  - Controller: lib/logic/controllers/contacts_controller.dart
  - Repository: lib/data/repositories/contacts_firestore_repository.dart

Dependency Setup:
  - Binding: lib/logic/bindings/add_contacts_binding.dart

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
