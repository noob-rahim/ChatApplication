import 'package:equatable/equatable.dart';
import 'package:chat_link_app/data/models/user_model.dart';

enum ProfileStatus { initial, loading, loaded, updating, error }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserModel? user;
  final String? error;
  final double? uploadProgress; // For image upload progress (0.0 to 1.0)
  final bool isEditingProfile;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.user,
    this.error,
    this.uploadProgress,
    this.isEditingProfile = false,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    UserModel? user,
    String? error,
    double? uploadProgress,
    bool? isEditingProfile,
  }) {
    return ProfileState(
      status: status ?? this.status,
      user: user ?? this.user,
      error: error ?? this.error,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      isEditingProfile: isEditingProfile ?? this.isEditingProfile,
    );
  }

  @override
  List<Object?> get props => [
    status,
    user,
    error,
    uploadProgress,
    isEditingProfile,
  ];
}
