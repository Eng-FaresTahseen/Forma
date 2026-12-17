import '../core/l10n/app_locale.dart';

/// Admin dashboard and paid-plan requests.
///
/// UI models. The Http repositories (`data/http_feature_repositories.dart`)
/// map the server's DTOs into them. Every admin action is authorised by the
/// SERVER; the app only offers the buttons.
enum ProRequestStatus {
  pending,
  approved,
  rejected,

  /// An administrator ended an approved subscription.
  revoked,

  /// The user withdrew a pending request.
  cancelled,

  /// Approved, but the granted period is over.
  expired,
}

extension ProRequestStatusText on ProRequestStatus {
  String get label => switch (this) {
    ProRequestStatus.pending => 'Pending'.tr,
    ProRequestStatus.approved => 'Active'.tr,
    ProRequestStatus.rejected => 'Rejected'.tr,
    ProRequestStatus.revoked => 'Revoked'.tr,
    ProRequestStatus.cancelled => 'Cancelled'.tr,
    ProRequestStatus.expired => 'Expired'.tr,
  };
}

class ProRequest {
  final String id;
  final String userName;
  final String userEmail;

  /// What the user wrote when asking (payment reference, reason...).
  final String note;
  final ProRequestStatus status;
  final DateTime requestedAt;
  final DateTime? decidedAt;

  /// When an approved subscription ends (null = no end date).
  final DateTime? expiresAt;

  const ProRequest({
    required this.id,
    required this.userName,
    required this.userEmail,
    this.note = '',
    required this.status,
    required this.requestedAt,
    this.decidedAt,
    this.expiresAt,
  });

  bool get isPending => status == ProRequestStatus.pending;
  bool get isActive => status == ProRequestStatus.approved;

  ProRequest copyWith({
    ProRequestStatus? status,
    DateTime? decidedAt,
    DateTime? expiresAt,
  }) => ProRequest(
    id: id,
    userName: userName,
    userEmail: userEmail,
    note: note,
    status: status ?? this.status,
    requestedAt: requestedAt,
    decidedAt: decidedAt ?? this.decidedAt,
    expiresAt: expiresAt ?? this.expiresAt,
  );
}

/// What redeeming a Forma Pro code gave (POST /api/redemption-codes/redeem).
class RedeemResult {
  final DateTime? expiresAt;
  final int grantedDays;

  /// Added on top of a Pro period that was still running.
  final bool extended;
  const RedeemResult({
    this.expiresAt,
    this.grantedDays = 0,
    this.extended = false,
  });
}

class AdminDashboard {
  final int openTickets;
  final int awaitingReply;
  final int activeSubscribers;
  final int pendingRequests;
  const AdminDashboard({
    this.openTickets = 0,
    this.awaitingReply = 0,
    this.activeSubscribers = 0,
    this.pendingRequests = 0,
  });
}
