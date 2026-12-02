import '../../core/utils/json_helpers.dart';

enum AudioRecitationRole { listening, ayahPlayback, memorization }

class RecitationCapabilities {
  const RecitationCapabilities({
    required this.listen,
    required this.ayahPlayback,
    required this.memorization,
    required this.offline,
  });

  factory RecitationCapabilities.fromJson(
    Map<String, Object?> json, {
    required bool legacyListen,
    required bool legacyTimed,
    required bool legacyOffline,
  }) {
    return RecitationCapabilities(
      listen: json.containsKey('listen')
          ? json['listen'] == true
          : legacyListen,
      ayahPlayback: json.containsKey('ayah_playback')
          ? json['ayah_playback'] == true
          : legacyTimed,
      memorization: json.containsKey('memorization')
          ? json['memorization'] == true
          : legacyTimed,
      offline: json.containsKey('offline')
          ? json['offline'] == true
          : legacyOffline,
    );
  }

  final bool listen;
  final bool ayahPlayback;
  final bool memorization;
  final bool offline;

  bool supports(AudioRecitationRole role) => switch (role) {
    AudioRecitationRole.listening => listen,
    AudioRecitationRole.ayahPlayback => ayahPlayback,
    AudioRecitationRole.memorization => memorization,
  };
}

class RecitationCoverage {
  const RecitationCoverage({
    required this.trackCount,
    required this.surahCount,
    required this.expectedAyahs,
    required this.timedAyahs,
    required this.complete,
    required this.timingsComplete,
    this.surahNumbers = const <int>[],
    this.untimedSurahNumbers = const <int>[],
  });

  factory RecitationCoverage.fromJson(Map<String, Object?> json) {
    final numbers = json['surah_numbers'];
    final untimed = json['untimed_surah_numbers'];
    return RecitationCoverage(
      trackCount: (json['track_count'] as num?)?.toInt() ?? 0,
      surahCount: (json['surah_count'] as num?)?.toInt() ?? 0,
      expectedAyahs: (json['expected_ayahs'] as num?)?.toInt() ?? 0,
      timedAyahs: (json['timed_ayahs'] as num?)?.toInt() ?? 0,
      complete: json['complete'] == true,
      timingsComplete: json['timings_complete'] == true,
      surahNumbers: numbers is List
          ? List<int>.unmodifiable(
              numbers.whereType<num>().map((item) => item.toInt()),
            )
          : const <int>[],
      untimedSurahNumbers: untimed is List
          ? List<int>.unmodifiable(
              untimed.whereType<num>().map((item) => item.toInt()),
            )
          : const <int>[],
    );
  }

  final int trackCount;
  final int surahCount;
  final int expectedAyahs;
  final int timedAyahs;
  final bool complete;
  final bool timingsComplete;

  /// Surahs that play whole: the source timed another recording of them.
  final List<int> untimedSurahNumbers;

  /// The surahs this recitation holds; empty when an older API left it out.
  final List<int> surahNumbers;
}

class Reciter {
  const Reciter({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.nameRu,
    required this.nameTr,
    required this.biographyAr,
    required this.biographyEn,
    required this.biographyRu,
    required this.biographyTr,
    this.portraitUrl,
    this.portraitThumbnailUrl,
    this.countryCode,
  });

  factory Reciter.fromJson(Map<String, Object?> json) {
    return Reciter(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameAr: json['name_ar']?.toString() ?? '',
      nameEn: json['name_en']?.toString() ?? '',
      nameRu: json['name_ru']?.toString() ?? '',
      nameTr: json['name_tr']?.toString() ?? '',
      biographyAr: json['biography_ar']?.toString() ?? '',
      biographyEn: json['biography_en']?.toString() ?? '',
      biographyRu: json['biography_ru']?.toString() ?? '',
      biographyTr: json['biography_tr']?.toString() ?? '',
      portraitUrl: json['portrait_url']?.toString(),
      portraitThumbnailUrl: json['portrait_thumbnail_url']?.toString(),
      countryCode: json['country_code']?.toString(),
    );
  }

  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String nameRu;
  final String nameTr;
  final String biographyAr;
  final String biographyEn;
  final String biographyRu;
  final String biographyTr;

