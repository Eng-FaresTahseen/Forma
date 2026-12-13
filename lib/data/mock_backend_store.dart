import '../models/admin_models.dart';
import '../models/support_models.dart';

/// In-memory data shared by the MOCK repositories, so what a user writes in
/// Support shows up in the mock Admin inbox. Exists only while the real
/// endpoints are missing and only when `FeatureFlags.useMockBackend` is on.
/// Nothing here is saved or sent anywhere.
class MockBackendStore {
  MockBackendStore() {
    final now = DateTime.now();
    DateTime ago(int hours) => now.subtract(Duration(hours: hours));

    tickets.addAll([
      SupportTicket(
        id: 'T-1',
        subject: 'How do I change my workout days?',
        status: TicketStatus.answered,
        createdAt: ago(30),
        updatedAt: ago(27),
        userName: myName,
        userEmail: myEmail,
        messages: [
          SupportMessage(
            id: 'M-1',
            text: 'Hi, I can only train 3 days a week now. How do I change my plan?',
            fromAdmin: false,
            sentAt: ago(30),
          ),
          SupportMessage(
            id: 'M-2',
            text: 'Hello! Open Workouts, then Edit plan, and move an exercise to another day.',
            fromAdmin: true,
            sentAt: ago(27),
          ),
        ],
      ),
      SupportTicket(
        id: 'T-2',
        subject: 'Photo estimate says low confidence',
        status: TicketStatus.open,
        createdAt: ago(5),
        updatedAt: ago(5),
        userName: 'Omar Hassan',
        userEmail: 'omar@example.com',
        messages: [
          SupportMessage(
            id: 'M-3',
            text: 'Every photo I send is marked low confidence. Is something wrong?',
            fromAdmin: false,
            sentAt: ago(5),
          ),
        ],
      ),
      SupportTicket(
        id: 'T-3',
        subject: 'Cannot log in on a new phone',
        status: TicketStatus.open,
        createdAt: ago(2),
        updatedAt: ago(2),
        userName: 'Mona Adel',
        userEmail: 'mona@example.com',
        messages: [
          SupportMessage(
            id: 'M-4',
            text:
                'I installed Forma on a new phone and my password is rejected.',
            fromAdmin: false,
            sentAt: ago(2),
          ),
        ],
      ),
      SupportTicket(
        id: 'T-4',
        subject: 'Thanks!',
        status: TicketStatus.closed,
        createdAt: ago(90),
        updatedAt: ago(80),
        userName: 'Youssef Ali',
        userEmail: 'youssef@example.com',
        messages: [
          SupportMessage(
            id: 'M-5',
            text: 'Everything works now, thank you.',
            fromAdmin: false,
            sentAt: ago(90),
          ),
        ],
      ),
    ]);

    proRequests.addAll([
      ProRequest(
        id: 'R-1',
        userName: 'Omar Hassan',
        userEmail: 'omar@example.com',
        note: 'Paid by bank transfer, reference 48213.',
        status: ProRequestStatus.pending,
        requestedAt: ago(6),
      ),
      ProRequest(
        id: 'R-2',
        userName: 'Mona Adel',
        userEmail: 'mona@example.com',
        note: 'I would like meal photos for my diet.',
        status: ProRequestStatus.pending,
        requestedAt: ago(3),
      ),
      ProRequest(
        id: 'R-3',
        userName: 'Youssef Ali',
        userEmail: 'youssef@example.com',
        status: ProRequestStatus.approved,
        requestedAt: ago(200),
        decidedAt: ago(190),
        expiresAt: now.add(const Duration(days: 20)),
      ),
      ProRequest(
        id: 'R-4',
        userName: 'Karim Said',
        userEmail: 'karim@example.com',
        note: 'Test request.',
        status: ProRequestStatus.rejected,
        requestedAt: ago(120),
        decidedAt: ago(110),
      ),
    ]);
  }

  /// The mock "current user".
  static const myName = 'You';
  static const myEmail = 'you@example.com';

  final List<SupportTicket> tickets = [];
  final List<ProRequest> proRequests = [];
  ProRequest? myRequest;
  int _n = 100;

  String nextId(String prefix) => '$prefix-${_n++}';

  Future<void> lag([int ms = 350]) =>
      Future<void>.delayed(Duration(milliseconds: ms));
}
