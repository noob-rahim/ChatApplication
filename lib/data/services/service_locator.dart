import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:chat_link_app/data/repositories/auth_repository.dart';
import 'package:chat_link_app/data/repositories/chat_repository.dart';
import 'package:chat_link_app/data/repositories/contact_repository.dart';
import 'package:chat_link_app/data/repositories/profile_repository.dart';
import 'package:chat_link_app/data/repositories/group_repository.dart';
import 'package:chat_link_app/data/repositories/contacts_firestore_repository.dart';
import 'package:chat_link_app/firebase_options.dart';
import 'package:chat_link_app/logic/cubits/auth/auth_cubit.dart';
import 'package:chat_link_app/logic/cubits/chat/chat_cubit.dart';
import 'package:chat_link_app/logic/cubits/profile/profile_cubit.dart';
import 'package:chat_link_app/logic/cubits/group/group_cubit.dart';
import 'package:chat_link_app/router/app_router.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Core services
  getIt.registerLazySingleton(() => AppRouter());
  getIt.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instance,
  );
  getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);

  // Repositories
  getIt.registerLazySingleton(() => AuthRepository());
  getIt.registerLazySingleton(() => ContactRepository());
  getIt.registerLazySingleton(() => ChatRepository());
  getIt.registerLazySingleton(() => ContactsFirestoreRepository());
  getIt.registerLazySingleton(() => ProfileRepository());
  getIt.registerLazySingleton(() => GroupRepository());

  // Cubits
  getIt.registerLazySingleton(
    () => AuthCubit(authRepository: AuthRepository()),
  );
  getIt.registerFactory(
    () => ChatCubit(
      chatRepository: ChatRepository(),
      currentUserId: getIt<FirebaseAuth>().currentUser!.uid,
    ),
  );
  getIt.registerLazySingleton(
    () => ProfileCubit(profileRepository: ProfileRepository()),
  );
  getIt.registerLazySingleton(
    () => GroupCubit(groupRepository: GroupRepository()),
  );
}
