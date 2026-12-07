import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/network/api_exception.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/features/quran/quran_repository.dart';
import 'package:iqro_mobile/features/quran/quran_text_download.dart';

const _edition = QuranRepository.edition;
const _wholeText = '/quran/editions/$_edition/ayahs';
const _wholeTranslation = '/quran/translations/45/ayahs';

void main() {
  late _Server server;
  late _Cache cache;
  late QuranRepository repository;
  late DateTime now;

  QuranTextDownload download() => QuranTextDownload(
    api: server,
    database: cache,
    repository: repository,
    clock: () => now,
    pause: Duration.zero,
  );

  setUp(() {
    server = _Server();
    cache = _Cache();
    repository = QuranRepository(api: server, database: cache);
    now = DateTime.utc(2026, 12, 7, 9);
  });

  test('one start with a network makes every surah open without one', () async {
    await download().run(locale: 'ru');

    // The text and the translation each came in one answer.
    expect(server.requests.where((path) => path.contains('/surahs/')), isEmpty);
    expect(
      server.requests,
      containsAll(<String>[_wholeText, _wholeTranslation]),
    );

    server.offline = true;
    final offline = QuranRepository(api: server, database: cache);
    for (final surah in <int>[1, 57, 114]) {
      final ayahs = await offline.ayahs(surah);
      expect(ayahs.single.textUthmani, 'نص $surah v1');
      final translation = await offline.translations(
        sourceId: 45,
        surah: surah,
      );
      expect(translation.single.text, 'Перевод 45 суры $surah');
    }
    expect(await offline.translationEditions('ru'), hasLength(2));
    expect(await offline.tafsirEditions('ru'), hasLength(1));
    expect((await offline.surahs()).surahs, hasLength(114));
    expect(await offline.juz(), isNotEmpty);
    expect(await offline.hizb(), isNotEmpty);
    expect(await offline.rubElHizb(), isNotEmpty);
  });

  test('a finished download asks the server nothing more that day', () async {
    var textReady = 0;
    await download().run(locale: 'ru', onTextReady: () => textReady += 1);
    expect(textReady, 1);
    server.requests.clear();

    // A new start of the app: nothing is remembered but what is stored.
    await download().run(locale: 'ru', onTextReady: () => textReady += 1);
    expect(textReady, 1);
    now = now.add(const Duration(hours: 23));
    await download().run(locale: 'ru');

    expect(server.requests, isEmpty);
  });

  test('a day later it asks only whether the text has changed', () async {
    await download().run(locale: 'ru');
    server.requests.clear();
    now = now.add(const Duration(hours: 25));

    await download().run(locale: 'ru');

    expect(server.requests, <String>[
      '/quran/editions/$_edition',
      // Their copies are a day old; the reader asks for them as often.
      '/quran/translations',
      '/quran/tafsirs',
    ]);
  });

  test('a text changed on the server is downloaded again', () async {
    await download().run(locale: 'ru');
    server
      ..textVersion = 'v2'
      ..requests.clear();
    now = now.add(const Duration(hours: 25));

    await download().run(locale: 'ru');

    expect(server.requests, contains(_wholeText));
    expect(server.requests, isNot(contains(_wholeTranslation)));
    server.offline = true;
    final ayahs = await QuranRepository(api: server, database: cache).ayahs(3);
    expect(ayahs.single.textUthmani, 'نص 3 v2');
  });

  test('a translation chosen later is downloaded on the next start', () async {
    await download().run(locale: 'ru');
    server.requests.clear();

    await download().run(locale: 'ru', preferredTranslation: 79);

    expect(server.requests, contains('/quran/translations/79/ayahs'));
    expect(server.requests, isNot(contains(_wholeText)));
    expect(
      QuranTextDownload.cachePrefixes(cache.state[QuranTextDownload.stateKey]),
      containsAll(<String>['quran:$_edition:', 'quran:translations:79:surah:']),
    );
  });

  test('an older server is asked surah by surah, and a break goes on from '
      'where it stopped', () async {
    server
      ..wholeText = false
      ..failAt = '/quran/editions/$_edition/surahs/40/ayahs';

    await expectLater(
      download().run(locale: 'ru'),
      throwsA(isA<ApiException>()),
    );

    expect(cache.entries, contains(QuranRepository.ayahsCacheKey(39)));
    expect(cache.entries, isNot(contains(QuranRepository.ayahsCacheKey(40))));

    server
      ..failAt = null
      ..requests.clear();
    await download().run(locale: 'ru');

    final surahs = server.requests
        .where((path) => path.startsWith('/quran/editions/$_edition/surahs/'))
        .toList();
    expect(surahs.first, '/quran/editions/$_edition/surahs/40/ayahs');
    expect(surahs, hasLength(114 - 39));
    expect(
      server.requests.where(
        (path) => path.startsWith('/quran/translations/45/surahs/'),
      ),
      hasLength(114),
    );

    server.requests.clear();
    await download().run(locale: 'ru');
    expect(server.requests, isEmpty);

    server.offline = true;
    final offline = QuranRepository(api: server, database: cache);
    expect((await offline.ayahs(99)).single.textUthmani, 'نص 99 v1');
  });

  test('without a network nothing is marked as downloaded', () async {
    server.offline = true;

    await expectLater(
      download().run(locale: 'ru'),
      throwsA(isA<ApiException>()),
    );
    await expectLater(repository.ayahs(57), throwsA(isA<ApiException>()));

    server.offline = false;
    await download().run(locale: 'ru');
    server.offline = true;
    expect(
      await QuranRepository(api: server, database: cache).ayahs(57),
      hasLength(1),
    );
  });
}

