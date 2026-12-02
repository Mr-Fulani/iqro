import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/auth/auth_repository.dart';
import 'package:iqro_mobile/core/config/app_config.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/features/audio/audio_offline_repository.dart';
import 'package:iqro_mobile/features/audio/audio_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<(AudioRepository, _PagedCatalogApi)> createRepository({
    required Map<String, List<Map<String, Object?>>> catalogs,
    int serverPageSize = 100,
    bool repeatCursor = false,
    Map<String, Map<String, Object?>> documents = const {},
    void Function(Database database)? onDatabase,
    DateTime Function()? now,
  }) async {
    final sqlDatabase = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
    );
    addTearDown(sqlDatabase.close);
    onDatabase?.call(sqlDatabase);
    await sqlDatabase.execute('''
      CREATE TABLE cache_entries (
        cache_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        etag TEXT,
        updated_at TEXT NOT NULL,
        expires_at TEXT
      )
    ''');
    final accountScope = AccountScope.forTesting('account-a');
    final database = LocalDatabase.forTesting(
      sqlDatabase,
      accountScope: accountScope,
    );
    final api = _PagedCatalogApi(
      AuthRepository(config: _config, accountScope: accountScope),
      catalogs: catalogs,
      serverPageSize: serverPageSize,
      repeatCursor: repeatCursor,
      documents: documents,
    );
    final repository = AudioRepository(
      api: api,
      database: database,
      offline: AudioOfflineRepository(api: api, database: database),
      now: now,
    );
    return (repository, api);
  }

  test('loads every reciter page instead of only the first one', () async {
    final (repository, api) = await createRepository(
      catalogs: {
        '/reciters': List.generate(237, (index) => _reciter(index + 1)),
      },
    );

    final reciters = await repository.reciters();

    expect(reciters, hasLength(237));
    expect(reciters.last.slug, 'qf-237-reciter');
    expect(api.requests.map((query) => query['cursor']), <Object?>[
      null,
      'c100',
      'c200',
    ]);
    expect(api.requests.every((query) => query['page_size'] == 100), isTrue);

    // The merged catalog is cached, so a later read needs no more pages.
    expect(await repository.reciters(), hasLength(237));
    expect(api.requests, hasLength(3));
  });

  test('keeps recitation filters on every cursor page', () async {
    final (repository, api) = await createRepository(
      catalogs: {
        '/recitations': List.generate(
          130,
          (index) => _recitation(index + 1, reciterId: 'reciter-7'),
        ),
      },
    );

    final recitations = await repository.recitations(reciterId: 'reciter-7');

    expect(recitations, hasLength(130));
    expect(api.requests, hasLength(2));
    for (final query in api.requests) {
      expect(query['reciter_id'], 'reciter-7');
      expect(query['quran_edition'], 'madani-hafs');
    }
  });

  test('an app left open reads the catalog again after an hour', () async {
    var now = DateTime.utc(2026, 12, 2, 10);
    late Database sql;
    final (repository, api) = await createRepository(
      catalogs: {
        '/recitations': [_recitation(1, reciterId: 'reciter-7')],
      },
      onDatabase: (database) => sql = database,
      now: () => now,
    );

    await repository.recitations(reciterId: 'reciter-7');
    now = now.add(const Duration(minutes: 59));
    await repository.recitations(reciterId: 'reciter-7');
    expect(api.requests, hasLength(1));

    // A republished recitation (new timings) gets a new id; the old one must
    // not outlive the saved catalog in memory.
    now = now.add(const Duration(minutes: 2));
    // The saved copy expires on the same hour; drop it as the real clock would.
    await sql.delete('cache_entries');
    api.catalogs['/recitations'] = [_recitation(2, reciterId: 'reciter-7')];
    final fresh = await repository.recitations(reciterId: 'reciter-7');
    expect(fresh.single.id, _recitation(2, reciterId: 'reciter-7')['id']);
  });

  test('rejects a cursor that repeats instead of looping forever', () async {
    final (repository, _) = await createRepository(
      catalogs: {
        '/reciters': List.generate(30, (index) => _reciter(index + 1)),
      },
      serverPageSize: 10,
      repeatCursor: true,
    );

    await expectLater(repository.reciters(), throwsFormatException);
  });

  test('re-asks for an untimed surah sooner than for a timed one', () async {
    late Database sqlDatabase;
    final (repository, _) = await createRepository(
      catalogs: const {},
      documents: {
        '/recitations/untimed/surahs/2': _playback('untimed', segments: []),
        '/recitations/timed/surahs/2': _playback(
          'timed',
          segments: [
            <String, Object?>{
              'ayah_id': 'ayah-2-1',
              'surah_number': 2,
              'ayah_number': 1,
              'start_ms': 960,
              'end_ms': 6020,
            },
          ],
        ),
      },
      onDatabase: (database) => sqlDatabase = database,
    );

    await repository.playback(recitationId: 'untimed', surah: 2);
    await repository.playback(recitationId: 'timed', surah: 2);

    Future<Duration> cachedFor(String recitationId) async {
      final rows = await sqlDatabase.query(
        'cache_entries',
        where: 'cache_key = ?',
        whereArgs: ['audio:playback:$recitationId:surah:2'],
      );
      final row = rows.single;
      return DateTime.parse(
        row['expires_at']! as String,
      ).difference(DateTime.parse(row['updated_at']! as String));
    }

    expect(await cachedFor('untimed'), const Duration(hours: 12));
    expect(await cachedFor('timed'), const Duration(days: 7));
  });

  test('one ayah keeps its bounds without word timings', () async {
    // al-Husary's Muallim before the word backfill: the tajweed course
    // still plays the whole ayah.
    final (repository, _) = await createRepository(
      catalogs: const {},
      documents: {
        '/recitations/muallim/ayahs/89/2': <String, Object?>{
          'track': _playback('muallim', segments: [])['track'],
          'segment': <String, Object?>{
            'surah_number': 89,
            'ayah_number': 2,
            'start_ms': 3810,
            'end_ms': 8900,
            'words': <Object?>[],
          },
        },
      },
    );

    final playback = await repository.ayahPlayback(
      recitationId: 'muallim',
      surah: 89,
      ayah: 2,
    );

    expect(playback.start, const Duration(milliseconds: 3810));
    expect(playback.end, const Duration(milliseconds: 8900));
    expect(playback.words, isEmpty);
  });
}

