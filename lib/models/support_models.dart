import '../core/l10n/app_locale.dart';

/// Support conversations between a user and the administration.
///
/// UI models. There is no `fromJson` on purpose: the Http repositories
/// (`data/http_feature_repositories.dart`) map the server's DTOs into these
/// classes (server statuses OPEN / IN_PROGRESS -> open, RESOLVED -> answered,
/// CLOSED -> closed).
enum TicketStatus { open, answered, closed }

/// The topic of a new conversation. The server requires one
/// (`SupportCategory`: ACCOUNT, SUBSCRIPTION, WORKOUT, NUTRITION, AI_COACH,
/// BUG_REPORT, OTHER).
enum SupportCategory {
  account('ACCOUNT', 'Account'),
  subscription('SUBSCRIPTION', 'Plan'),
  workout('WORKOUT', 'Workouts'),
  nutrition('NUTRITION', 'Meals'),
  aiCoach('AI_COACH', 'Shafeq'),
  bugReport('BUG_REPORT', 'Bug'),
  other('OTHER', 'Other');

  const SupportCategory(this.apiName, this._label);
  final String apiName;
  final String _label;
  String get label => _label.tr;
}

extension TicketStatusText on TicketStatus {
  String get label => switch (this) {
    TicketStatus.open => 'Open'.tr,
    TicketStatus.answered => 'Answered'.tr,
    TicketStatus.closed => 'Closed'.tr,
  };
}

class SupportMessage {
  final String id;
  final String text;

  /// Written by the administration (true) or by the user (false).
  final bool fromAdmin;
  final DateTime sentAt;

  /// Not confirmed by the server yet (shown slightly faded).
  final bool pending;

  /// The server did not accept it: the screen offers "Try again".
  final bool failed;

  const SupportMessage({
    required this.id,
    required this.text,
    required this.fromAdmin,
    required this.sentAt,
    this.pending = false,
    this.failed = false,
  });

  SupportMessage copyWith({String? id, bool? pending, bool? failed}) =>
      SupportMessage(
        id: id ?? this.id,
        text: text,
        fromAdmin: fromAdmin,
        sentAt: sentAt,
        pending: pending ?? this.pending,
        failed: failed ?? this.failed,
      );
}

class SupportTicket {
  final String id;
  final String subject;
  final TicketStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SupportMessage> messages;

  /// Who wrote it (shown to administrators only).
  final String userName;
  final String userEmail;

  const SupportTicket({
    required this.id,
    required this.subject,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
    this.userName = '',
    this.userEmail = '',
  });

  bool get isClosed => status == TicketStatus.closed;

  String get lastMessagePreview =>
      messages.isEmpty ? '' : messages.last.text.replaceAll('\n', ' ');

  SupportTicket copyWith({
    TicketStatus? status,
    DateTime? updatedAt,
    List<SupportMessage>? messages,
  }) => SupportTicket(
    id: id,
    subject: subject,
    status: status ?? this.status,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    messages: messages ?? this.messages,
    userName: userName,
    userEmail: userEmail,
  );
}
