import '../core/storage/kv_store.dart';
import '../core/storage/outbox.dart';
import '../core/sync/sync_engine.dart';
import '../data/coach_local_store.dart';
import '../data/nutrition_local_store.dart';
import '../data/nutrition_sync.dart';
import '../data/progress_local_store.dart';
import '../data/reminder_local_store.dart';
import '../data/workout_local_store.dart';
import '../data/workout_sync.dart';
import '../models/user_model.dart';
import 'app_services.dart';

/// Everything that belongs to ONE signed-in user and must disappear with
/// them: their local data, their queue of unsent changes and the sync engine
/// that sends it. The shell creates it on entry and disposes it on exit.
class UserScope {
  UserScope(AppServices services, UserModel user)
      : kv = KvStore(services.database, user.id),
        sync = SyncEngine(Outbox(services.database, user.id)) {
    workoutStore = WorkoutLocalStore(kv);
    nutritionStore = NutritionLocalStore(kv);
    progressStore = ProgressLocalStore(kv);
    coachStore = CoachLocalStore(kv);
    reminderStore = ReminderLocalStore(kv);
    WorkoutOps.register(sync, services.workout, workoutStore);
    NutritionOps.register(sync, services.nutrition, services.progress);
  }

  final KvStore kv;
  final SyncEngine sync;
  late final WorkoutLocalStore workoutStore;
  late final NutritionLocalStore nutritionStore;
  late final ProgressLocalStore progressStore;
  late final CoachLocalStore coachStore;
  late final ReminderLocalStore reminderStore;

  /// Starts sending anything left over from the last session.
  Future<void> start() => sync.start();

  void dispose() => sync.dispose();
}
