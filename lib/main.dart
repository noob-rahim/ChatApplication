import 'package:chat_link_app/presentation/screens/auth/login_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:chat_link_app/config/theme/app_theme.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/data/repositories/friend_request_repository.dart';
import 'package:chat_link_app/data/services/service_locator.dart';
import 'package:chat_link_app/logic/cubits/auth/auth_cubit.dart';
import 'package:chat_link_app/logic/cubits/auth/auth_state.dart';
import 'package:chat_link_app/logic/controllers/friend_request_controller.dart';
import 'package:chat_link_app/logic/observer/app_life_cycle_observer.dart';
import 'package:chat_link_app/presentation/home/home_screen.dart';
import 'package:chat_link_app/router/app_router.dart';

void main() async {
  await setupServiceLocator();
  _initializeGetX();
  runApp(const MyApp());
}

/// Initialize GetX dependency injection
void _initializeGetX() {
  // Register repositories globally so they're available everywhere
  Get.put<AuthRepository>(AuthRepository(), permanent: true);
  Get.put<ChatRepository>(ChatRepository(), permanent: true);
  Get.put<ProfileRepository>(ProfileRepository(), permanent: true);
  Get.put<ContactsFirestoreRepository>(
    ContactsFirestoreRepository(),
    permanent: true,
  );
  Get.put<FriendRequestRepository>(FriendRequestRepository(), permanent: true);

  // Register FriendRequestController (depends on repositories above)
  Get.put<FriendRequestController>(
    FriendRequestController(
      friendRequestRepo: Get.find<FriendRequestRepository>(),
      profileRepo: Get.find<ProfileRepository>(),
      contactsRepo: Get.find<ContactsFirestoreRepository>(),
      chatRepo: Get.find<ChatRepository>(),
      authRepo: Get.find<AuthRepository>(),
    ),
    permanent: true,
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  AppLifeCycleObserver? _lifeCycleObserver;
  StreamSubscription? _authSubscription;

  @override
  void initState() {
    super.initState();

    _authSubscription = getIt<AuthCubit>().stream.listen((state) {
      // When authenticated, create and register the lifecycle observer
      if (state.status == AuthStatus.authenticated && state.user != null) {
        // If already created for another user, remove it first
        if (_lifeCycleObserver != null) {
          WidgetsBinding.instance.removeObserver(_lifeCycleObserver!);
        }

        _lifeCycleObserver = AppLifeCycleObserver(
          userId: state.user!.uid,
          chatRepository: getIt<ChatRepository>(),
        );

        WidgetsBinding.instance.addObserver(_lifeCycleObserver!);
        return;
      }

      // If user is not authenticated, ensure we don't keep an observer registered
      if (_lifeCycleObserver != null) {
        WidgetsBinding.instance.removeObserver(_lifeCycleObserver!);
        _lifeCycleObserver = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: MaterialApp(
        title: 'Messenger App',
        navigatorKey: getIt<AppRouter>().navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: BlocBuilder<AuthCubit, AuthState>(
          bloc: getIt<AuthCubit>(),
          builder: (context, state) {
            if (state.status == AuthStatus.initial) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (state.status == AuthStatus.authenticated) {
              return const HomeScreen();
            }
            return const LoginScreen();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Clean up the lifecycle observer and subscription
    if (_lifeCycleObserver != null) {
      WidgetsBinding.instance.removeObserver(_lifeCycleObserver!);
      _lifeCycleObserver = null;
    }
    _authSubscription?.cancel();
    super.dispose();
  }
}