Map<String, Object?> _ayah(int surah, String version) => <String, Object?>{
  'id': 'ayah-$surah',
  'edition_code': _edition,
  'content_version': version,
  'surah_number': surah,
  'number': 1,
  'text_uthmani': 'نص $surah $version',
  'juz_number': 1,
  'hizb_number': 1,
  'rub_el_hizb_number': 1,
  'pages': <int>[1],
};

Map<String, Object?> _translation(int source, int surah) => <String, Object?>{
  'verse_key': '$surah:1',
  'surah_number': surah,
  'ayah_number': 1,
  'text': 'Перевод $source суры $surah',
  'foot_notes': const <Object?>[],
};

List<Object?> _division() => <Object?>[
  <String, Object?>{
    'number': 1,
    'start_ayah': <String, Object?>{'id': 'a', 'surah': 1, 'number': 1},
    'end_ayah': <String, Object?>{'id': 'b', 'surah': 2, 'number': 141},
    'start_page': 1,
    'end_page': 21,
  },
];

/// The server as the app sees it: the JSON addresses through [get], the
/// whole-text addresses through [dio].
class _Server implements ApiClient {
  _Server() {
    dio.httpClientAdapter = _Adapter(this);
  }

  final requests = <String>[];
  var textVersion = 'v1';
  var wholeText = true;
  var offline = false;
  String? failAt;

  @override
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://iqro.test/api/v1'));

