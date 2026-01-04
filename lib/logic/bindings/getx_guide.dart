/// GETX DEPENDENCY INJECTION GUIDE
/// ================================
/// This guide shows how to properly register and use GetX with Bindings
/// for a contacts/friends system in a Flutter Messenger app.
///
/// KEY CONCEPTS:
/// =============
///
/// 1. **Bindings**: Organize dependency registration for specific screens/features
/// 2. **Get.put()**: Immediately register a singleton instance
/// 3. **Get.lazyPut()**: Register but don't instantiate until first use
/// 4. **Get.find()**: Retrieve a registered instance
/// 5. **permanent: true**: Keep instance alive even after screen closes
/// 6. **Obx()**: Reactive widget that rebuilds when observed values change
///
/// BEST PRACTICES:
/// ===============
///
/// ✅ Use Bindings to organize dependencies by feature
/// ✅ Use Get.lazyPut() for repositories (lazy initialization)
/// ✅ Use Get.put() for controllers (might be needed immediately)
/// ✅ Register global repositories as permanent in main.dart
/// ✅ Use tag parameter to avoid naming conflicts: Get.find<Repo>(tag: 'name')
/// ✅ Always use GetxController as base class for controllers
/// ✅ Use .obs on reactive values (Rx<T>, RxList<T>, RxString, etc.)
/// ✅ Clean up resources in onClose() method
///
/// ❌ Avoid using GetIt and GetX together (choose one)
/// ❌ Don't use Get.put() for everything (use Get.lazyPut() for repos)
/// ❌ Don't forget to unsubscribe from streams in onClose()
/// ❌ Don't access GetX instances before they're registered
///

import 'package:get/get.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/logic/controllers/contacts_controller.dart';

/// ==============================================================================
/// EXAMPLE 1: CORE BINDING (for global/permanent repositories)
/// ==============================================================================
/// Register repositories that are needed app-wide.
/// Call this from main() BEFORE creating GetX instances.
///
class CoreBinding extends Bindings {
  @override
  void dependencies() {
    // Register as permanent singletons (survive screen navigation)
    Get.put<AuthRepository>(AuthRepository(), permanent: true);
    Get.put<ProfileRepository>(ProfileRepository(), permanent: true);
    Get.put<ContactsFirestoreRepository>(
      ContactsFirestoreRepository(),
      permanent: true,
    );
  }
}

/// ==============================================================================
/// EXAMPLE 2: FEATURE BINDING (for screen-specific controllers)
/// ==============================================================================
/// Register only what's needed for AddContactScreen.
/// This binding is called when screen is initialized.
///
class AddContactsBinding extends Bindings {
  @override
  void dependencies() {
    // Repositories (use tags to avoid conflicts if multiple instances needed)
    Get.lazyPut<ContactsFirestoreRepository>(
      () => Get.find<ContactsFirestoreRepository>(), // Get existing instance
      tag: 'contacts_feature',
    );
    Get.lazyPut<ProfileRepository>(
      () => Get.find<ProfileRepository>(), // Get existing instance
      tag: 'profile_feature',
    );

    // Controller depends on the repository
    // Dependencies are injected automatically
    Get.lazyPut<ContactsController>(
      () => ContactsController(
        contactsRepository: Get.find<ContactsFirestoreRepository>(
          tag: 'contacts_feature',
        ),
      ),
      tag: 'add_contacts', // Optional tag for this controller
    );
  }
}

/// ==============================================================================
/// EXAMPLE 3: IN MAIN.dart - Initialize GetX
/// ==============================================================================
///
/// void main() async {
///   await setupServiceLocator(); // Keep existing GetIt setup
///   _initializeGetX(); // Add GetX initialization
///   runApp(const MyApp());
/// }
///
/// void _initializeGetX() {
///   // Register repositories globally as permanent
///   Get.put<AuthRepository>(AuthRepository(), permanent: true);
///   Get.put<ProfileRepository>(ProfileRepository(), permanent: true);
///   Get.put<ContactsFirestoreRepository>(
///     ContactsFirestoreRepository(),
///     permanent: true,
///   );
/// }

