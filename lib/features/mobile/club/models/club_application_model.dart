import 'package:flutter/foundation.dart';

/// Matches spec exactly:
/// pending → approvedPendingStudent → accepted
///                                  → rejectedByStudent
/// pending → rejectedByLeader
/// pending → expired (after 14 days)
enum ApplicationStatus {
  pending,
  approvedPendingStudent,
  accepted,
  rejectedByLeader,
  rejectedByStudent,
  expired;

  static ApplicationStatus fromString(String value) => switch (value) {
        'pending' => pending,
        'approved_pending_student' => approvedPendingStudent,
        'accepted' => accepted,
        'rejected_by_leader' => rejectedByLeader,
        'rejected_by_student' => rejectedByStudent,
        'expired' => expired,
        _ => pending,
      };

  String get value => switch (this) {
        pending => 'pending',
        approvedPendingStudent => 'approved_pending_student',
        accepted => 'accepted',
        rejectedByLeader => 'rejected_by_leader',
        rejectedByStudent => 'rejected_by_student',
        expired => 'expired',
      };

  String get displayLabel => switch (this) {
        pending => 'Pending Review',
        approvedPendingStudent => 'Awaiting Your Response',
        accepted => 'Accepted',
        rejectedByLeader => 'Not Accepted',
        rejectedByStudent => 'Declined',
        expired => 'Expired',
      };

  bool get isActive => this == pending || this == approvedPendingStudent;
  bool get isTerminal =>
      this == accepted ||
      this == rejectedByLeader ||
      this == rejectedByStudent ||
      this == expired;
}

@immutable
class ClubApplicationModel {
  const ClubApplicationModel({
    required this.id,
    required this.clubId,
    required this.applicantProfileId,
    required this.status,
    required this.reason,
    this.skillTags = const [],
    this.portfolioUrl,
    this.rejectionReason,
    required this.appliedAt,
    this.reviewedAt,
    required this.expiresAt,
    // Joined fields
    this.clubName,
    this.clubLogoUrl,
    this.clubCategory,
    this.applicantName,
    this.applicantAvatarUrl,
    this.applicantEmail,
    this.applicantStudentId,
  });

  final String id;
  final String clubId;
  final String applicantProfileId;
  final ApplicationStatus status;

  /// Why the student wants to join.
  final String reason;

  /// Tags describing the applicant's skills.
  final List<String> skillTags;

  /// Optional portfolio/evidence URL.
  final String? portfolioUrl;

  /// Reason provided when rejecting (by leader).
  final String? rejectionReason;

  final DateTime appliedAt;
  final DateTime? reviewedAt;

  /// Applications expire 14 days after submission (AppConstants.applicationExpiryDays).
  final DateTime expiresAt;

  // Joined from club
  final String? clubName;
  final String? clubLogoUrl;
  final String? clubCategory;

  // Joined from profile
  final String? applicantName;
  final String? applicantAvatarUrl;
  final String? applicantEmail;
  final String? applicantStudentId;

  bool get isExpired =>
      status == ApplicationStatus.pending &&
      DateTime.now().isAfter(expiresAt);

  ApplicationStatus get effectiveStatus =>
      isExpired ? ApplicationStatus.expired : status;

  factory ClubApplicationModel.fromJson(Map<String, dynamic> json) {
    final club = json['club'] as Map<String, dynamic>?;
    final profile = json['profile'] as Map<String, dynamic>?;

    return ClubApplicationModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      applicantProfileId: json['profile_id'] as String? ?? '',
      status: ApplicationStatus.fromString(
          json['status'] as String? ?? 'pending'),
      reason: json['reason'] as String? ?? '',
      skillTags: (json['skill_tags'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      portfolioUrl: json['portfolio_url'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      appliedAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      clubName: json['club_name'] as String? ?? club?['name'] as String?,
      clubLogoUrl:
          json['club_logo_url'] as String? ?? club?['logo_url'] as String?,
      clubCategory:
          json['club_category'] as String? ?? club?['category'] as String?,
      applicantName: json['applicant_name'] as String? ??
          profile?['full_name'] as String?,
      applicantAvatarUrl: json['applicant_avatar_url'] as String? ??
          profile?['avatar_url'] as String?,
      applicantEmail:
          json['applicant_email'] as String? ?? profile?['email'] as String?,
      applicantStudentId: json['applicant_student_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'club_id': clubId,
        'applicant_profile_id': applicantProfileId,
        'status': status.value,
        'reason': reason,
        'skill_tags': skillTags,
        'portfolio_url': portfolioUrl,
        'rejection_reason': rejectionReason,
        'applied_at': appliedAt.toIso8601String(),
        'reviewed_at': reviewedAt?.toIso8601String(),
        'expires_at': expiresAt.toIso8601String(),
      };

  ClubApplicationModel copyWith({
    String? id,
    String? clubId,
    String? applicantProfileId,
    ApplicationStatus? status,
    String? reason,
    List<String>? skillTags,
    String? portfolioUrl,
    String? rejectionReason,
    DateTime? appliedAt,
    DateTime? reviewedAt,
    DateTime? expiresAt,
    String? clubName,
    String? clubLogoUrl,
    String? clubCategory,
    String? applicantName,
    String? applicantAvatarUrl,
    String? applicantEmail,
    String? applicantStudentId,
  }) {
    return ClubApplicationModel(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      applicantProfileId: applicantProfileId ?? this.applicantProfileId,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      skillTags: skillTags ?? this.skillTags,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      appliedAt: appliedAt ?? this.appliedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      clubName: clubName ?? this.clubName,
      clubLogoUrl: clubLogoUrl ?? this.clubLogoUrl,
      clubCategory: clubCategory ?? this.clubCategory,
      applicantName: applicantName ?? this.applicantName,
      applicantAvatarUrl: applicantAvatarUrl ?? this.applicantAvatarUrl,
      applicantEmail: applicantEmail ?? this.applicantEmail,
      applicantStudentId: applicantStudentId ?? this.applicantStudentId,
    );
  }
}
