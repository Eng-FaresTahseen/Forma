import '../core/network/api_exception.dart';
import 'load_status.dart';

/// One loadable piece of data: its status, the data (kept while a reload or a
/// failed reload happens, so the screen never flashes empty) and a message that
/// is safe to show.
class LoadState<T> {
  const LoadState({
    this.status = LoadStatus.idle,
    this.data,
    this.error,
    this.unavailable = false,
  });

  final LoadStatus status;
  final T? data;

  /// Friendly text (never a raw exception) when [status] is `error`.
  final String? error;

  /// The server has no endpoint for this yet: show "not available yet", not an
  /// error with Retry.
  final bool unavailable;

  bool get loading => status == LoadStatus.idle || status == LoadStatus.loading;
  bool get hasError => status == LoadStatus.error;
  bool get ready => status == LoadStatus.ready;

  LoadState<T> toLoading() =>
      LoadState<T>(status: LoadStatus.loading, data: data);
}

/// Runs [job] and turns the outcome into a [LoadState]. Never throws.
/// [keep] = the previous data to show again if the job fails.
Future<LoadState<T>> runLoad<T>(Future<T> Function() job, {T? keep}) async {
  try {
    return LoadState<T>(status: LoadStatus.ready, data: await job());
  } on FeatureUnavailableException {
    return const LoadState(status: LoadStatus.ready, unavailable: true);
  } catch (e) {
    return LoadState<T>(
      status: LoadStatus.error,
      data: keep,
      error: friendlyError(e),
    );
  }
}
