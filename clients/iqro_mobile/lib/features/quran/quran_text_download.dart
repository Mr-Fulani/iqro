import 'dart:convert';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/local_database.dart';
import '../../core/utils/json_helpers.dart';
import 'quran_repository.dart';

/// Brings the whole Quran text, and the reader's translation, onto the phone
/// after the first start with a network, so that any surah then opens
/// without one. The text is stored as the copies the readers already keep of
/// each surah they open, so nothing else has to know about the download.
///
/// The server answers the whole text in one request; an older server is asked
/// surah by surah, and that walk goes on from where it stopped.
class QuranTextDownload {
  QuranTextDownload({
    required ApiClient api,
    required LocalDatabase database,
    required QuranRepository repository,
    DateTime Function()? clock,
    this.pause = const Duration(milliseconds: 200),
  }) : _api = api,
       _database = database,
       _repository = repository,
       _clock = clock ?? DateTime.now;

  static const stateKey = 'quran_text_download_v1';
  static const surahCount = 114;

  /// How often a finished download asks whether the text has changed.
  static const checkInterval = Duration(hours: 24);

  final ApiClient _api;
  final LocalDatabase _database;
  final QuranRepository _repository;
  final DateTime Function() _clock;

  /// Between two surahs when the server is asked for them one by one.
  final Duration pause;

  Future<void>? _running;

  /// The cache entries the offline text consists of: cache maintenance keeps
  /// them however long ago they expired.
  static Set<String> cachePrefixes(Map<String, Object?>? state) {
    final translation = (state?['translation_id'] as num?)?.toInt() ?? 0;
    return <String>{
      'quran:${QuranRepository.edition}:',
      'quran:translations:catalog:',
      'quran:tafsirs:catalog:',
      if (translation > 0) 'quran:translations:$translation:surah:',
    };
  }

  /// Downloads what is missing or has changed on the server. With everything
  /// in place it asks the server nothing for [checkInterval]. Throws when
  /// the network fails; what was fetched until then is kept. [onTextReady]
  /// is told when the Arabic text has just come down, before the translation.
  Future<void> run({
    required String locale,
    int? preferredTranslation,
    void Function()? onTextReady,
  }) => _running ??= _run(
    locale,
    preferredTranslation,
    onTextReady,
  ).whenComplete(() => _running = null);

  Future<void> _run(
    String locale,
    int? preferredTranslation,
    void Function()? onTextReady,
  ) async {
    final stored =
        await _database.readDeviceState(stateKey) ?? const <String, Object?>{};
    final wanted = '$locale:${preferredTranslation ?? ''}';
    var text = _part(stored['text']);
    var translation = _part(stored['translation']);
    var translationId = (stored['translation_id'] as num?)?.toInt() ?? 0;
    final now = _clock().toUtc();
    final checkedAt = DateTime.tryParse('${stored['checked_at'] ?? ''}');
    if (text.next > surahCount &&
        translation.next > surahCount &&
        stored['wanted'] == wanted &&
        checkedAt != null &&
        now.difference(checkedAt).abs() < checkInterval) {
      return;
    }
    Future<void> save({bool checked = false}) =>
        _database.writeDeviceState(stateKey, <String, Object?>{
          'text': <String, Object?>{'version': text.version, 'next': text.next},
          'translation_id': translationId,
          'translation': <String, Object?>{
            'version': translation.version,
            'next': translation.next,
          },
          'wanted': checked ? wanted : stored['wanted'],
          'checked_at': checked ? now.toIso8601String() : stored['checked_at'],
        });

    const edition = QuranRepository.edition;
    final version = await _textVersion();
    if (text.version != version) text = (version: version, next: 1);
    if (text.next <= surahCount) {
      // The surah list and the juz, hizb and quarter marks the readers and
      // the jump menu need next to the text.
      await Future.wait<Object>(<Future<Object>>[
        _repository.surahs(forceRefresh: true),
        _repository.juz(forceRefresh: true),
        _repository.hizb(forceRefresh: true),
        _repository.rubElHizb(forceRefresh: true),
      ]);
      await _fill(
        from: text.next,
        wholePath: '/quran/editions/$edition/ayahs',
        surahPath: (surah) => '/quran/editions/$edition/surahs/$surah/ayahs',
        cacheKey: QuranRepository.ayahsCacheKey,
        maxAge: QuranRepository.ayahsMaxAge,
        everySurah: true,
        saved: (next) {
          text = (version: version, next: next);
          return save();
        },
      );
      onTextReady?.call();
    }

    // The translation the reader would show: the one chosen, else the first
    // in the interface language.
    final editions = await _repository.translationEditions(locale);
    // The reader shows a translation only once it has both lists.
    await _repository.tafsirEditions(locale);
    final chosen =
        editions
            .where((item) => item.sourceId == preferredTranslation)
            .firstOrNull ??
        editions.firstOrNull;
    if (chosen == null) {
      translationId = 0;
      translation = (version: '', next: surahCount + 1);
    } else {
      final id = chosen.sourceId;
      if (translationId != id || translation.version != chosen.version) {
        translationId = id;
        translation = (version: chosen.version, next: 1);
      }
      if (translation.next <= surahCount) {
        await _fill(
          from: translation.next,
          wholePath: '/quran/translations/$id/ayahs',
          surahPath: (surah) => '/quran/translations/$id/surahs/$surah',
          cacheKey: (surah) => QuranRepository.translationsCacheKey(id, surah),
          maxAge: QuranRepository.translationsMaxAge,
          everySurah: false,
          saved: (next) {
            translation = (version: chosen.version, next: next);
            return save();
          },
        );
      }
    }
    await save(checked: true);
  }