  /// The 640 px copy of the portrait, the original until the copies exist.
  final String? portraitUrl;

  /// The 320 px copy for small avatars.
  final String? portraitThumbnailUrl;
  final String? countryCode;

  Reciter withPortraitUrl(String? value, {String? thumbnailUrl}) => Reciter(
    id: id,
    slug: slug,
    nameAr: nameAr,
    nameEn: nameEn,
    nameRu: nameRu,
    nameTr: nameTr,
    biographyAr: biographyAr,
    biographyEn: biographyEn,
    biographyRu: biographyRu,
    biographyTr: biographyTr,
    portraitUrl: value,
    portraitThumbnailUrl: thumbnailUrl,
    countryCode: countryCode,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'slug': slug,
    'name_ar': nameAr,
    'name_en': nameEn,
    'name_ru': nameRu,
    'name_tr': nameTr,
    'biography_ar': biographyAr,
    'biography_en': biographyEn,
    'biography_ru': biographyRu,
    'biography_tr': biographyTr,
    'portrait_url': portraitUrl,
    'portrait_thumbnail_url': portraitThumbnailUrl,
    'country_code': countryCode,
  };

  String nameFor(String locale) {
    if (locale == 'ar' && nameAr.isNotEmpty) return nameAr;
    if (locale == 'ru' && nameRu.isNotEmpty) return nameRu;
    if (locale == 'tr' && nameTr.isNotEmpty) return nameTr;
    return nameEn.isNotEmpty ? nameEn : nameAr;
  }

  String biographyFor(String locale) {
    if (locale == 'ar' && biographyAr.isNotEmpty) return biographyAr;
    if (locale == 'ru' && biographyRu.isNotEmpty) return biographyRu;
    if (locale == 'tr' && biographyTr.isNotEmpty) return biographyTr;
    return biographyEn;
  }
}

class Recitation {
  const Recitation({
    required this.id,
    required this.code,
    required this.reciter,
    required this.style,
    required this.timingsAvailable,
    required this.surahCount,
    required this.streamAllowed,
    required this.offlineDownloadAllowed,
    this.timingsComplete = false,
    this.capabilities,
    this.coverage,
    this.teachingDefault = false,
    this.riwayah = '',
  });

  factory Recitation.fromJson(Map<String, Object?> json) {
    final reciterJson = json['reciter'] is Map
        ? Map<String, Object?>.from(json['reciter']! as Map)
        : const <String, Object?>{};
    final timings = json['timings'] is Map
        ? Map<String, Object?>.from(json['timings']! as Map)
        : const <String, Object?>{};
    final coverage = json['coverage'] is Map
        ? Map<String, Object?>.from(json['coverage']! as Map)
        : const <String, Object?>{};
    final rights = json['rights'] is Map
        ? Map<String, Object?>.from(json['rights']! as Map)
        : const <String, Object?>{};
    final capabilitiesJson = json['capabilities'] is Map
        ? Map<String, Object?>.from(json['capabilities']! as Map)
        : const <String, Object?>{};
    final edition = json['quran_edition'] is Map
        ? Map<String, Object?>.from(json['quran_edition']! as Map)
        : const <String, Object?>{};
    return Recitation(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      reciter: Reciter.fromJson(reciterJson),
      style: json['style']?.toString() ?? 'murattal',
      timingsAvailable: timings['available'] == true,
      timingsComplete: timings['complete'] == true,
      surahCount: (coverage['surah_count'] as num?)?.toInt() ?? 0,
      streamAllowed: rights['stream'] != false,
      offlineDownloadAllowed: rights['offline_download'] == true,
      capabilities: RecitationCapabilities.fromJson(
        capabilitiesJson,
        legacyListen:
            rights['stream'] != false &&
            ((coverage['surah_count'] as num?)?.toInt() ?? 0) > 0,
        legacyTimed:
            timings['available'] == true && timings['complete'] == true,
        legacyOffline: rights['offline_download'] == true,
      ),
      coverage: RecitationCoverage.fromJson(coverage),
      teachingDefault: json['teaching_default'] == true,
      riwayah: edition['riwayah']?.toString().trim() ?? '',
    );
  }

