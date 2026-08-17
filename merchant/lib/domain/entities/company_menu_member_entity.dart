import 'package:equatable/equatable.dart';

/// Company account row for admin / 会计 cross-account menu preferences.
class CompanyMenuMemberEntity extends Equatable {
  final String id;
  final String phone;
  final String displayName;
  final String jobTitle;
  final String ownerUserId;
  final String role;
  final List<String> selectedGroupIds;

  const CompanyMenuMemberEntity({
    required this.id,
    required this.phone,
    required this.displayName,
    this.jobTitle = '',
    this.ownerUserId = '',
    this.role = 'staff',
    this.selectedGroupIds = const [],
  });

  factory CompanyMenuMemberEntity.fromJson(Map<String, dynamic> json) {
    final rawIds = json['selectedGroupIds'];
    return CompanyMenuMemberEntity(
      id: json['id'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      jobTitle: json['jobTitle'] as String? ?? '',
      ownerUserId: json['ownerUserId'] as String? ?? '',
      role: json['role'] as String? ?? 'staff',
      selectedGroupIds: rawIds is List
          ? rawIds.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(growable: false)
          : const [],
    );
  }

  @override
  List<Object?> get props => [
        id,
        phone,
        displayName,
        jobTitle,
        ownerUserId,
        role,
        selectedGroupIds,
      ];
}
