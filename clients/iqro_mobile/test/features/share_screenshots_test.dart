// Screenshots of "Share IQRO" for docs/guides/share-app: the screen shows the
// link that opens the store fitting the receiver's phone.
//
//   flutter test test/features/share_screenshots_test.dart \
//     --dart-define=SCREENSHOT_DIR=/tmp/shots
//
// Real fonts come from the Flutter SDK (Roboto, Material icons) and macOS.
// Without SCREENSHOT_DIR the test is skipped: CI checks behaviour elsewhere.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/providers.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/auth/auth_repository.dart';
import 'package:iqro_mobile/core/auth/auth_session.dart';
import 'package:iqro_mobile/core/config/app_config.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/notifications/notification_gateway.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/share/share_repository.dart';
import 'package:iqro_mobile/features/share/share_screen.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _directory = String.fromEnvironment('SCREENSHOT_DIR');
const _size = Size(1080, 2340); // Redmi Note 7
const _pixelRatio = 2.75;
final _boundary = GlobalKey();

const _config = AppConfig(
  apiBaseUrl: 'https://iqro.forum',
  fallbackDownloadUrl: 'https://iqro.forum/download',
  environment: 'production',
);

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      final bytes = File(file).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await family('Roboto', <String>[
    for (final weight in ['Regular', 'Medium', 'Bold'])
      '$material/Roboto-$weight.ttf',
  ]);
  await family('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await family('serif', <String>[
    '/System/Library/Fonts/Supplemental/Georgia.ttf',
    '/System/Library/Fonts/Supplemental/Georgia Bold.ttf',
  ]);
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    if (_directory.isNotEmpty) await _loadFonts();
  });

  for (final locale in <String>['ru', 'en']) {
    testWidgets('share screen in $locale', (tester) async {
      tester.view
        ..physicalSize = _size
        ..devicePixelRatio = _pixelRatio
        ..padding = const FakeViewPadding(top: 66);
      addTearDown(tester.view.reset);
      final raw = (await tester.runAsync(
        () => databaseFactoryFfi.openDatabase(inMemoryDatabasePath),
      ))!;
      addTearDown(() => tester.runAsync(raw.close));
      final scope = AccountScope.forTesting('guest');
      final database = LocalDatabase.forTesting(raw, accountScope: scope);
      final auth = AuthRepository(config: _config, accountScope: scope);
      final session = _ShotSessionController(
        auth,
        NotificationGateway(database: database),
      );
      final repository = _FallbackShareRepository(
        api: ApiClient(
          config: _config,
          authRepository: auth,
          locale: () => locale,
        ),
        database: database,
        auth: auth,
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: _boundary,
          child: ProviderScope(
            overrides: <Override>[
              localDatabaseProvider.overrideWithValue(database),
              sessionProvider.overrideWith((ref) => session),
              shareRepositoryProvider.overrideWithValue(repository),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(locale),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: IqroTheme.light(),
              home: const ShareScreen(),
            ),
          ),
        ),
      );
      for (var index = 0; index < 3; index++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('https://iqro.forum/download'), findsOneWidget);
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _pixelRatio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      File('$_directory/share-$locale.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!);
      expect(tester.takeException(), isNull);
    }, skip: _directory.isEmpty);
  }
}

class _ShotSessionController extends SessionController {
  _ShotSessionController(AuthRepository auth, NotificationGateway notifications)
    : super(auth, notifications, () => 'ru') {
    state = AsyncValue<AuthSession?>.data(
      AuthSession(
        accessToken: 'access',
        refreshToken: 'refresh',
        accessExpiresAt: DateTime.utc(2035),
        refreshExpiresAt: DateTime.utc(2036),
        bootstrapGeneration: 1,
        userId: 'guest',
        userStatus: 'guest',
        deviceId: 'device',
      ),
    );
  }

  @override
  Future<void> initialize() async {}
}

/// No campaign on the server, as in production today: the built-in link is shared.
class _FallbackShareRepository extends ShareRepository {
  _FallbackShareRepository({
    required super.api,
    required super.database,
    required super.auth,
  }) : super(config: _config);

  @override
  Future<ShareExperience> experience({
    required String locale,
    required String fallbackTitle,
    required String fallbackMessage,
    required String fallbackCta,
    AccountScopeSnapshot? accountScope,
  }) async => ShareExperience(
    title: fallbackTitle,
    message: fallbackMessage,
    ctaLabel: fallbackCta,
    url: _config.fallbackDownloadUrl,
    remote: false,
  );

  @override
  Future<ReferralSummary?> summary(
    String? campaignKey, {
    AccountScopeSnapshot? accountScope,
  }) async => null;
}
