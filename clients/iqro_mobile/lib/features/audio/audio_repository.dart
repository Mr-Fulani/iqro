import '../../core/network/api_client.dart';
import '../../core/storage/local_database.dart';
import '../../core/utils/json_helpers.dart';
import 'audio_models.dart';
import 'audio_offline_repository.dart';

class AudioRepository {
  AudioRepository({
    required ApiClient api,
    required LocalDatabase database,
    required AudioOfflineRepository offline,
    String Function()? preferredQuality,
    DateTime Function()? now,
  }) : _api = api,
       _database = database,
       _offline = offline,
       _preferredQuality = preferredQuality ?? _automaticQuality,
       _now = now ?? DateTime.now;

  final ApiClient _api;
  final LocalDatabase _database;
  final AudioOfflineRepository _offline;
  final String Function() _preferredQuality;
  final DateTime Function() _now;
  // A republished recitation (new timings) gets a new id; an app left open must
  // not keep the old one longer than the saved catalog lives.
  final Map<String, ({List<Recitation> items, DateTime loadedAt})>
  _recitationMemory = {};
  // Backend max_page_size for /reciters and /recitations.
  static const _catalogPageSize = 100;
  static const _maxCatalogPages = 50;
  // New reciters reach the app within this; a saved catalog still opens offline.
  static const _catalogMaxAge = Duration(hours: 1);
  final Map<String, SurahPlayback> _playbackMemory = {};

  void clearPlaybackCache() => _playbackMemory.clear();

  Future<List<Reciter>> reciters({bool forceRefresh = false}) async {
    // v3 drops caches that held only the first cursor page of the catalog.
    const key = 'audio:reciters:v3';
    final cached = await _database.readCache(key);
    if (!forceRefresh && cached?.isFresh == true) {
      return parseReciters(cached!.value);
    }
    try {
      final payload = await _getAllPages(
        '/reciters',
        const <String, Object?>{},
      );
      await _database.writeCache(key, payload, maxAge: _catalogMaxAge);
      return parseReciters(payload);
    } on Object {
      if (!forceRefresh && cached != null) return parseReciters(cached.value);
      rethrow;
    }
  }

  Future<Recitation?> recitationFor(String reciterId) async {
    final items = await recitations(reciterId: reciterId);
    final candidates = items
        .where((item) => item.supports(AudioRecitationRole.listening))
        .toList(growable: false);
    if (candidates.isEmpty) return null;
    final murattal = candidates.where((item) => item.style == 'murattal');
    return (murattal.isEmpty ? candidates : murattal).first;
  }

  Future<List<Recitation>> recitationsForRole(
    AudioRecitationRole role, {
    bool forceRefresh = false,
  }) async {
    final items = await recitations(forceRefresh: forceRefresh);
    return items.where((item) => item.supports(role)).toList(growable: false);
  }

  Future<List<Recitation>> recitationsForReciters(
    Iterable<String> reciterIds,
  ) async {
    final groups = await Future.wait(
      reciterIds.toSet().map((id) => recitations(reciterId: id)),
    );
    final variants = <String, Recitation>{};
    for (final recitation in groups.expand((items) => items)) {
      final current = variants[recitation.style];
      if (current == null ||
          _recitationRank(recitation) > _recitationRank(current)) {
        variants[recitation.style] = recitation;
      }
    }
    final result = variants.values.toList(growable: false);
    result.sort(
      (left, right) =>
          _styleRank(left.style).compareTo(_styleRank(right.style)),
    );
    return result;
  }

  Future<List<Recitation>> recitations({
    String? reciterId,
    bool forceRefresh = false,
  }) async {
    final suffix = reciterId == null ? 'all' : 'reciter:$reciterId';
    // Keep recitation availability in sync with the refreshed reciter catalog.
    final key = 'audio:recitations:v3:madani-hafs:$suffix';
    if (!forceRefresh) {
      final memory = _recitationMemory[key];
      if (memory != null &&
          _now().difference(memory.loadedAt) < _catalogMaxAge) {
        return memory.items;
      }
    }
    final cached = await _database.readCache(key);
    if (!forceRefresh && cached?.isFresh == true) {
      return _remember(key, _parseRecitations(cached!.value));
    }
    try {
      final payload = await _getAllPages('/recitations', <String, Object?>{
        'reciter_id': ?reciterId,
        'quran_edition': 'madani-hafs',
      });
      await _database.writeCache(key, payload, maxAge: _catalogMaxAge);
      return _remember(key, _parseRecitations(payload));
    } on Object {
      if (cached != null) {
        return _remember(key, _parseRecitations(cached.value));
      }
      rethrow;
    }
  }

  List<Recitation> _remember(String key, List<Recitation> items) {
    _recitationMemory[key] = (items: items, loadedAt: _now());
    return items;
  }