  final String id;
  final String code;
  final Reciter reciter;
  final String style;
  final bool timingsAvailable;

  /// Every ayah of the Quran edition has a verified timing.
  final bool timingsComplete;
  final int surahCount;
  final bool streamAllowed;
  final bool offlineDownloadAllowed;
  final RecitationCapabilities? capabilities;
  final RecitationCoverage? coverage;

  /// The catalog's teaching reciter: what the Mushaf, Memorization and the
  /// courses play until the user picks one. The Audio tab ignores it.
  final bool teachingDefault;

  /// The edition's transmission, as "Hafs 'an Asim"; empty in older catalogs.
  final String riwayah;

  /// Listening recitations may hold only some surahs. Catalogs from before
  /// the surah list only ever held complete recitations.
  bool coversSurah(int surah) {
    final numbers = coverage?.surahNumbers ?? const <int>[];
    return numbers.isEmpty || numbers.contains(surah);
  }

  /// Whether ayah playback and memorization work in this surah. A recitation
  /// with those roles may still play some surahs only whole.
  bool timesSurah(int surah) =>
      !(coverage?.untimedSurahNumbers.contains(surah) ?? false);

  /// Mirrors the site's `supportsRecitationRole`: the server's capabilities
  /// decide, and they already keep listening-only recordings out of the ayah
  /// roles. Catalogs from before capabilities need complete timings.
  bool supports(AudioRecitationRole role) {
    final value = capabilities;
    if (value != null) return value.supports(role);
    return switch (role) {
      AudioRecitationRole.listening => streamAllowed && surahCount > 0,
      AudioRecitationRole.ayahPlayback ||
      AudioRecitationRole.memorization => timingsAvailable && timingsComplete,
    };
  }
}