/// ==============================================================================
/// EXAMPLE 4: IN SCREEN - Use the binding and controller
/// ==============================================================================
///
/// class AddContactScreen extends StatefulWidget {
///   const AddContactScreen({super.key});
///
///   @override
///   State<AddContactScreen> createState() => _AddContactScreenState();
/// }
///
/// class _AddContactScreenState extends State<AddContactScreen> {
///   late final ContactsController _contactsController;
///   late final AuthRepository _authRepo;
///
///   @override
///   void initState() {
///     super.initState();
///
///     // Initialize binding (registers dependencies for this screen)
///     AddContactsBinding().dependencies();
///
///     // Get the controller and repos from GetX
///     _contactsController = Get.find<ContactsController>(tag: 'add_contacts');
///     _authRepo = Get.find<AuthRepository>();
///
///     // Initialize controller with current user
///     final uid = _authRepo.currentUser?.uid ?? '';
///     if (_contactsController.currentUserId.isEmpty) {
///       _contactsController.initializeUser(uid);
///     }
///   }
///
///   @override
///   void dispose() {
///     _searchController.dispose();
///     // Note: Don't close GetX instances here, they stay alive!
///     super.dispose();
///   }
///
///   @override
///   Widget build(BuildContext context) {
///     return Scaffold(
///       body: Column(
///         children: [
///           // Show loading indicator reactively
///           Obx(() {
///             if (_contactsController.status.value == ContactsStatus.loading) {
///               return const CircularProgressIndicator();
///             }
///             return const SizedBox();
///           }),
///
///           // Show contacts list reactively
///           Obx(() {
///             return ListView.builder(
///               itemCount: _contactsController.contacts.length,
///               itemBuilder: (_, i) {
///                 final contact = _contactsController.contacts[i];
///                 return Text(contact.name);
///               },
///             );
///           }),
///
///           // Button to add contact
///           ElevatedButton(
///             onPressed: () async {
///               await _contactsController.addContactFromUser(otherUser: user);
///               // No manual rebuild needed, Obx handles it!
///             },
///             child: const Text('Add Contact'),
///           ),
///         ],
///       ),
///     );
///   }
/// }

/// ==============================================================================
/// COMPARISON: GetIt vs GetX
/// ==============================================================================
///
/// ┌─────────────────┬──────────────────┬────────────────────┐
/// │ Feature         │ GetIt             │ GetX                │
/// ├─────────────────┼──────────────────┼────────────────────┤
/// │ Setup           │ Manual in main    │ Bindings + main     │
/// │ Reactive        │ No (use StreamObs)│ Yes (Rx + Obx)      │
/// │ State mgmt      │ External (BLoC)   │ Built-in (RxController)│
/// │ Lifecycle       │ Manual cleanup    │ Auto in onClose()   │
/// │ Rebuild UI      │ StreamBuilder     │ Obx() widget        │
/// │ Performance     │ Faster (no reactions)│ Slightly slower (reactions)│
/// │ Complexity      │ Simple            │ More features       │
/// └─────────────────┴──────────────────┴────────────────────┘

/// ==============================================================================
/// DEPENDENCY ORDER: Important!
/// ==============================================================================
///
/// ✅ CORRECT ORDER (no circular dependencies):
///
///   1. Register Repositories first
///      - AuthRepository
///      - ProfileRepository
///      - ContactsFirestoreRepository
///
///   2. Register Controllers after repositories
///      - ContactsController (depends on ContactsFirestoreRepository)
///
///   3. Use in Screens
///      - AddContactScreen (depends on ContactsController)
///
/// ❌ WRONG ORDER (will crash):
///
///   1. Try to register Controller before Repository
///      └─> Error: ContactsFirestoreRepository is not registered!
///
///   2. Try to use Controller before it's registered
///      └─> Error: ContactsController is not registered!

