# GetX Dependency Injection Setup Guide

## Step 1: Add GetX to pubspec.yaml

Open `pubspec.yaml` and add GetX to your dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Existing dependencies...
  firebase_core: ^2.x.x
  cloud_firestore: ^4.x.x
  firebase_auth: ^4.x.x
  
  # Add GetX for state management and dependency injection
  get: ^4.6.5
  
  # Keep existing packages
  flutter_bloc: ^8.x.x
  bloc: ^8.x.x
  get_it: ^7.x.x
```

Then run:
```bash
flutter pub get
```

## Step 2: File Structure

Your project should have this structure for contacts feature:

```
lib/
├── data/
│   ├── models/
│   │   ├── contact_model.dart          ✅ Created
│   │   └── ...
│   └── repositories/
│       ├── contacts_firestore_repository.dart  ✅ Created
│       └── ...
├── logic/
│   ├── bindings/
│   │   ├── add_contacts_binding.dart    ✅ Created
│   │   ├── core_binding.dart            (if needed)
│   │   └── getx_guide.dart              📖 Reference
│   ├── controllers/
│   │   ├── contacts_controller.dart     ✅ Created (replaces cubit)
│   │   └── ...
│   ├── cubits/
│   │   └── ... (existing BLoC code)
│   └── ...
├── presentation/
│   ├── screens/
│   │   ├── contacts/
│   │   │   └── add_contact_screen.dart  ✅ Updated
│   │   └── ...
│   └── ...
├── data/
│   └── services/
│       └── service_locator.dart         ✅ Updated
└── main.dart                             ✅ Updated
```

## Step 3: Updated main.dart

Your `main.dart` now has GetX initialization:

```dart
import 'package:get/get.dart';

void main() async {
  await setupServiceLocator(); // Keep existing GetIt setup
  _initializeGetX();           // Add GetX initialization
  runApp(const MyApp());
}

/// Initialize GetX dependency injection
void _initializeGetX() {
  // Register repositories globally as permanent singletons
  Get.put<AuthRepository>(AuthRepository(), permanent: true);
  Get.put<ChatRepository>(ChatRepository(), permanent: true);
  Get.put<ProfileRepository>(ProfileRepository(), permanent: true);
  Get.put<ContactsFirestoreRepository>(
    ContactsFirestoreRepository(),
    permanent: true,
  );
}
```

**Key Points:**
- `permanent: true` means repositories stay in memory even after screens close
- Called AFTER `setupServiceLocator()` so Firebase is initialized
- This runs once at app startup

## Step 4: Bindings for Screens

When you navigate to a screen that needs GetX dependencies, initialize the binding:

### In AddContactScreen

```dart
class _AddContactScreenState extends State<AddContactScreen> {
  late final ContactsController _contactsController;
  late final ProfileRepository _profileRepo;
  late final AuthRepository _authRepo;

