import 'package:equatable/equatable.dart';
import 'package:chat_link_app/data/models/group_model.dart';

enum GroupStatus { initial, loading, loaded, creating, updating, error }

class GroupState extends Equatable {
  final GroupStatus status;
  final GroupModel? group;
  final List<GroupModel> groups;
  final String? error;
  final bool isAdmin;

  const GroupState({
    this.status = GroupStatus.initial,
    this.group,
    this.groups = const [],
    this.error,
    this.isAdmin = false,
  });

  GroupState copyWith({
    GroupStatus? status,
    GroupModel? group,
    List<GroupModel>? groups,
    String? error,
    bool? isAdmin,
  }) {
    return GroupState(
      status: status ?? this.status,
      group: group ?? this.group,
      groups: groups ?? this.groups,
      error: error ?? this.error,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }

  @override
  List<Object?> get props => [status, group, groups, error, isAdmin];
}