class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.recitationId,
    required this.surah,
    required this.url,
    required this.duration,
    required this.offlineDownloadAllowed,
    this.renditionQuality,
    this.codec,
    this.bitrateKbps,
    this.renditions = const <AudioRendition>[],
  });

  factory AudioTrack.fromPlayback(Map<String, Object?> json) {
    final track = json['track'] is Map
        ? Map<String, Object?>.from(json['track']! as Map)
        : json;
    final asset = track['asset'] is Map
        ? Map<String, Object?>.from(track['asset']! as Map)
        : const <String, Object?>{};
    final rawRenditions = track['renditions'];
    if (rawRenditions != null &&
        (rawRenditions is! List || rawRenditions.any((item) => item is! Map))) {
      throw const FormatException('Audio renditions are invalid');
    }
    final renditions = rawRenditions is List
        ? rawRenditions
              .map(
                (item) => AudioRendition.fromJson(
                  Map<String, Object?>.from(item! as Map),
                ),
              )
              .where((item) => item.url.isNotEmpty)
              .toList(growable: false)
        : const <AudioRendition>[];
    final selectedQuality = track['selected_quality']?.toString();
    AudioRendition? selected;
    for (final rendition in renditions) {
      if ((selectedQuality != null && rendition.quality == selectedQuality) ||
          (selectedQuality == null && rendition.url == asset['url'])) {
        selected = rendition;
        break;
      }
    }
    selected ??= renditions.where((item) => item.isDefault).firstOrNull;
    return AudioTrack(
      id: track['id']?.toString() ?? '',
      recitationId: track['recitation_id']?.toString() ?? '',
      surah: (track['surah_number'] as num?)?.toInt() ?? 1,
      url: selected?.url ?? asset['url']?.toString() ?? '',
      duration: Duration(
        milliseconds: (track['duration_ms'] as num?)?.toInt() ?? 0,
      ),
      offlineDownloadAllowed: track['offline_download_allowed'] == true,
      renditionQuality: selected?.quality ?? selectedQuality,
      codec: selected?.codec ?? asset['codec']?.toString(),
      bitrateKbps:
          selected?.bitrateKbps ?? (asset['bitrate_kbps'] as num?)?.toInt(),
      renditions: List<AudioRendition>.unmodifiable(renditions),
    );
  }

  final String id;
  final String recitationId;
  final int surah;
  final String url;
  final Duration duration;
  final bool offlineDownloadAllowed;
  final String? renditionQuality;
  final String? codec;
  final int? bitrateKbps;
  final List<AudioRendition> renditions;

  AudioTrack withPreferredQuality(String preference) {
    if (renditions.isEmpty) return this;
    AudioRendition? selected;
    if (preference != 'auto') {
      selected = renditions
          .where((item) => item.quality == preference)
          .firstOrNull;
    }
    selected ??= renditions.where((item) => item.isDefault).firstOrNull;
    selected ??= renditions.first;
    return AudioTrack(
      id: id,
      recitationId: recitationId,
      surah: surah,
      url: selected.url,
      duration: duration,
      offlineDownloadAllowed: offlineDownloadAllowed,
      renditionQuality: selected.quality,
      codec: selected.codec,
      bitrateKbps: selected.bitrateKbps,
      renditions: renditions,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'recitation_id': recitationId,
    'surah_number': surah,
    'duration_ms': duration.inMilliseconds,
    'offline_download_allowed': offlineDownloadAllowed,
    'selected_quality': renditionQuality,
    'asset': <String, Object?>{
      'url': url,
      'codec': codec,
      'bitrate_kbps': bitrateKbps,
    },
    'renditions': renditions.map((item) => item.toJson()).toList(),
  };
}

class AudioRendition {
  const AudioRendition({
    required this.id,
    required this.quality,
    required this.isDefault,
    required this.url,
    required this.codec,
    required this.bitrateKbps,
  });

