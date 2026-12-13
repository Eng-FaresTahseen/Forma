import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/app_version.dart';
import 'package:forma/models/app_update_models.dart';
import 'package:forma/state/app_update_controller.dart';

void main() {
  group('compareVersions', () {
    test('orders by number, not by text', () {
      expect(compareVersions('1.2.0', '1.10.0') < 0, true);
      expect(compareVersions('2.0.0', '1.99.99') > 0, true);
    });
    test('missing parts count as zero', () {
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1', '1.0.0.0'), 0);
    });
    test('the build number only breaks ties', () {
      expect(compareVersions('1.0.0+5', '1.0.0+12') < 0, true);
      expect(compareVersions('1.0.1+1', '1.0.0+99') > 0, true);
      expect(compareVersions('1.0.0', '1.0.0+0'), 0);
    });
    test('survives a leading v and junk', () {
      expect(compareVersions('v1.4.0', '1.4.0'), 0);
      expect(compareVersions('abc', '0.0.0'), 0);
      expect(compareVersions('1.2.3-beta', '1.2.3'), 0);
    });
  });

  group('AppUpdateInfo.statusFor', () {
    const info = AppUpdateInfo(
      latestVersion: '1.3.0',
      minSupportedVersion: '1.1.0',
    );
    test('current version is fine', () {
      expect(info.statusFor('1.3.0'), UpdateStatus.upToDate);
      expect(info.statusFor('2.0.0'), UpdateStatus.upToDate);
    });
    test('older than latest but still supported = optional', () {
      expect(info.statusFor('1.2.0'), UpdateStatus.optional);
      expect(info.statusFor('1.1.0'), UpdateStatus.optional);
    });
    test('older than the minimum = mandatory', () {
      expect(info.statusFor('1.0.9'), UpdateStatus.mandatory);
    });
  });

  group('resolveDownloadUrl', () {
    const base = 'https://forma-ft.vercel.app';
    test('places a relative path on the API server', () {
      expect(
        resolveDownloadUrl('/x/app.apk', base),
        'https://forma-ft.vercel.app/x/app.apk',
      );
    });
    test('accepts a full address on the same host', () {
      expect(
        resolveDownloadUrl('https://forma-ft.vercel.app/a', base),
        'https://forma-ft.vercel.app/a',
      );
    });
    test('refuses another host (a tampered response)', () {
      expect(resolveDownloadUrl('https://evil.example/a.apk', base), isNull);
      expect(
        resolveDownloadUrl('https://forma-ft.vercel.app.evil.example/a', base),
        isNull,
      );
    });
    test('refuses plain http against an https server', () {
      expect(resolveDownloadUrl('http://forma-ft.vercel.app/a', base), isNull);
    });
    test('allows http only for a local http server', () {
      expect(
        resolveDownloadUrl('/a', 'http://10.0.2.2:8080'),
        'http://10.0.2.2:8080/a',
      );
    });
    test('refuses empty and garbage', () {
      expect(resolveDownloadUrl('', base), isNull);
      expect(resolveDownloadUrl('   ', base), isNull);
      expect(resolveDownloadUrl('javascript:alert(1)', base), isNull);
    });
  });
}