  /// Follows the cursor so catalogs larger than one page are not truncated.
  /// The merged payload keeps the paginated shape for the cache parsers.
  Future<Map<String, Object?>> _getAllPages(
    String path,
    Map<String, Object?> query,
  ) async {
    final results = <Object?>[];
    final cursors = <String>{};
    String? cursor;
    for (var page = 0; page < _maxCatalogPages; page += 1) {
      final payload = await _api.get(
        path,
        query: <String, Object?>{
          ...query,
          'page_size': _catalogPageSize,
          'cursor': ?cursor,
        },
        public: true,
      );
      results.addAll(jsonResults(payload));
      final next = payload is Map ? payload['next'] : null;
      if (next == null) {
        return <String, Object?>{
          'next': null,
          'previous': null,
          'results': results,
        };
      }
      final nextCursor = next is String
          ? Uri.tryParse(next)?.queryParameters['cursor']
          : null;
      if (nextCursor == null || nextCursor.isEmpty) {
        throw FormatException('Audio pagination link is invalid: $path');
      }
      if (!cursors.add(nextCursor)) {
        throw FormatException('Audio pagination cursor repeated: $path');
      }
      cursor = nextCursor;
    }
    throw FormatException('Audio pagination exceeds the safe limit: $path');
  }

  Future<AudioTrack?> track({
    required String reciterId,
    required int surah,
  }) async {
    final recitation = await recitationFor(reciterId);
    if (recitation == null) return null;
    final result = await playback(recitationId: recitation.id, surah: surah);
    return result.track.url.isEmpty ? null : result.track;
  }

  Future<SurahPlayback> playback({
    required String recitationId,
    required int surah,
    bool forceRefresh = false,
  }) async {
    final offline = await _offline.activePlayback(
      recitationId: recitationId,
      surah: surah,
    );
    if (offline != null) return offline;
    final key = 'audio:playback:$recitationId:surah:$surah';
    if (!forceRefresh) {
      final memory = _playbackMemory.remove(key);
      if (memory != null) {
        _playbackMemory[key] = memory;
        return memory.withPreferredQuality(_preferredQuality());
      }
    }
    final cached = await _database.readCache(key);
    if (!forceRefresh && cached?.isFresh == true) {
      return _rememberPlayback(
        key,
        SurahPlayback.fromJson(jsonMap(cached!.value)),
      ).withPreferredQuality(_preferredQuality());
    }
    try {
      final payload = await _api.get(
        '/recitations/$recitationId/surahs/$surah',
        public: true,
      );
      final playback = SurahPlayback.fromJson(jsonMap(payload));
      // Ayah timings can be added to published audio later (MP3Quran imports),
      // so an untimed surah is asked for again as often as the catalog is.
      await _database.writeCache(
        key,
        payload,
        maxAge: playback.segments.isEmpty
            ? const Duration(hours: 12)
            : const Duration(days: 7),
      );
      return _rememberPlayback(
        key,
        playback,
      ).withPreferredQuality(_preferredQuality());
    } on Object {
      if (cached != null) {
        return _rememberPlayback(
          key,
          SurahPlayback.fromJson(jsonMap(cached.value)),
        ).withPreferredQuality(_preferredQuality());
      }
      rethrow;
    }
  }

  /// The word timings of one ayah, asked for when a tajweed card opens.
  Future<AyahPlayback> ayahPlayback({
    required String recitationId,
    required int surah,
    required int ayah,
  }) async {
    final payload = await _api.get(
      '/recitations/$recitationId/ayahs/$surah/$ayah',
      public: true,
    );
    final playback = AyahPlayback.fromJson(jsonMap(payload));
    return AyahPlayback(
      track: playback.track.withPreferredQuality(_preferredQuality()),
      words: playback.words,
      start: playback.start,
      end: playback.end,
    );
  }

  SurahPlayback _rememberPlayback(String key, SurahPlayback value) {
    _playbackMemory.remove(key);
    _playbackMemory[key] = value;
    while (_playbackMemory.length > 3) {
      _playbackMemory.remove(_playbackMemory.keys.first);
    }
    return value;
  }
}

String _automaticQuality() => 'auto';

List<Recitation> _parseRecitations(Object? payload) {
  final items = jsonResults(payload)
      .whereType<Map>()
      .map((item) => Recitation.fromJson(Map<String, Object?>.from(item)))
      .where(
        (item) =>
            item.id.isNotEmpty &&
            item.reciter.id.isNotEmpty &&
            item.streamAllowed &&
            item.surahCount > 0,
      )
      .toList(growable: false);
  items.sort((left, right) {
    final leftRank = _recitationRank(left);
    final rightRank = _recitationRank(right);
    final rank = rightRank.compareTo(leftRank);
    if (rank != 0) return rank;
    return left.reciter.nameEn.compareTo(right.reciter.nameEn);
  });
  return items;
}

int _recitationRank(Recitation item) {
  return (item.timingsAvailable ? 10000 : 0) +
      item.surahCount * 10 +
      (item.style == 'murattal' ? 5 : 0) +
      (item.code.startsWith('qf-7-') ? 2 : 0);
}

int _styleRank(String style) => switch (style) {
  'murattal' => 0,
  'mujawwad' => 1,
  'muallim' => 2,
  _ => 3,
};