Map<String, Object?> _playback(
  String recitationId, {
  required List<Map<String, Object?>> segments,
}) => <String, Object?>{
  'track': <String, Object?>{
    'id': 'track-$recitationId',
    'recitation_id': recitationId,
    'surah_number': 2,
    'duration_ms': 7031700,
    'asset': <String, Object?>{
      'url': 'https://media.iqro.forum/$recitationId/002.mp3',
    },
  },
  'segments': segments,
};

const _config = AppConfig(
  apiBaseUrl: 'https://iqro.forum',
  fallbackDownloadUrl: 'https://iqro.forum',
  environment: 'production',
);

Map<String, Object?> _reciter(int index) => <String, Object?>{
  'id': 'reciter-$index',
  'slug': 'qf-$index-reciter',
  'name_ar': 'قارئ $index',
  'name_en': 'Reciter $index',
  'name_ru': 'Чтец $index',
};

Map<String, Object?> _recitation(int index, {required String reciterId}) =>
    <String, Object?>{
      'id': 'recitation-$index',
      'code': 'qf-$index-murattal',
      'style': 'murattal',
      'reciter': <String, Object?>{'id': reciterId, 'name_en': 'Reciter'},
      'coverage': <String, Object?>{'surah_count': 114},
      'rights': <String, Object?>{'stream': true},
    };

class _PagedCatalogApi extends ApiClient {
  _PagedCatalogApi(
    AuthRepository auth, {
    required this.catalogs,
    required this.serverPageSize,
    required this.repeatCursor,
    this.documents = const {},
  }) : super(config: _config, authRepository: auth, locale: () => 'ru');

  final Map<String, List<Map<String, Object?>>> catalogs;
  final int serverPageSize;
  final bool repeatCursor;
  final Map<String, Map<String, Object?>> documents;
  final List<Map<String, Object?>> requests = <Map<String, Object?>>[];

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    bool public = false,
    String? etag,
    AccountScopeSnapshot? accountScope,
  }) async {
    final document = documents[path];
    if (document != null) return document;
    final items = catalogs[path];
    if (items == null) throw StateError('Unexpected GET $path');
    requests.add(Map<String, Object?>.of(query ?? const {}));
    final cursor = query?['cursor'] as String?;
    final offset = cursor == null ? 0 : int.parse(cursor.substring(1));
    final end = (offset + serverPageSize).clamp(0, items.length);
    final nextOffset = repeatCursor ? serverPageSize : end;
    return <String, Object?>{
      'next': end < items.length
          ? 'https://iqro.forum/api/v1$path?cursor=c$nextOffset'
                '&page_size=$serverPageSize'
          : null,
      'previous': null,
      'results': items.sublist(offset, end),
    };
  }
}