  Object? answer(String path) {
    requests.add(path);
    if (offline || path == failAt) {
      throw const ApiException(message: 'No network');
    }
    final surahAyahs = RegExp(
      '^/quran/editions/$_edition/surahs/(\\d+)/ayahs\$',
    ).firstMatch(path);
    final surahTranslation = RegExp(
      r'^/quran/translations/(\d+)/surahs/(\d+)$',
    ).firstMatch(path);
    final wholeTranslation = RegExp(
      r'^/quran/translations/(\d+)/ayahs$',
    ).firstMatch(path);
    if (path == '/quran/editions/$_edition') {
      return <String, Object?>{
        'code': _edition,
        'active_version': <String, Object?>{'version': textVersion},
      };
    }
    if (path == '/quran/editions/$_edition/surahs') {
      return <Object?>[
        for (var number = 1; number <= 114; number += 1)
          <String, Object?>{
            'id': 'surah-$number',
            'number': number,
            'name_ar': 'سورة',
            'name_en': 'Surah $number',
            'name_ru': 'Сура $number',
            'revelation_type': 'meccan',
            'ayah_count': 1,
            'first_page': 1,
          },
      ];
    }
    if (path.startsWith('/quran/editions/$_edition/') &&
        const <String>{
          'juz',
          'hizb',
          'rub-el-hizb',
        }.contains(path.split('/').last)) {
      return _division();
    }
    if (path == '/quran/translations') {
      return <Object?>[
        for (final source in <int>[45, 79])
          <String, Object?>{
            'source_id': source,
            'language_code': 'ru',
            'name': 'Перевод $source',
            'author_name': 'Автор',
            'active_version': <String, Object?>{
              'sync_sequence': 1,
              'published_at': '2026-10-21T00:00:00Z',
            },
          },
      ];
    }
    if (path == '/quran/tafsirs') {
      return <Object?>[
        <String, Object?>{
          'source_id': 170,
          'language_code': 'ru',
          'name': 'Тафсир',
          'author_name': 'Автор',
        },
      ];
    }
    if (surahAyahs != null) {
      return <Object?>[_ayah(int.parse(surahAyahs.group(1)!), textVersion)];
    }
    if (surahTranslation != null) {
      return <Object?>[
        _translation(
          int.parse(surahTranslation.group(1)!),
          int.parse(surahTranslation.group(2)!),
        ),
      ];
    }
    if (!wholeText) {
      throw const ApiException(message: 'Not found', statusCode: 404);
    }
    if (path == _wholeText) {
      return <Object?>[
        for (var surah = 1; surah <= 114; surah += 1) _ayah(surah, textVersion),
      ];
    }
    if (wholeTranslation != null) {
      return <Object?>[
        for (var surah = 1; surah <= 114; surah += 1)
          _translation(int.parse(wholeTranslation.group(1)!), surah),
      ];
    }
    throw StateError('Unexpected request: $path');
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    bool public = false,
    String? etag,
    AccountScopeSnapshot? accountScope,
  }) async {
    expect(public, isTrue);
    return answer(path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.server);

  final _Server server;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.extra['public'], isTrue);
    final path = options.uri.path.substring('/api/v1'.length);
    try {
      return ResponseBody.fromBytes(
        utf8.encode(jsonEncode(server.answer(path))),
        200,
      );
    } on ApiException catch (error) {
      if (error.statusCode == null) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: error.message,
        );
      }
      return ResponseBody.fromBytes(const <int>[], error.statusCode!);
    }
  }

  @override
  void close({bool force = false}) {}
}

class _Cache implements LocalDatabase {
  @override
  final accountScope = AccountScope.forTesting();
  final entries = <String, CachedValue>{};
  final state = <String, Map<String, Object?>>{};

  @override
  Future<CachedValue?> readCache(String key) async => entries[key];

  @override
  Future<void> writeCache(
    String key,
    Object? value, {
    String? etag,
    Duration maxAge = const Duration(minutes: 5),
  }) async {
    final now = DateTime.now().toUtc();
    entries[key] = CachedValue(
      // As the database keeps it: through JSON.
      value: jsonDecode(jsonEncode(value)),
      updatedAt: now,
      // Expired at once: a surah must open offline from a copy of any age.
      expiresAt: now.subtract(const Duration(days: 1)),
    );
  }

  @override
  Future<Map<String, Object?>?> readDeviceState(String key) async => state[key];

  @override
  Future<void> writeDeviceState(String key, Map<String, Object?> value) async {
    state[key] = Map<String, Object?>.from(
      jsonDecode(jsonEncode(value)) as Map,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
