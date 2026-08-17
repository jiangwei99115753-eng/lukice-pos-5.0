import 'package:equatable/equatable.dart';

class SaveMenuPreferencesParams extends Equatable {
  final Set<String> groupIds;
  final String targetUserId;

  const SaveMenuPreferencesParams(
    this.groupIds, {
    this.targetUserId = '',
  });

  @override
  List<Object?> get props => [groupIds, targetUserId];
}