  Future<String> _textVersion() async {
    final payload = jsonMap(
      await _api.get(
        '/quran/editions/${QuranRepository.edition}',
        public: true,
      ),
    );
    final active = payload['active_version'];
    final version = active is Map ? active['version']?.toString() ?? '' : '';
    if (version.isEmpty) {
      throw const FormatException('The Quran edition has no version');
    }
    return version;
  }

  Future<void> _fill({
    required int from,
    required String wholePath,
    required String Function(int surah) surahPath,
    required String Function(int surah) cacheKey,
    required Duration maxAge,
    required bool everySurah,
    required Future<void> Function(int next) saved,
  }) async {
    try {
      final surahs = await _whole(wholePath);
      if (everySurah && surahs.length != surahCount) {
        throw const FormatException('The Quran text came back incomplete');
      }
      for (final entry in surahs.entries) {
        await _database.writeCache(
          cacheKey(entry.key),
          entry.value,
          maxAge: maxAge,
        );
      }
      await saved(surahCount + 1);
      return;
    } on ApiException catch (error) {
      // A server from before the whole-text address: surah by surah.
      if (error.statusCode != 404) rethrow;
    }
    for (var surah = from; surah <= surahCount; surah += 1) {
      final payload = await _api.get(surahPath(surah), public: true);
      if (everySurah && jsonResults(payload).isEmpty) {
        throw const FormatException('A surah came back empty');
      }
      await _database.writeCache(cacheKey(surah), payload, maxAge: maxAge);
      await saved(surah + 1);
      if (surah < surahCount) await Future<void>.delayed(pause);
    }
  }

  /// The rows of a whole-text address by surah. Megabytes of JSON are read
  /// off the main isolate, so the screen in front does not stutter.
  Future<Map<int, List<Object?>>> _whole(String path) async {
    final Response<List<int>> response;
    try {
      response = await _api.dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          extra: const <String, Object?>{'public': true},
        ),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
    return _decodeBySurah(response.data ?? const <int>[]);
  }
}

/// What a reader shows when its text is not on the phone: without a network
/// that is no failure, the text simply has not come down yet.
Widget quranTextError(
  BuildContext context,
  Object error, {
  required VoidCallback onRetry,
}) {
  final offline = error is ApiException && error.isOffline;
  return IqroAsyncError(
    title: offline
        ? context.l10n.quranTextNotDownloaded
        : context.l10n.noQuranData,
    message: offline
        ? context.l10n.quranTextDownloadsItself
        : context.l10n.networkError,
    onRetry: onRetry,
  );
}

typedef _Part = ({String version, int next});

_Part _part(Object? json) => json is Map
    ? (
        version: json['version']?.toString() ?? '',
        next: (json['next'] as num?)?.toInt() ?? 1,
      )
    : (version: '', next: 1);

Future<Map<int, List<Object?>>> _decodeBySurah(List<int> bytes) =>
    Isolate.run(() {
      final surahs = <int, List<Object?>>{};
      for (final row in jsonResults(jsonDecode(utf8.decode(bytes)))) {
        final surah = row is Map ? row['surah_number'] : null;
        if (surah is int) surahs.putIfAbsent(surah, () => <Object?>[]).add(row);
      }
      return surahs;
    });