  factory AudioRendition.fromJson(Map<String, Object?> json) {
    final asset = json['asset'] is Map
        ? Map<String, Object?>.from(json['asset']! as Map)
        : const <String, Object?>{};
    return AudioRendition(
      id: json['id']?.toString() ?? '',
      quality: json['quality']?.toString() ?? '',
      isDefault: json['is_default'] == true,
      url: asset['url']?.toString() ?? '',
      codec: asset['codec']?.toString() ?? '',
      bitrateKbps: (asset['bitrate_kbps'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String quality;
  final bool isDefault;
  final String url;
  final String codec;
  final int bitrateKbps;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'quality': quality,
    'is_default': isDefault,
    'asset': <String, Object?>{
      'url': url,
      'codec': codec,
      'bitrate_kbps': bitrateKbps,
    },
  };
}

class AudioSegment {
  const AudioSegment({
    required this.ayahId,
    required this.surah,
    required this.ayah,
    required this.start,
    required this.end,
  });

  factory AudioSegment.fromJson(Map<String, Object?> json) {
    return AudioSegment(
      ayahId: json['ayah_id']?.toString() ?? '',
      surah: (json['surah_number'] as num?)?.toInt() ?? 0,
      ayah: (json['ayah_number'] as num?)?.toInt() ?? 0,
      start: Duration(milliseconds: (json['start_ms'] as num?)?.toInt() ?? 0),
      end: Duration(milliseconds: (json['end_ms'] as num?)?.toInt() ?? 0),
    );
  }

  final String ayahId;
  final int surah;
  final int ayah;
  final Duration start;
  final Duration end;

  Map<String, Object?> toJson() => <String, Object?>{
    'ayah_id': ayahId,
    'surah_number': surah,
    'ayah_number': ayah,
    'start_ms': start.inMilliseconds,
    'end_ms': end.inMilliseconds,
  };

  bool contains(Duration position) => position >= start && position < end;
}

class SurahPlayback {
  const SurahPlayback({required this.track, required this.segments});

  factory SurahPlayback.fromJson(Map<String, Object?> json) {
    final track = AudioTrack.fromPlayback(json);
    final rawSegments = json['segments'];
    if (rawSegments != null &&
        (rawSegments is! List || rawSegments.any((item) => item is! Map))) {
      throw const FormatException('Audio timing segments are invalid');
    }
    final playback = SurahPlayback(
      track: track,
      segments: rawSegments is List
          ? rawSegments
                .map(
                  (item) => AudioSegment.fromJson(
                    Map<String, Object?>.from(item! as Map),
                  ),
                )
                .toList(growable: false)
          : const <AudioSegment>[],
    );
    return playback.normalized();
  }

  final AudioTrack track;
  final List<AudioSegment> segments;

  SurahPlayback withPreferredQuality(String preference) => SurahPlayback(
    track: track.withPreferredQuality(preference),
    segments: segments,
  );

  SurahPlayback normalized() {
    if (segments.isEmpty) return this;
    final ordered = List<AudioSegment>.of(segments)
      ..sort((left, right) {
        final byStart = left.start.compareTo(right.start);
        return byStart != 0 ? byStart : left.ayah.compareTo(right.ayah);
      });
    AudioSegment? previous;
    final ayahs = <int>{};
    for (final segment in ordered) {
      if (segment.surah != track.surah ||
          segment.ayah < 1 ||
          segment.ayahId.trim().isEmpty ||
          segment.start.isNegative ||
          segment.end <= segment.start ||
          !ayahs.add(segment.ayah) ||
          (previous != null &&
              (segment.ayah <= previous.ayah ||
                  segment.start < previous.end))) {
        throw const FormatException('Audio timing segments are inconsistent');
      }
      previous = segment;
    }
    return SurahPlayback(
      track: track,
      segments: List<AudioSegment>.unmodifiable(ordered),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'track': track.toJson(),
    'segments': segments.map((segment) => segment.toJson()).toList(),
  };

  AudioSegment? segmentFor(int ayah) {
    for (final segment in segments) {
      if (segment.ayah == ayah) return segment;
    }
    return null;
  }
}

/// One timed ayah of a recitation with the timings of its words.
class AyahPlayback {
  const AyahPlayback({
    required this.track,
    required this.words,
    this.start,
    this.end,
  });

  factory AyahPlayback.fromJson(Map<String, Object?> json) {
    final words = <int, ({Duration start, Duration end})>{};
    final segment = json['segment'];
    final rows = segment is Map ? segment['words'] : null;
    for (final row in rows is List ? rows : const <Object?>[]) {
      if (row is! List || row.length != 3 || row.any((item) => item is! int)) {
        continue;
      }
      final [position as int, start as int, end as int] = row;
      if (position < 1 || start < 0 || end <= start) continue;
      words.putIfAbsent(
        position,
        () => (
          start: Duration(milliseconds: start),
          end: Duration(milliseconds: end),
        ),
      );
    }
    final start = segment is Map ? segment['start_ms'] : null;
    final end = segment is Map ? segment['end_ms'] : null;
    final timed = start is int && end is int && start >= 0 && end > start;
    return AyahPlayback(
      track: AudioTrack.fromPlayback(json),
      words: words,
      start: timed ? Duration(milliseconds: start) : null,
      end: timed ? Duration(milliseconds: end) : null,
    );
  }

  final AudioTrack track;

  /// `[start, end)` of the whole ayah in [track]; null when it is not timed.
  final Duration? start;
  final Duration? end;

  /// `[start, end)` in [track] of each timed word, by its position in the ayah.
  final Map<int, ({Duration start, Duration end})> words;
}

List<Reciter> parseReciters(Object? payload) => jsonResults(payload)
    .whereType<Map>()
    .map((item) => Reciter.fromJson(Map<String, Object?>.from(item)))
    .where((item) => item.id.isNotEmpty)
    .toList(growable: false);
