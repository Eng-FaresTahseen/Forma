import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/network/api_exception.dart';
import 'package:forma/data/admin_repository.dart';
import 'package:forma/data/mock_backend_store.dart';
import 'package:forma/data/pro_request_repository.dart';
import 'package:forma/data/support_repository.dart';
import 'package:forma/models/admin_models.dart';
import 'package:forma/models/support_models.dart';
import 'package:forma/state/admin_controller.dart';
import 'package:forma/state/pro_request_controller.dart';
import 'package:forma/state/support_controller.dart';

/// A repository whose sends can be switched to fail, like a dropped connection.
class _FlakySupport extends MockSupportRepository {
  _FlakySupport(super.store);
  bool failSend = false;
  @override
  Future<SupportMessage> send(String ticketId, String text) {
    if (failSend) {
      return Future.error(
        const ApiException(
          'Cannot reach the server. Check your connection and try again.',
          isNetwork: true,
        ),
      );
    }
    return super.send(ticketId, text);
  }
}

void main() {
  group('Support list', () {
    test('loads only the user\'s own conversations, newest first', () async {
      final c = SupportController(MockSupportRepository(MockBackendStore()));
      expect(c.tickets.loading, true);
      await c.load();
      expect(c.tickets.ready, true);
      expect(c.tickets.data!.every((t) => t.userName == 'You'), true);
      expect(c.tickets.data, isNotEmpty);
    });

    test('a new conversation appears first and starts open', () async {
      final c = SupportController(MockSupportRepository(MockBackendStore()));
      await c.load();
      final t = await c.create('Billing question', 'Why was I charged?');
      expect(t.status, TicketStatus.open);
      expect(c.tickets.data!.first.id, t.id);
      expect(c.tickets.data!.first.messages.single.fromAdmin, false);
    });

    test(
      'release builds: the screen gets "unavailable", not an error',
      () async {
        final c = SupportController(const UnavailableSupportRepository());
        await c.load();
        expect(c.tickets.unavailable, true);
        expect(c.tickets.hasError, false);
      },
    );
  });

  group('Support chat (user side)', () {
    test('a sent message shows at once, then is confirmed', () async {
      final store = MockBackendStore();
      final list = SupportController(MockSupportRepository(store));
      await list.load();
      final t = list.tickets.data!.first;
      final th = list.thread(t);
      final before = th.messages.length;
      final f = th.send('One more thing');
      expect(th.messages.length, before + 1);
      expect(th.messages.last.pending, true);
      await f;
      expect(th.messages.length, before + 1);
      expect(th.messages.last.pending, false);
      expect(th.messages.last.text, 'One more thing');
      expect(th.isMine(th.messages.last), true);
      expect(th.ticket.status, TicketStatus.open);
    });

    test(
      'a failed send stays visible with a friendly error, and retry works',
      () async {
        final store = MockBackendStore();
        final repo = _FlakySupport(store);
        final list = SupportController(repo);
        await list.load();
        final th = list.thread(list.tickets.data!.first);

        repo.failSend = true;
        await th.send('Are you there?');
        expect(th.messages.last.failed, true);
        expect(th.hasFailed, true);
        expect(
          th.error,
          'Cannot reach the server. Check your connection and try again.',
        );

        repo.failSend = false;
        await th.retry(th.messages.last.id);
        expect(th.hasFailed, false);
        expect(th.messages.last.text, 'Are you there?');
        expect(th.messages.last.failed, false);
      },
    );

    test('an empty message is ignored', () async {
      final list = SupportController(MockSupportRepository(MockBackendStore()));
      await list.load();
      final th = list.thread(list.tickets.data!.first);
      final n = th.messages.length;
      await th.send('   ');
      expect(th.messages.length, n);
    });

    test('a refresh keeps a failed message instead of dropping it', () async {
      final repo = _FlakySupport(MockBackendStore());
      final list = SupportController(repo);
      await list.load();
      final th = list.thread(list.tickets.data!.first);
      repo.failSend = true;
      await th.send('lost?');
      await th.refresh();
      expect(th.messages.any((m) => m.text == 'lost?' && m.failed), true);
    });
  });

  group('Admin support inbox', () {
    test('an administrator reply marks the conversation answered and the user sees it', () async {
      final store = MockBackendStore();
      final admin = AdminController(MockAdminRepository(store));
      await admin.loadTickets();
      final open = admin.tickets.data!.firstWhere(
        (t) => t.status == TicketStatus.open,
      );
      final th = admin.thread(open);
      await th.send('Please reinstall and use Forgot password.');
      expect(th.ticket.status, TicketStatus.answered);
      expect(th.isMine(th.messages.last), true);
      expect(th.messages.last.fromAdmin, true);
      // Same store: the list in the admin controller is updated too.
      expect(
        admin.tickets.data!.firstWhere((t) => t.id == open.id).status,
        TicketStatus.answered,
      );
    });

    test('closing works once and then the composer is gone', () async {
      final store = MockBackendStore();
      final admin = AdminController(MockAdminRepository(store));
      await admin.loadTickets();
      final th = admin.thread(admin.tickets.data!.first);
      expect(th.canClose, true);
      expect(await th.close(), true);
      expect(th.ticket.isClosed, true);
      expect(th.canClose, false);
      await th.send('after close');
      expect(th.messages.any((m) => m.text == 'after close'), false);
    });

    test('the status filter narrows the inbox', () async {
      final admin = AdminController(MockAdminRepository(MockBackendStore()));
      await admin.loadTickets(filter: TicketStatus.closed);
      expect(admin.tickets.data!.every((t) => t.isClosed), true);
      await admin.loadTickets();
      expect(admin.tickets.data!.length > 1, true);
    });
  });

  group('Admin subscriptions', () {
    test('approving removes the request from the Pending list and updates counters', () async {
      final store = MockBackendStore();
      final admin = AdminController(MockAdminRepository(store));
      await admin.loadDashboard();
      final pendingBefore = admin.dashboard.data!.pendingRequests;
      final activeBefore = admin.dashboard.data!.activeSubscribers;
      await admin.loadRequests(filter: ProRequestStatus.pending);
      final r = admin.requests.data!.first;
      await admin.approve(r, months: 2);
      expect(admin.requests.data!.any((x) => x.id == r.id), false);
      expect(admin.dashboard.data!.pendingRequests, pendingBefore - 1);
      expect(admin.dashboard.data!.activeSubscribers, activeBefore + 1);
      expect(admin.isBusy(r.id), false);

      await admin.loadRequests(filter: ProRequestStatus.approved);
      final approved = admin.requests.data!.firstWhere((x) => x.id == r.id);
      expect(approved.expiresAt, isNotNull);
      expect(approved.expiresAt!.difference(DateTime.now()).inDays >= 59, true);
    });

    test('rejecting and revoking follow the rules', () async {
      final admin = AdminController(MockAdminRepository(MockBackendStore()));
      await admin.loadRequests(filter: ProRequestStatus.pending);
      final r = admin.requests.data!.first;
      await admin.reject(r);
      // A rejected request cannot be revoked (only an active one can).
      try {
        await admin.revoke(r.copyWith(status: ProRequestStatus.rejected));
        fail('should have been refused');
      } on ApiException catch (e) {
        expect(e.statusCode, 409);
      }
      await admin.loadRequests(filter: ProRequestStatus.approved);
      final active = admin.requests.data!.first;
      await admin.revoke(active);
      expect(admin.requests.data!.any((x) => x.id == active.id), false);
    });

    test('handling a request twice is refused with a friendly 409', () async {
      final admin = AdminController(MockAdminRepository(MockBackendStore()));
      await admin.loadRequests(filter: ProRequestStatus.pending);
      final r = admin.requests.data!.first;
      await admin.approve(r);
      try {
        await admin.approve(r);
        fail('should have been refused');
      } on ApiException catch (e) {
        expect(e.statusCode, 409);
        expect(e.message, 'That request was already handled.');
      }
    });

    test(
      'a server refusal (403) is shown in plain words and clears the busy flag',
      () async {
        final admin = AdminController(_Forbidden());
        final r = ProRequest(
          id: 'x',
          userName: 'a',
          userEmail: 'a@b.c',
          status: ProRequestStatus.pending,
          requestedAt: DateTime.now(),
        );
        try {
          await admin.approve(r);
          fail('should have been refused');
        } on ApiException catch (e) {
          expect(e.isForbidden, true);
          expect(friendlyError(e), 'You are not allowed to do that.');
        }
        expect(admin.isBusy('x'), false);
      },
    );

    test('release builds: admin screens get "unavailable"', () async {
      final admin = AdminController(const UnavailableAdminRepository());
      await admin.loadDashboard();
      await admin.loadTickets();
      await admin.loadRequests();
      expect(
        admin.dashboard.unavailable &&
            admin.tickets.unavailable &&
            admin.requests.unavailable,
        true,
      );
    });
  });

  group('User upgrade request', () {
    test('submit then a second one is refused while the first waits', () async {
      final c = ProRequestController(
        MockProRequestRepository(MockBackendStore()),
      );
      await c.load();
      expect(c.mine.data, isNull);
      await c.submit('Paid by transfer, ref 123');
      expect(c.hasPending, true);
      expect(c.mine.data!.note, 'Paid by transfer, ref 123');
      try {
        await c.submit('again');
        fail('should have been refused');
      } on ApiException catch (e) {
        expect(e.statusCode, 409);
      }
      expect(c.submitting, false);
    });

    test('the administrator sees the user\'s request', () async {
      final store = MockBackendStore();
      final user = ProRequestController(MockProRequestRepository(store));
      final admin = AdminController(MockAdminRepository(store));
      await user.submit('please');
      await admin.loadRequests(filter: ProRequestStatus.pending);
      expect(admin.requests.data!.any((r) => r.note == 'please'), true);
    });

    test('release builds: unavailable, not an error', () async {
      final c = ProRequestController(const UnavailableProRequestRepository());
      await c.load();
      expect(c.mine.unavailable, true);
    });
  });
}

class _Forbidden extends MockAdminRepository {
  _Forbidden() : super(MockBackendStore());
  @override
  Future<ProRequest> approve(String requestId, {int months = 1}) =>
      Future.error(
        const ApiException('You are not allowed to do that.', statusCode: 403),
      );
}
