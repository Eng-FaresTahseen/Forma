import 'package:flutter_test/flutter_test.dart';
import 'package:forma/data/app_update_repository.dart';
import 'package:forma/models/app_update_models.dart';
import 'package:forma/state/app_update_controller.dart';

class _Repo implements AppUpdateRepository {
  _Repo(this.info, {this.fail = false});
  AppUpdateInfo? info;
  bool fail;
  @override
  bool get isMock => true;
  @override
  Future<AppUpdateInfo?> latest() async {
    if (fail) throw StateError('java.lang.NullPointerException at server');
    return info;
  }

  @override
  Future<String?> resolveDownload(String downloadUrl) async => null;
}

const _base = 'https://forma-ft.vercel.app';

AppUpdateController _make(
  _Repo repo, {
  String version = '1.0.0+1',
  String? dismissed,
  List<String>? opened,
  bool openOk = true,
  List<String>? saved,
  bool enabled = true,
}) {
  return AppUpdateController(
    repo,
    currentVersion: () async => version,
    openUrl: (u) async {
      opened?.add(u);
      return openOk;
    },
    apiBase: _base,
    readDismissed: () async => dismissed,
    saveDismissed: (v) async => saved?.add(v),
    enabled: enabled,
  );
}

void main() {
  const optional = AppUpdateInfo(
    latestVersion: '1.3.0',
    notes: 'Faster',
    downloadUrl: '/d/app.apk',
  );
  const mandatory = AppUpdateInfo(
    latestVersion: '1.3.0',
    minSupportedVersion: '1.2.0',
    downloadUrl: '/d/app.apk',
  );

  test('up to date: no prompt', () async {
    final c = _make(_Repo(optional), version: '1.3.0');
    expect(await c.check(), UpdateStatus.upToDate);
    expect(c.shouldPrompt, false);
  });

  test(
    'optional update: prompts, and "Later" hides it for that version only',
    () async {
      final saved = <String>[];
      final c = _make(_Repo(optional), saved: saved);
      expect(await c.check(), UpdateStatus.optional);
      expect(c.shouldPrompt, true);
      await c.dismiss();
      expect(c.shouldPrompt, false);
      expect(saved, ['1.3.0']);
    },
  );

  test('"Later" is remembered across launches', () async {
    final c = _make(_Repo(optional), dismissed: '1.3.0');
    await c.check();
    expect(c.status, UpdateStatus.optional);
    expect(c.shouldPrompt, false);
  });

  test('a NEWER release prompts again after an earlier "Later"', () async {
    final c = _make(
      _Repo(const AppUpdateInfo(latestVersion: '1.4.0', downloadUrl: '/d')),
      dismissed: '1.3.0',
    );
    await c.check();
    expect(c.shouldPrompt, true);
  });

  test('a manual check ignores an earlier "Later"', () async {
    final c = _make(_Repo(optional), dismissed: '1.3.0');
    await c.check(manual: true);
    expect(c.shouldPrompt, true);
  });

  test('mandatory update: always prompts and cannot be dismissed', () async {
    final saved = <String>[];
    final c = _make(_Repo(mandatory), dismissed: '1.3.0', saved: saved);
    expect(await c.check(), UpdateStatus.mandatory);
    expect(c.shouldPrompt, true);
    await c.dismiss();
    expect(c.shouldPrompt, true);
    expect(saved, isEmpty);
  });

  test(
    'a failed check is silent at start-up and never blocks the app',
    () async {
      final c = _make(_Repo(null, fail: true));
      expect(await c.check(), UpdateStatus.upToDate);
      expect(c.checkError, isNull);
      expect(c.shouldPrompt, false);
    },
  );

  test('a failed MANUAL check tells the user in plain words', () async {
    final c = _make(_Repo(null, fail: true));
    await c.check(manual: true);
    expect(c.checkError, 'Something went wrong. Please try again.');
  });

  test('server has nothing to say (unavailable): up to date', () async {
    final c = _make(_Repo(null));
    expect(await c.check(), UpdateStatus.upToDate);
    expect(c.shouldPrompt, false);
  });

  test('disabled (iOS): never checks, never prompts', () async {
    final c = _make(_Repo(mandatory), enabled: false);
    expect(await c.check(), UpdateStatus.upToDate);
    expect(c.shouldPrompt, false);
  });

  test(
    'download opens the Spring Boot address as given (the server redirects)',
    () async {
      final opened = <String>[];
      final c = _make(_Repo(optional), opened: opened);
      await c.check();
      expect(await c.download(), isNull);
      expect(opened, ['https://forma-ft.vercel.app/d/app.apk']);
    },
  );

  test('download refuses an address on another host', () async {
    final opened = <String>[];
    final c = _make(
      _Repo(
        const AppUpdateInfo(
          latestVersion: '1.3.0',
          downloadUrl: 'https://evil.example/app.apk',
        ),
      ),
      opened: opened,
    );
    await c.check();
    expect(
      await c.download(),
      'The download link is not available. Please try again later.',
    );
    expect(opened, isEmpty);
  });

  test(
    'download reports a friendly message when nothing can open it',
    () async {
      final c = _make(_Repo(optional), openOk: false);
      await c.check();
      expect(
        await c.download(),
        'Could not open the download. Please try again.',
      );
    },
  );

  test('download without a check says there is nothing to download', () async {
    final c = _make(_Repo(null));
    expect(await c.download(), 'There is nothing to download right now.');
  });
}
