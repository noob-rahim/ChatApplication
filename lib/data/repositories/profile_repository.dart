import 'dart:io';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:chat_link_app/data/models/user_model.dart';
import 'package:chat_link_app/data/services/base_repository.dart';

/// Repository for handling user profile operations including:
/// - Fetching user profiles
/// - Updating profile information
/// - Uploading profile photos to Firebase Storage
class ProfileRepository extends BaseRepository {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Update user profile information (bio, name, etc.)
  /// Does not handle profile photo - use [uploadProfilePhoto] for that
  Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? bio,
  }) async {
    try {
      final updates = <String, dynamic>{};

      if (fullName != null && fullName.isNotEmpty) {
        updates['fullName'] = fullName;
      }
      if (bio != null) {
        updates['bio'] = bio;
      }

      if (updates.isEmpty) return;

      await firestore.collection('users').doc(userId).update(updates);
      log('Profile updated successfully for user: $userId');
    } catch (e) {
      log('Error updating profile: $e');
      rethrow;
    }
  }

  /// Upload profile photo to Firebase Storage
  /// Returns the download URL of the uploaded image
  ///
  /// [userId] - User ID for the storage path
  /// [imageFile] - The image file to upload
  /// Returns: Download URL string
  Future<String> uploadProfilePhoto({
    required String userId,
    required File imageFile,
  }) async {
    try {
      final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('profilePhotos/$userId/$fileName');

      // Upload the file
      await ref.putFile(imageFile);

      // Get the download URL
      final downloadUrl = await ref.getDownloadURL();
      log('Profile photo uploaded successfully: $downloadUrl');

      // Update user document with the new photo URL
      await firestore.collection('users').doc(userId).update({
        'profilePhotoUrl': downloadUrl,
      });

      return downloadUrl;
    } catch (e) {
      log('Error uploading profile photo: $e');
      rethrow;
    }
  }

  /// Delete old profile photo from Firebase Storage
  /// Called before uploading a new one to clean up storage
  Future<void> deleteProfilePhoto({
    required String userId,
    required String photoUrl,
  }) async {
    try {
      // Extract the path from the download URL
      // Storage URLs look like: https://firebasestorage.googleapis.com/.../profilePhotos/userId/filename.jpg
      if (!photoUrl.contains('profilePhotos')) return;

      try {
        final ref = _storage.refFromURL(photoUrl);
        await ref.delete();
        log('Old profile photo deleted successfully');
      } catch (e) {
        log('Could not delete photo by URL, trying direct path deletion: $e');
      }
    } catch (e) {
      log('Error deleting profile photo: $e');
      // Don't rethrow - this is not critical
    }
  }

  /// Get user profile data by user ID
  Future<UserModel> getUserProfile(String userId) async {
    try {
      final doc = await firestore.collection('users').doc(userId).get();

      if (!doc.exists) {
        throw 'User profile not found';
      }

      return UserModel.fromFirestore(doc);
    } catch (e) {
      log('Error fetching user profile: $e');
      rethrow;
    }
  }

  /// Stream to listen for real-time profile changes
  Stream<UserModel> getUserProfileStream(String userId) {
    return firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        throw 'User profile not found';
      }
      return UserModel.fromFirestore(doc);
    });
  }

  /// Search for users by username or full name (for adding friends/contacts)
  Future<List<UserModel>> searchUsers({
    required String query,
    required String currentUserId,
    int limit = 10,
  }) async {
    try {
      if (query.isEmpty) return [];

      // Search by username
      final usernameQuery = await firestore
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: query.toLowerCase())
          .where('username', isLessThan: '${query.toLowerCase()}\uf8ff')
          .limit(limit)
          .get();

      // Search by fullName
      final fullNameQuery = await firestore
          .collection('users')
          .where('fullName', isGreaterThanOrEqualTo: query)
          .where('fullName', isLessThan: '${query}\uf8ff')
          .limit(limit)
          .get();

      // Combine results and remove duplicates and current user
      final usersSet = <String, UserModel>{};

      for (var doc in usernameQuery.docs) {
        final user = UserModel.fromFirestore(doc);
        if (user.uid != currentUserId) {
          usersSet[user.uid] = user;
        }
      }

      for (var doc in fullNameQuery.docs) {
        final user = UserModel.fromFirestore(doc);
        if (user.uid != currentUserId) {
          usersSet[user.uid] = user;
        }
      }

      return usersSet.values.toList();
    } catch (e) {
      log('Error searching users: $e');
      rethrow;
    }
  }

  /// Get all users in the system (excluding none). Use with care for large datasets.
  Future<List<UserModel>> getAllUsers({int limit = 1000}) async {
    try {
      final snapshot = await firestore.collection('users').limit(limit).get();
      return snapshot.docs.map((d) => UserModel.fromFirestore(d)).toList();
    } catch (e) {
      log('Error fetching all users: $e');
      rethrow;
    }
  }
}
