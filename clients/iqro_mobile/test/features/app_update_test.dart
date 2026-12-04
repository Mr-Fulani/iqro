import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/platform/app_store_update.dart';
import 'package:iqro_mobile/core/platform/play_app_update.dart';
import 'package:iqro_mobile/core/storage/preferences_store.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/app_update/app_release_source.dart';
import 'package:iqro_mobile/features/app_update/app_update_card.dart';
import 'package:iqro_mobile/features/app_update/app_update_tile.dart';
import 'package:iqro_mobile/features/app_update/app_update_controller.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlayUpdateInfo _info({
  bool available = true,
  PlayInstallStatus status = PlayInstallStatus.unknown,
  int versionCode = 3,
  int priority = 0,
}) => PlayUpdateInfo(
  available: available,
  installStatus: status,
  versionCode: versionCode,
  priority: priority,
  flexibleAllowed: available,
);

class _FakeGateway implements AppUpdateGateway {
  _FakeGateway(this.info);

  /// Null: the build was not installed from Play.
  PlayUpdateInfo? info;
  var checks = 0;
  var starts = 0;
  var completes = 0;
  var acceptStart = true;
  final statuses = StreamController<PlayInstallStatus>.broadcast();

  @override
  Future<PlayUpdateInfo?> check() async {
    checks++;
    return info;
  }

  @override
  Future<bool> startFlexibleUpdate() async {
    starts++;
    return acceptStart;
  }

  @override
  Future<void> completeUpdate() async => completes++;

  var storeOpens = 0;

  @override
  Future<bool> openStorePage() async {
    storeOpens++;
    return true;
  }

  @override
  Stream<PlayInstallStatus> get installStatus => statuses.stream;
}

class _FakeRelease implements AppReleaseSource {
  _FakeRelease({this.latest});

  /// What the admin names; null: unknown or «не проверять».
  int? latest;
  int installed = 6;
  var asks = 0;

  @override
  Future<int?> latestVersionCode() async {
    asks++;
    return latest;
  }

  @override
  Future<int?> installedVersionCode() async => installed;
}

/// `/app/release` as the server answers it.
class _ReleaseApi implements ApiClient {
  _ReleaseApi(this.payload);

