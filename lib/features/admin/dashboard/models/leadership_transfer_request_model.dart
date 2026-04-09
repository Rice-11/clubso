/// Leadership transfer request model for admin review workflow.
library;

import 'package:flutter/foundation.dart';

@immutable
class LeadershipTransferRequestModel {
  const LeadershipTransferRequestModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.fromProfileId,
    required this.fromProfileName,
    required this.fromProfileEmail,
    required this.toProfileId,
    required this.toProfileName,
    required this.toProfileEmail,
    required this.status,
    required this.requestedAt,
  });

  final String id;
  final String clubId;
  final String clubName;
  final String fromProfileId;
  final String fromProfileName;
  final String? fromProfileEmail;
  final String toProfileId;
  final String toProfileName;
  final String? toProfileEmail;
  final String status;
  final DateTime requestedAt;

  bool get isPending => status == 'pending';

  factory LeadershipTransferRequestModel.fromJson(Map<String, dynamic> json) {
    final club = json['club'] as Map<String, dynamic>?;
    final fromProfile = json['from_profile'] as Map<String, dynamic>?;
    final toProfile = json['to_profile'] as Map<String, dynamic>?;

    return LeadershipTransferRequestModel(
      id: json['id'] as String? ?? '',
      clubId: json['club_id'] as String? ?? '',
      clubName: club?['name'] as String? ?? 'Unknown Club',
      fromProfileId: json['requested_by_id'] as String? ?? '',
      fromProfileName: fromProfile?['full_name'] as String? ?? 'Unknown User',
      fromProfileEmail: fromProfile?['email'] as String?,
      toProfileId: json['transfer_to_id'] as String? ?? '',
      toProfileName: toProfile?['full_name'] as String? ?? 'Unknown User',
      toProfileEmail: toProfile?['email'] as String?,
      status: json['status'] as String? ?? 'pending',
      requestedAt: _parseDateTime(json['requested_at'] ?? json['created_at']),
    );
  }

  static DateTime _parseDateTime(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
