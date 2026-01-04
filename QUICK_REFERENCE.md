# GetX Quick Reference Card

## 🎯 Your Error
```
Bad state: GetIt: Object/factory with type ContactsFirestoreRepository is not registered
```

## ✅ Fix Applied
Use GetX Bindings for dependency management

---

## ⚡ 5-Step Setup

```bash
# 1. Add to pubspec.yaml
get: ^4.6.5

# 2. Update main.dart
_initializeGetX() {
  Get.put(AuthRepository(), permanent: true);
  Get.put(ProfileRepository(), permanent: true);
  Get.put(ContactsFirestoreRepository(), permanent: true);
}

# 3. Call in main()
_initializeGetX();

# 4. In screen initState()
AddContactsBinding().dependencies();
_controller = Get.find<ContactsController>();

# 5. Run
flutter run
```

---

## 🔑 Key Methods

| Method | Purpose |
|--------|---------|
| `Get.put(instance)` | Register now |
| `Get.put(obj, permanent: true)` | Register forever |
| `Get.lazyPut(() => obj)` | Register lazily |
| `Get.find<Type>()` | Get instance |
| `Get.find<Type>(tag: 'x')` | Get with tag |
| `Get.snackbar()` | Show snackbar |

---

## 📦 Reactive Variables

```dart
final RxString name = 'John'.obs;
final RxInt count = 0.obs;
final RxBool flag = false.obs;
final RxList<T> list = <T>[].obs;
final Rx<T> value = Rx<T>(initial);
```

---

## 🎨 UI Components

```dart
// Reactive widget
Obx(() => Text(controller.name.value))

// List
Obx(() => ListView.builder(
  itemCount: controller.items.length,
  itemBuilder: (i) => Text(controller.items[i]),
))

// Conditional
Obx(() => 
  controller.isLoading.value
    ? Loader()
    : Content()
)
```

---

## 🏗️ Controller Template

```dart
import 'package:get/get.dart';

class MyController extends GetxController {
  final RxList<Model> items = <Model>[].obs;
  final Rx<Status> status = Status.initial.obs;
  final RxString error = ''.obs;
  
  @override
  void onInit() {
    loadData();
    super.onInit();
  }
  
  Future<void> loadData() async {
    try {
      status.value = Status.loading;
      final data = await repo.getData();
      items.assignAll(data);
      status.value = Status.loaded;
    } catch (e) {
      error.value = e.toString();
      status.value = Status.error;
    }
  }
  
  @override
  void onClose() {
    // Clean up streams, timers, etc
    super.onClose();
  }
}
```

---

## 📋 Binding Template

```dart
import 'package:get/get.dart';

class MyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MyRepository>(
      () => MyRepository(),
    );
    Get.lazyPut<MyController>(
      () => MyController(
        repository: Get.find<MyRepository>(),
      ),
    );
  }
}
```

---

## 🖥️ Screen Template

```dart
class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  late final MyController _controller;

  @override
  void initState() {
    super.initState();
    MyBinding().dependencies();  // Register
    _controller = Get.find<MyController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        if (_controller.status.value == Status.loading) {
          return const Loader();
        }
        return ListView.builder(
          itemCount: _controller.items.length,
          itemBuilder: (i) => ItemTile(_controller.items[i]),
        );
      }),
    );
  }
}
```

---

## ❌ Common Mistakes

| ❌ Wrong | ✅ Correct |
|---------|-----------|
| `getIt<C>()` + `Get.find<C>()` | Use only `Get.find<C>()` |
| `List<T> items` | `RxList<T> items = <T>[].obs` |
| Forget `binding()` | Call `MyBinding().dependencies()` first |
| `items = newList` | `items.assignAll(newList)` |
| Manual `setState()` | Use `Obx()` for auto rebuild |
| Mix GetIt + GetX | Choose one (use GetX) |

---

## 📊 State Management

```dart
// Before (GetIt + BLoC)
StreamBuilder<List<Item>>(
  stream: repo.getItems(),
  builder: (_, snapshot) {
    return ListView(...);
  },
)

// After (GetX)
Obx(() => ListView(
  itemCount: controller.items.length,
  itemBuilder: (i) => ItemTile(controller.items[i]),
))

// GetX: Less code, auto-rebuilds, better performance
```

---

## 🔄 Data Flow

```
User Input
    ↓
controller.method()
    ↓
Update Rx<T> / RxList<T>
    ↓
Obx() detects change
    ↓
Widget rebuilds
    ↓
UI updated
```

---

## 🧹 Cleanup

```dart
class MyController extends GetxController {
  StreamSubscription? _sub;
  Timer? _timer;
  
  @override
  void onClose() {
    _sub?.cancel();      // Unsubscribe
    _timer?.cancel();    // Cancel timer
    super.onClose();
  }
}
```

---

## 📍 Dependency Order

```
1. main.dart
   ↓ Get.put(Repositories, permanent: true)
   
2. Screen initState()
   ↓ MyBinding().dependencies()
   ↓ Get.lazyPut(Controller)
   
3. Screen build()
   ↓ Get.find<Controller>()
   ↓ Obx(() => UI)
```

---

## 🎯 Common Patterns

**Load on Init:**
```dart
@override
void onInit() {
  load();
  super.onInit();
}
```

**Async Load:**
```dart
Future<void> load() async {
  status.value = Status.loading;
  try {
    data.value = await repo.fetch();
    status.value = Status.loaded;
  } catch (e) {
    status.value = Status.error;
  }
}
```

**React to Changes:**
```dart
@override
void onInit() {
  ever(name, (value) {
    print('Name: $value');
  });
  super.onInit();
}
```

**Get Parameters:**
```dart
final param = Get.arguments;  // From route
final param = Get.parameters['key'];  // From URL
```

---

## 📚 Learn More

- **Official:** https://github.com/jonataslaw/getx
- **Docs:** https://github.com/jonataslaw/getx/wiki
- **Bindings:** [lib/logic/bindings/getx_guide.dart](./lib/logic/bindings/getx_guide.dart)
- **Setup:** [GETX_SETUP_GUIDE.md](./GETX_SETUP_GUIDE.md)
- **Quick Start:** [QUICK_START.md](./QUICK_START.md)

---

## ✅ Checklist

- [ ] Added `get: ^4.6.5` to pubspec.yaml
- [ ] Added `_initializeGetX()` to main.dart
- [ ] Created controller extending `GetxController`
- [ ] Created binding extending `Bindings`
- [ ] Call `binding().dependencies()` in initState()
- [ ] Use `Get.find<Controller>()` to access
- [ ] Wrap UI in `Obx()`
- [ ] Use `.obs` on reactive variables
- [ ] Clean up in `onClose()`
- [ ] Run `flutter run` and test

---

## 💡 Tips

- **Permanent repos:** `Get.put(..., permanent: true)`
- **Lazy load:** `Get.lazyPut(() => ...)`
- **With tags:** `Get.find<Type>(tag: 'name')`
- **Check exists:** `Get.isRegistered<Type>()`
- **Delete instance:** `Get.delete<Type>()`
- **Delete all:** `Get.deleteAll()`

---

## 🚀 You're Ready!

```bash
flutter pub get
flutter run
```

**Test the Add Contact feature!**

---

For more info: [README_GETX.md](./README_GETX.md)