  final Object? payload;

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    bool public = false,
    String? etag,
    AccountScopeSnapshot? accountScope,
  }) async {
    expect(path, '/app/release');
    return payload;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<PreferencesStore> _store() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return PreferencesStore(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var now = DateTime(2026, 10, 27, 9);
  setUp(() => now = DateTime(2026, 10, 27, 9));

  AppUpdateController controller(
    AppUpdateGateway gateway,
    PreferencesStore store, {
    int mandatoryPriority = 0,
    AppReleaseSource? release,
  }) => AppUpdateController(
    gateway,
    store,
    release: release,
    now: () => now,
    mandatoryPriority: mandatoryPriority,
  );

  group('AppUpdateController', () {
    test('a relaunch within 30 minutes keeps the offer', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(versionCode: 7));
      final release = _FakeRelease();
      await controller(gateway, store, release: release).checkIfDue();

      // MIUI dropped the app from memory; it starts again 16 minutes later.
      now = now.add(const Duration(minutes: 16));
      final relaunched = controller(gateway, store, release: release);
      await relaunched.checkIfDue();
      expect(gateway.checks, 1);
      expect(relaunched.state.stage, AppUpdateStage.offer);
      expect(relaunched.state.versionCode, 7);
      expect(relaunched.state.hidden, isFalse);
    });

    test('a remembered offer stays hidden after «Позже»', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(versionCode: 7));
      final release = _FakeRelease();
      final updates = controller(gateway, store, release: release);
      await updates.checkIfDue();
      await updates.later();

      now = now.add(const Duration(minutes: 5));
      final relaunched = controller(gateway, store, release: release);
      await relaunched.checkIfDue();
      expect(gateway.checks, 1);
      expect(relaunched.state.stage, AppUpdateStage.offer);
      expect(relaunched.state.hidden, isTrue);
    });

    test('a remembered offer is dropped once it is installed', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(versionCode: 7));
      final release = _FakeRelease();
      await controller(gateway, store, release: release).checkIfDue();

      release.installed = 7;
      now = now.add(const Duration(minutes: 5));
      final updated = controller(gateway, store, release: release);
      await updated.checkIfDue();
      expect(gateway.checks, 1);
      expect(updated.state.stage, AppUpdateStage.none);
    });

    test('a server offer is remembered too', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(available: false));
      final release = _FakeRelease(latest: 8);
      await controller(gateway, store, release: release).checkIfDue();

      now = now.add(const Duration(minutes: 10));
      final relaunched = controller(gateway, store, release: release);
      await relaunched.checkIfDue();
      expect(relaunched.state.stage, AppUpdateStage.offer);
      expect(relaunched.state.viaStore, isTrue);
      expect(relaunched.state.versionCode, 8);
    });

    test('no update found: nothing is remembered', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(available: false));
      final release = _FakeRelease();
      await controller(gateway, store, release: release).checkIfDue();
      now = now.add(const Duration(minutes: 10));
      final relaunched = controller(gateway, store, release: release);
      await relaunched.checkIfDue();
      expect(relaunched.state.stage, AppUpdateStage.none);
    });

    test('asks Play at most once every 30 minutes, across launches', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(available: false));
      final first = controller(gateway, store);
      await first.checkIfDue();
      now = now.add(const Duration(minutes: 29));
      await first.checkIfDue();
      // A new launch reads the same record.
      await controller(gateway, store).checkIfDue();
      expect(gateway.checks, 1);

      now = now.add(const Duration(minutes: 1));
      await controller(gateway, store).checkIfDue();
      expect(gateway.checks, 2);
    });

    test('a clock moved back does not block checks', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(available: false));
      await controller(gateway, store).checkIfDue();
      now = now.subtract(const Duration(hours: 2));
      await controller(gateway, store).checkIfDue();
      expect(gateway.checks, 2);
    });

    test('offers a new version', () async {
      final store = await _store();
      final updates = controller(_FakeGateway(_info()), store);
      await updates.checkIfDue();
      expect(updates.state.stage, AppUpdateStage.offer);
      expect(updates.state.versionCode, 3);
      expect(updates.state.mandatory, isFalse);
    });

    test('outside Play nothing is shown and nothing fails', () async {
      final store = await _store();
      final gateway = _FakeGateway(null);
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      expect(updates.state.stage, AppUpdateStage.none);
      // Still throttled, not asked on every return to the app.
      await updates.checkIfDue();
      expect(gateway.checks, 1);
    });

    test('the disabled controller (iOS) never asks', () async {
      final updates = AppUpdateController.disabled();
      await updates.checkIfDue();
      await updates.update();
      expect(updates.state.stage, AppUpdateStage.none);
    });

    test('«Позже» hides the card for three days, More keeps it', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.later();
      expect(updates.state.stage, AppUpdateStage.offer);
      expect(updates.state.hidden, isTrue);

      now = now.add(const Duration(days: 2));
      final later = controller(gateway, store);
      await later.checkIfDue();
      expect(gateway.checks, 2);
      expect(later.state.stage, AppUpdateStage.offer);
      expect(later.state.hidden, isTrue);

      now = now.add(const Duration(days: 1));
      final again = controller(gateway, store);
      await again.checkIfDue();
      expect(again.state.stage, AppUpdateStage.offer);
      expect(again.state.hidden, isFalse);
    });

    test('a hidden offer can still be accepted from More', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.later();
      await updates.update();
      expect(gateway.starts, 1);
      expect(updates.state.stage, AppUpdateStage.downloading);
      expect(updates.state.hidden, isFalse);
    });

    test('«Позже» does not hide the next version', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.later();

      gateway.info = _info(versionCode: 4);
      now = now.add(const Duration(days: 1));
      final next = controller(gateway, store);
      await next.checkIfDue();
      expect(next.state.stage, AppUpdateStage.offer);
      expect(next.state.versionCode, 4);
    });

    test('a required update has no «Позже» and ignores it', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info(priority: 4));
      final optional = controller(gateway, store);
      await optional.checkIfDue();
      expect(optional.state.mandatory, isFalse);

      now = now.add(const Duration(days: 1));
      final required = controller(gateway, store, mandatoryPriority: 4);
      await required.checkIfDue();
      expect(required.state.mandatory, isTrue);
      await required.later();
      expect(required.state.stage, AppUpdateStage.offer);
    });

    test('«Обновить» downloads, then offers the restart', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.update();
      expect(gateway.starts, 1);
      expect(updates.state.stage, AppUpdateStage.downloading);

      // Returning from Play's dialog resumes the app before Play reports
      // the download; the check is not held back by the daily interval.
      await updates.checkIfDue();
      expect(gateway.checks, 2);
      expect(updates.state.stage, AppUpdateStage.downloading);

      gateway.statuses.add(PlayInstallStatus.downloading);
      gateway.statuses.add(PlayInstallStatus.downloaded);
      await Future<void>.delayed(Duration.zero);
      expect(updates.state.stage, AppUpdateStage.readyToInstall);

      await updates.restart();
      expect(gateway.completes, 1);
    });

    test('a download finished while the app was closed', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.update();
      updates.dispose();

      gateway.info = _info(status: PlayInstallStatus.downloaded);
      now = now.add(const Duration(hours: 1));
      final next = controller(gateway, store);
      await next.checkIfDue();
      expect(next.state.stage, AppUpdateStage.readyToInstall);

      next.postponeRestart();
      expect(next.state.stage, AppUpdateStage.readyToInstall);
      expect(next.state.hidden, isTrue);
      await next.checkIfDue();
      expect(next.state.stage, AppUpdateStage.readyToInstall);
      expect(next.state.hidden, isTrue);
    });

    test('declined in Play\'s dialog counts as «Позже»', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info())..acceptStart = false;
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.update();
      expect(updates.state.hidden, isTrue);

      now = now.add(const Duration(days: 1));
      final next = controller(gateway, store);
      await next.checkIfDue();
      expect(next.state.hidden, isTrue);
    });

    test('a failed download clears the offer until the next check', () async {
      final store = await _store();
      final gateway = _FakeGateway(_info());
      final updates = controller(gateway, store);
      await updates.checkIfDue();
      await updates.update();
      gateway.statuses.add(PlayInstallStatus.failed);
      await Future<void>.delayed(Duration.zero);
      expect(updates.state.stage, AppUpdateStage.none);

      // No accepted download any more: the daily interval applies again.
      await updates.checkIfDue();
      expect(gateway.checks, 1);
    });

    test(
      'Play silent, the server knows a newer build: Google Play opens',
      () async {
        final store = await _store();
        final gateway = _FakeGateway(_info(available: false));
        final updates = controller(
          gateway,
          store,
          release: _FakeRelease(latest: 7),
        );
        await updates.checkIfDue();
        expect(updates.state.stage, AppUpdateStage.offer);
        expect(updates.state.viaStore, isTrue);
        expect(updates.state.versionCode, 7);

        await updates.update();
        expect(gateway.storeOpens, 1);
        expect(gateway.starts, 0);
        expect(updates.state.hidden, isTrue);
      },
    );

    test('the server build is not newer: nothing is offered', () async {
      final store = await _store();
      for (final latest in <int?>[null, 5, 6]) {
        now = now.add(const Duration(hours: 1));
        final updates = controller(
          _FakeGateway(_info(available: false)),
          store,
          release: _FakeRelease(latest: latest),
        );
        await updates.checkIfDue();
        expect(updates.state.stage, AppUpdateStage.none, reason: '$latest');
      }
    });

    test('Play\'s own offer wins and the server is not asked', () async {
      final store = await _store();
      final release = _FakeRelease(latest: 7);
      final updates = controller(
        _FakeGateway(_info()),
        store,
        release: release,
      );
      await updates.checkIfDue();
      expect(updates.state.viaStore, isFalse);
      expect(release.asks, 0);
    });

    test('outside Play the server is not asked either', () async {
      final store = await _store();
      final release = _FakeRelease(latest: 7);
      final updates = controller(_FakeGateway(null), store, release: release);
      await updates.checkIfDue();
      expect(updates.state.stage, AppUpdateStage.none);
      expect(release.asks, 0);
    });

    test('«Позже» hides the server build for three days too', () async {
      final store = await _store();
      final release = _FakeRelease(latest: 7);
      final gateway = _FakeGateway(_info(available: false));
      final updates = controller(gateway, store, release: release);
      await updates.checkIfDue();
      await updates.later();
      expect(updates.state.hidden, isTrue);

      now = now.add(const Duration(days: 1));
      final later = controller(gateway, store, release: release);
      await later.checkIfDue();
      expect(later.state.stage, AppUpdateStage.offer);
      expect(later.state.hidden, isTrue);

      now = now.add(const Duration(days: 2));
      final again = controller(gateway, store, release: release);
      await again.checkIfDue();
      expect(again.state.viaStore, isTrue);
    });

    test('a damaged record is ignored', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'iqro_app_update_v1': '{not json',
      });
      final store = PreferencesStore(await SharedPreferences.getInstance());
      final updates = controller(_FakeGateway(_info()), store);
      await updates.checkIfDue();
      expect(updates.state.stage, AppUpdateStage.offer);
    });
  });

  group('ApiAppReleaseSource', () {
    test('each platform reads its own number', () async {
      final api = _ReleaseApi(<String, Object?>{
        'android_version_code': 25,
        'ios_build_number': 9,
      });
      expect(await ApiAppReleaseSource(api).latestVersionCode(), 25);
      expect(
        await ApiAppReleaseSource(
          api,
          field: ApiAppReleaseSource.iosField,
        ).latestVersionCode(),
        9,
      );
    });

    test('0, or a server without the iPhone number, means no check', () async {
      for (final payload in <Map<String, Object?>>[
        {'android_version_code': 25, 'ios_build_number': 0},
        {'android_version_code': 25},
      ]) {
        expect(
          await ApiAppReleaseSource(
            _ReleaseApi(payload),
            field: ApiAppReleaseSource.iosField,
          ).latestVersionCode(),
          isNull,
        );
      }
    });
  });

  // iPhone: the App Store reports nothing, the admin's build number decides.
  group('AppUpdateController on iPhone', () {
    test('a larger build number in the admin offers the App Store', () async {
      final store = await _store();
      // 1.0.23 (9) is installed, 1.0.24 (10) is out.
      final release = _FakeRelease(latest: 10)..installed = 9;
      final updates = controller(
        const AppStoreUpdateGateway(),
        store,
        release: release,
      );
      await updates.checkIfDue();
      expect(updates.state.stage, AppUpdateStage.offer);
      expect(updates.state.versionCode, 10);
      expect(updates.state.viaStore, isTrue);
      expect(updates.state.mandatory, isFalse);
      expect(updates.state.hidden, isFalse);
    });

    test('the same build, or 0 in the admin, shows nothing', () async {
      for (final latest in <int?>[9, 8, null]) {
        final release = _FakeRelease(latest: latest)..installed = 9;
        final updates = controller(
          const AppStoreUpdateGateway(),
          await _store(),
          release: release,
        );
        await updates.checkIfDue();
        expect(updates.state.stage, AppUpdateStage.none, reason: '$latest');
      }
    });

    test('«Позже» hides it for three days, as on Android', () async {
      final store = await _store();
      final release = _FakeRelease(latest: 10)..installed = 9;
      const gateway = AppStoreUpdateGateway();
      final updates = controller(gateway, store, release: release);
      await updates.checkIfDue();
      await updates.later();
      expect(updates.state.hidden, isTrue);

      now = now.add(const Duration(days: 2));
      final nextDay = controller(gateway, store, release: release);
      await nextDay.checkIfDue();
      expect(nextDay.state.stage, AppUpdateStage.offer);
      expect(nextDay.state.hidden, isTrue);

      now = now.add(const Duration(days: 1, minutes: 1));
      final later = controller(gateway, store, release: release);
      await later.checkIfDue();
      expect(later.state.hidden, isFalse);

      // A newer release ends the pause at once.
      await later.later();
      release.latest = 11;
      now = now.add(const Duration(hours: 1));
      final newer = controller(gateway, store, release: release);
      await newer.checkIfDue();
      expect(newer.state.versionCode, 11);
      expect(newer.state.hidden, isFalse);
    });

    test('the server is asked once in 30 minutes', () async {
      final store = await _store();
      final release = _FakeRelease(latest: 10)..installed = 9;
      const gateway = AppStoreUpdateGateway();
      await controller(gateway, store, release: release).checkIfDue();
      now = now.add(const Duration(minutes: 10));
      final relaunched = controller(gateway, store, release: release);
      await relaunched.checkIfDue();
      expect(release.asks, 1);
      expect(relaunched.state.stage, AppUpdateStage.offer);

      // Updated from the App Store meanwhile: the remembered offer is gone.
      release.installed = 10;
      final updated = controller(gateway, store, release: release);
      await updated.checkIfDue();
      expect(updated.state.stage, AppUpdateStage.none);
    });

    test('«Обновить в App Store» opens the store page', () async {
      final gateway = _FakeGateway(_info(available: false));
      final release = _FakeRelease(latest: 10)..installed = 9;
      final updates = controller(gateway, await _store(), release: release);
      await updates.checkIfDue();
      await updates.update();
      expect(gateway.storeOpens, 1);
      expect(gateway.starts, 0);
      expect(updates.state.hidden, isTrue);
    });
  });

  group('AppUpdateCard', () {
    Future<_FakeGateway> pumpCard(
      WidgetTester tester, {
      required PlayUpdateInfo? info,
      int mandatoryPriority = 0,
      AppReleaseSource? release,
      bool withTile = false,
      Locale locale = const Locale('ru'),
    }) async {
      final store = await _store();
      final gateway = _FakeGateway(info);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appUpdateProvider.overrideWith(
              (ref) => controller(
                gateway,
                store,
                mandatoryPriority: mandatoryPriority,
                release: release,
              ),
            ),
          ],
          child: MaterialApp(
            theme: IqroTheme.light(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Column(
                  children: <Widget>[
                    TextButton(
                      onPressed: () =>
                          ref.read(appUpdateProvider.notifier).checkIfDue(),
                      child: const Text('check'),
                    ),
                    const AppUpdateCard(),
                    if (withTile) const AppUpdateTile(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('check'));
      await tester.pumpAndSettle();
      return gateway;
    }

    testWidgets('a server build says it opens Google Play', (tester) async {
      final gateway = await pumpCard(
        tester,
        info: _info(available: false),
        release: _FakeRelease(latest: 7),
      );
      expect(find.text('Доступна новая версия IQRO'), findsOneWidget);
      expect(
        find.text(
          'Откроется страница IQRO в Google Play, там нажмите «Обновить».',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Открыть Google Play'));
      await tester.pumpAndSettle();
      expect(gateway.storeOpens, 1);
      expect(find.byKey(const ValueKey('app-update')), findsNothing);
    });

    for (final (code, text, button, later) in const [
      (
        'ru',
        'Откроется страница IQRO в App Store, там нажмите «Обновить».',
        'Обновить в App Store',
        'Позже',
      ),
      (
        'en',
        'The IQRO page opens in the App Store; tap “Update” there.',
        'Update in the App Store',
        'Later',
      ),
      (
        'ar',
        'ستُفتح صفحة IQRO في App Store، اضغط هناك على «تحديث».',
        'التحديث من App Store',
        'لاحقًا',
      ),
      (
        'tr',
        "App Store'da IQRO sayfası açılır; orada Güncelle düğmesine dokunun.",
        "App Store'da güncelle",
        'Daha sonra',
      ),
    ]) {
      testWidgets('on iPhone the card opens the App Store ($code)', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        PackageInfo.setMockInitialValues(
          appName: 'IQRO',
          packageName: 'forum.iqro.app',
          version: '1.0.23',
          buildNumber: '9',
          buildSignature: '',
        );
        final gateway = await pumpCard(
          tester,
          info: _info(available: false),
          release: _FakeRelease(latest: 10)..installed = 9,
          locale: Locale(code),
          withTile: true,
        );
        final card = find.byKey(const ValueKey('app-update'));
        final tile = find.byKey(const ValueKey('more-app-update'));
        expect(find.descendant(of: card, matching: find.text(text)), findsOne);
        expect(find.descendant(of: card, matching: find.text(later)), findsOne);
        expect(
          find.descendant(of: tile, matching: find.text(button)),
          findsOne,
        );
        expect(find.textContaining('Google Play'), findsNothing);
        if (code == 'ru') {
          expect(
            find.descendant(of: card, matching: find.text('У вас 1.0.23 (9)')),
            findsOne,
          );
        }
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.descendant(of: card, matching: find.text(button)),
        );
        await tester.pumpAndSettle();
        expect(gateway.storeOpens, 1);
        expect(gateway.starts, 0);
        expect(card, findsNothing);
        // More keeps the update until it is installed.
        expect(tile, findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('shows nothing outside Play', (tester) async {
      await pumpCard(tester, info: null);
      expect(find.byKey(const ValueKey('app-update')), findsNothing);
    });

    testWidgets('«Позже» hides the card', (tester) async {
      await pumpCard(tester, info: _info());
      expect(find.text('Доступна новая версия IQRO'), findsOneWidget);
      await tester.tap(find.text('Позже'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app-update')), findsNothing);
    });

    testWidgets('«Обновить», then «Перезапустить»', (tester) async {
      final gateway = await pumpCard(tester, info: _info());
      await tester.tap(find.text('Обновить'));
      // The loading bar never settles while Play downloads.
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.starts, 1);
      expect(find.text('Обновление загружается'), findsOneWidget);
      expect(find.byKey(const ValueKey('app-update-progress')), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      gateway.statuses.add(PlayInstallStatus.downloaded);
      await tester.pumpAndSettle();
      expect(find.text('Обновление загружено'), findsOneWidget);
      await tester.tap(find.text('Перезапустить'));
      await tester.pumpAndSettle();
      expect(gateway.completes, 1);
    });

    testWidgets('shows the installed version', (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'IQRO',
        packageName: 'forum.iqro.app',
        version: '1.0.5',
        buildNumber: '6',
        buildSignature: '',
      );
      await pumpCard(tester, info: _info());
      expect(find.text('У вас 1.0.5 (6)'), findsOneWidget);
    });

    testWidgets('More keeps the update after «Позже»', (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'IQRO',
        packageName: 'forum.iqro.app',
        version: '1.0.6',
        buildNumber: '7',
        buildSignature: '',
      );
      final gateway = await pumpCard(tester, info: _info(), withTile: true);
      final tile = find.byKey(const ValueKey('more-app-update'));
      expect(tile, findsOneWidget);
      expect(
        find.descendant(of: tile, matching: find.text('У вас 1.0.6 (7)')),
        findsOneWidget,
      );

      await tester.tap(find.text('Позже'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app-update')), findsNothing);
      expect(tile, findsOneWidget);

      await tester.tap(
        find.descendant(of: tile, matching: find.text('Обновить')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.starts, 1);
      expect(
        find.descendant(
          of: tile,
          matching: find.text('Обновление загружается'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('More shows nothing without an update', (tester) async {
      await pumpCard(tester, info: _info(available: false), withTile: true);
      expect(find.byKey(const ValueKey('more-app-update')), findsNothing);
    });

    testWidgets('a required update has no «Позже»', (tester) async {
      await pumpCard(tester, info: _info(priority: 5), mandatoryPriority: 4);
      expect(find.text('Обновить'), findsOneWidget);
      expect(find.text('Позже'), findsNothing);
    });
  });
}
