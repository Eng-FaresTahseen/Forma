import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/storage/app_database.dart';
import 'package:forma/core/storage/outbox.dart';
import 'package:forma/core/sync/sync_engine.dart';
import 'package:forma/core/sync/sync_status.dart';

void main() {
  test('an empty queue reads "All changes saved"', () {
    final engine = SyncEngine(Outbox(AppDatabase(), 'u'));
    final s = SyncStatusText.of(engine);
    expect(s.title, 'All changes saved');
    expect(s.needsAttention, isFalse);
    engine.dispose();
  });
}