  @override
  void initState() {
    super.initState();
    
    // Step 1: Register dependencies for this screen
    AddContactsBinding().dependencies();

    // Step 2: Get the instances from GetX
    _contactsController = Get.find<ContactsController>();
    _profileRepo = Get.find<ProfileRepository>();
    _authRepo = Get.find<AuthRepository>();

    // Step 3: Initialize controller
    final currentUserId = _authRepo.currentUser?.uid ?? '';
    if (_contactsController.currentUserId.isEmpty) {
      _contactsController.initializeUser(currentUserId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    // GetX instances persist (permanent), so don't close them
    super.dispose();
  }
}
```

## Step 5: The Binding Class

**File:** `lib/logic/bindings/add_contacts_binding.dart`

```dart
import 'package:get/get.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/logic/controllers/contacts_controller.dart';

class AddContactsBinding extends Bindings {
  @override
  void dependencies() {
    // Register repositories (get existing global instances)
    Get.lazyPut<ContactsFirestoreRepository>(
      () => Get.find<ContactsFirestoreRepository>(),
      tag: 'contacts_feature',
    );
    Get.lazyPut<ProfileRepository>(
      () => Get.find<ProfileRepository>(),
      tag: 'profile_feature',
    );

    // Register controller with dependencies injected
    Get.lazyPut<ContactsController>(
      () => ContactsController(
        contactsRepository: Get.find<ContactsFirestoreRepository>(
          tag: 'contacts_feature',
        ),
      ),
    );
  }
}
```

## Step 6: The Controller

**File:** `lib/logic/controllers/contacts_controller.dart`

```dart
import 'dart:async';
import 'package:get/get.dart';
import 'package:chat_link_app/data/models/contact_model.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';

enum ContactsStatus { initial, loading, loaded, error }

class ContactsController extends GetxController {
  // Reactive variables (Obx widgets update when these change)
  final RxList<ContactModel> contacts = <ContactModel>[].obs;
  final Rx<ContactsStatus> status = ContactsStatus.initial.obs;
  final RxString errorMsg = ''.obs;

  // Non-reactive
  late String currentUserId;
  final ContactsFirestoreRepository _repo;
  StreamSubscription? _subscription;

  ContactsController({required ContactsFirestoreRepository contactsRepository})
      : _repo = contactsRepository;

  @override
  void onInit() {
    super.onInit();
    // Called when controller is created
    ever(status, (_) {
      // React to status changes if needed
    });
  }

  /// Initialize with user ID and load contacts
  void initializeUser(String userId) {
    currentUserId = userId;
    loadContacts();
  }

  /// Load contacts stream
  void loadContacts() {
    status.value = ContactsStatus.loading;
    _subscription?.cancel();

    _subscription = _repo.getContactsStream(currentUserId).listen(
      (contactsList) {
        contacts.assignAll(contactsList);
        status.value = ContactsStatus.loaded;
        errorMsg.value = '';
      },
      onError: (e) {
        status.value = ContactsStatus.error;
        errorMsg.value = e.toString();
      },
    );
  }

  /// Add a user as a contact
  Future<void> addContactFromUser({required UserModel otherUser}) async {
    try {
      await _repo.addContactFromUser(
        ownerId: currentUserId,
        otherUser: otherUser,
      );
      // Reload contacts to reflect the new addition
      loadContacts();
    } catch (e) {
      errorMsg.value = e.toString();
      Get.snackbar('Error', 'Failed to add contact: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  /// Clean up resources
  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
```

## Step 7: Using Reactive UI (Obx)

In your screen's build method:

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: Column(
      children: [
        // Show loading spinner reactively
        Obx(() {
          if (_contactsController.status.value == ContactsStatus.loading) {
            return const CircularProgressIndicator();
          }
          return const SizedBox();
        }),

        // Show contacts list reactively
        Expanded(
          child: Obx(() {
            if (_contactsController.contacts.isEmpty) {
              return const Center(child: Text('No contacts'));
            }
            return ListView.builder(
              itemCount: _contactsController.contacts.length,
              itemBuilder: (_, i) {
                final contact = _contactsController.contacts[i];
                return ListTile(
                  title: Text(contact.name),
                  subtitle: Text(contact.username),
                );
              },
            );
          }),
        ),

        // Show error reactively
        Obx(() {
          if (_contactsController.errorMsg.isNotEmpty) {
            return Text(
              'Error: ${_contactsController.errorMsg.value}',
              style: const TextStyle(color: Colors.red),
            );
          }
          return const SizedBox();
        }),
      ],
    ),
  );
}
```

## Key Differences: GetIt vs GetX

| Feature | GetIt | GetX |
|---------|-------|------|
| **Setup** | Manual in main | Bindings |
| **Reactive** | No (use streams) | Yes (Rx + Obx) |
| **State management** | External (BLoC) | Built-in (controller) |
| **Lifecycle** | Manual cleanup | Auto in onClose() |
| **UI updates** | StreamBuilder | Obx() widget |

## Common Issues & Solutions

### Issue 1: "get' is not a library for this URI"
**Cause:** GetX not installed
**Solution:** Run `flutter pub get` after adding GetX to pubspec.yaml

### Issue 2: "Instance of ContactsController is not registered"
**Cause:** Forgot to call binding().dependencies()
**Solution:** Add `AddContactsBinding().dependencies();` in initState()

### Issue 3: Values not updating in UI
**Cause:** Using regular variables instead of `.obs` reactive variables
**Solution:** Use `RxList`, `Rx<T>`, `RxString`, etc. for reactive values

### Issue 4: Memory leak / instance not cleaned up
**Cause:** Forgot to unsubscribe from streams
**Solution:** Unsubscribe in `onClose()` method (controller does this auto)

## Best Practices

✅ **DO:**
- Use `permanent: true` for global repositories
- Use `Get.lazyPut()` for repositories (lazy initialization)
- Use `.obs` for reactive values in controllers
- Wrap dependent widgets with `Obx()`
- Call `binding().dependencies()` before accessing instances

❌ **DON'T:**
- Mix GetIt and GetX in the same screen
- Forget to unsubscribe from streams
- Use `Get.put()` for everything (use `Get.lazyPut()` for repos)
- Access GetX instances before they're registered

## Full Example Flow

```dart
// 1. App starts
main() {
  setupServiceLocator();     // Initialize Firebase
  _initializeGetX();         // Register global repos
  runApp(const MyApp());
}

// 2. User navigates to Add Contact Screen
Navigator.push(...AddContactScreen());

// 3. Screen initializes
initState() {
  AddContactsBinding().dependencies();  // Register controller
  controller = Get.find<ContactsController>();
}

// 4. Controller loads data
controller.initializeUser(uid);
controller.loadContacts();

// 5. UI rebuilds reactively
Obx(() => ListView(...controller.contacts))
```

## Next Steps

1. ✅ Install GetX: `flutter pub get`
2. ✅ Update `main.dart` with GetX initialization
3. ✅ Review [lib/logic/controllers/contacts_controller.dart](lib/logic/controllers/contacts_controller.dart)
4. ✅ Review [lib/logic/bindings/add_contacts_binding.dart](lib/logic/bindings/add_contacts_binding.dart)
5. ✅ Review [lib/presentation/screens/contacts/add_contact_screen.dart](lib/presentation/screens/contacts/add_contact_screen.dart)
6. 🧪 Test the app: `flutter run`

## Reference Links

- [GetX Documentation](https://github.com/jonataslaw/getx/wiki)
- [GetX Dependency Injection](https://github.com/jonataslaw/getx/wiki/GetX_best_practices)
- [GetX Bindings](https://github.com/jonataslaw/getx/wiki/Bindings)
- [Reactive Programming with GetX](https://github.com/jonataslaw/getx/wiki/GetX_reactive_programming)
