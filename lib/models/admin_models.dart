/// Admin dashboard and paid-plan requests.
///
/// UI models only: the server contract for these is not published yet
/// (lib/docs/BACKEND_CONTRACT_NEEDED.md). Every admin action is authorised by
/// the SERVER; the app only offers the buttons.
enum ProRequestStatus { pending, approved, rejected, revoked }

extension ProRequestStatusText on ProRequestStatus {
  String get label => switch (this) {
        ProRequestStatus.pending => 'Pending',
        ProRequestStatus.approved => 'Active',
        ProRequestStatus.rejected => 'Rejected',
        ProRequestStatus.revoked => 'Revoked',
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
  }) =>
      ProRequest(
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