/// ==============================================================================
/// COMMON ERRORS & SOLUTIONS
/// ==============================================================================
///
/// ERROR 1: "GetIt: Object/factory with type X is not registered"
/// CAUSE: Trying to use GetIt instead of GetX
/// SOLUTION: Use Get.find() instead of getIt<>
///
/// ERROR 2: "GetX: Object/factory with type X is not registered"
/// CAUSE: Didn't call binding().dependencies() before using Get.find()
/// SOLUTION: Call AddContactsBinding().dependencies() in initState()
///
/// ERROR 3: "MissingPluginException"
/// CAUSE: Missing async initialization in main()
/// SOLUTION: Ensure setupServiceLocator() is called before runApp()
///
/// ERROR 4: Dependency loop / circular dependency
/// CAUSE: A depends on B, B depends on A
/// SOLUTION: Extract common dependency, use interface pattern

/// ==============================================================================
/// PATTERN: CONTROLLER WITH REACTIVE STATE
/// ==============================================================================
///
/// import 'package:get/get.dart';
///
/// class ContactsController extends GetxController {
///   // Reactive variables (auto-rebuild Obx widgets)
///   final RxList<ContactModel> contacts = <ContactModel>[].obs;
///   final Rx<ContactsStatus> status = ContactsStatus.initial.obs;
///   final RxString errorMsg = ''.obs;
///
///   // Non-reactive
///   late String currentUserId;
///   final ContactsFirestoreRepository _repo;
///
///   ContactsController({required ContactsFirestoreRepository contactsRepository})
///       : _repo = contactsRepository;
///
///   @override
///   void onInit() {
///     super.onInit();
///     // Called when controller is created
///   }
///
///   Future<void> loadContacts(String userId) async {
///     currentUserId = userId;
///     status.value = ContactsStatus.loading;
///     try {
///       final list = await _repo.getContacts(userId);
///       contacts.assignAll(list); // Update reactive list
///       status.value = ContactsStatus.loaded;
///     } catch (e) {
///       errorMsg.value = e.toString();
///       status.value = ContactsStatus.error;
///     }
///   }
///
///   @override
///   void onClose() {
///     // Called when controller is destroyed
///     // Clean up streams, timers, etc.
///     super.onClose();
///   }
/// }

/// ==============================================================================
/// PATTERN: SCREEN WITH BINDING
/// ==============================================================================
///
/// class AddContactScreen extends StatefulWidget {
///   const AddContactScreen({super.key});
///
///   @override
///   State<AddContactScreen> createState() => _AddContactScreenState();
/// }
///
/// class _AddContactScreenState extends State<AddContactScreen> {
///   late final ContactsController controller;
///
///   @override
///   void initState() {
///     super.initState();
///     // Step 1: Register dependencies
///     AddContactsBinding().dependencies();
///     // Step 2: Get controller
///     controller = Get.find<ContactsController>();
///     // Step 3: Initialize
///     final uid = Get.find<AuthRepository>().currentUser?.uid ?? '';
///     controller.loadContacts(uid);
///   }
///
///   @override
///   Widget build(BuildContext context) {
///     return Scaffold(
///       body: Obx(() {
///         // Widget automatically rebuilds when controller.contacts changes
///         return ListView.builder(
///           itemCount: controller.contacts.length,
///           itemBuilder: (_, i) => Text(controller.contacts[i].name),
///         );
///       }),
///     );
///   }
/// }

/// ==============================================================================
/// SUMMARY: GETX DEPENDENCY FLOW
/// ==============================================================================
///
/// main.dart
///   ├─ setupServiceLocator() [GetIt]
///   └─ _initializeGetX() [GetX]
///       └─ Get.put(repositories, permanent: true)
///
/// Screen init
///   ├─ AddContactsBinding().dependencies()
///   │   └─ Get.lazyPut(controller)
///   ├─ Get.find<ContactsController>()
///   └─ controller.initializeUser()
///
/// Build
///   ├─ Obx(() { controller.contacts })
///   └─ controller.contacts.assignAll(newList) [auto-rebuild]
///
/// Cleanup
///   └─ controller.onClose() [auto-cleanup GetX instances]
///
/// ==============================================================================

// For complete documentation, visit: https://github.com/jonataslaw/getx/wiki
