import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, immutable, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../features/audio/audio_models.dart';
import '../../features/audio/listening_queue.dart';
import 'audio_playback_store.dart';
import 'listening_media_controls.dart';
import 'listening_media_service.dart';

abstract interface class IqroAudioEngine {
  Stream<PlayerState> get playerStateStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<PlayerException> get errorStream;
  bool get playing;
  ProcessingState get processingState;

  Future<Duration?> setAudioSource(AudioSource source);
  Future<void> clearAudioSources();
  Future<void> setSpeed(double speed);
  Future<void> setLoopMode(LoopMode mode);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioEngine implements IqroAudioEngine {
  JustAudioEngine([
    AudioPlayer? player,
    this._platformStarting,
    Future<void> Function()? restoreSession,
  ]) : _player = player ?? AudioPlayer(),
       _restoreSession =
           restoreSession ??
           (defaultTargetPlatform == TargetPlatform.iOS
               ? ListeningMediaService.restoreSession
               : null);

  final AudioPlayer _player;

  /// The media service and the audio session start after the first screen.
  /// A play pressed before they are ready waits for them, unless a pause or
  /// a stop came meanwhile.
  Future<Object?>? _platformStarting;
  var _playRequest = 0;

  /// Sets the audio session back before each play, on iOS only (see
  /// [ListeningMediaService.restoreSession]).
  final Future<void> Function()? _restoreSession;

  @override
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<PlayerException> get errorStream => _player.errorStream;
  @override
  bool get playing => _player.playing;
  @override
  ProcessingState get processingState => _player.processingState;

  @override
  Future<Duration?> setAudioSource(AudioSource source) =>
      _player.setAudioSource(source);
  @override
  Future<void> clearAudioSources() async {
    await _player.setAudioSources(const <AudioSource>[], preload: false);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);
  @override
  Future<void> setLoopMode(LoopMode mode) => _player.setLoopMode(mode);
  @override
  Future<void> play() async {
    final starting = _platformStarting;
    final restoreSession = _restoreSession;
    if (starting != null || restoreSession != null) {
      final request = ++_playRequest;
      if (starting != null) {
        await starting;
        _platformStarting = null;
        if (request != _playRequest) return;
      }
      if (restoreSession != null) {
        await restoreSession();
        if (request != _playRequest) return;
      }
    }
    return _player.play();
  }

  @override
  Future<void> pause() {
    ++_playRequest;
    return _player.pause();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);
  @override
  Future<void> stop() {
    ++_playRequest;
    return _player.stop();
  }

  @override
  Future<void> dispose() => _player.dispose();
}

@visibleForTesting
AudioSource buildIqroAudioSource({
  required AudioTrack track,
  required MediaItem mediaItem,
  Duration? start,
  Duration? end,
}) {
  final source = AudioSource.uri(Uri.parse(track.url), tag: mediaItem);
  if (start == null && end == null) return source;
  final clippedDuration = start != null && end != null && end >= start
      ? end - start
      : null;
  return ClippingAudioSource(
    child: source,
    start: start,
    end: end,
    tag: mediaItem,
    duration: clippedDuration,
  );
}

@visibleForTesting
Uri validateIqroStreamingAudioUrl(String value) {
  final candidate = value.trim();
  final uri = Uri.tryParse(candidate);
  if (candidate.isEmpty ||
      candidate != value ||
      candidate.contains(RegExp(r'\s')) ||
      uri == null ||
      uri.scheme.toLowerCase() != 'https' ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw const FormatException('Audio URL must be an absolute HTTPS URL');
  }
  return uri;
}

Duration clampIqroAudioPosition(Duration position, Duration duration) {
  if (position.isNegative) return Duration.zero;
  if (duration > Duration.zero && position > duration) return duration;
  return position;
}

bool _isCorruptPlaybackSnapshotError(Object error) =>
    error is FormatException || error is TypeError || error is RangeError;

@visibleForTesting
MediaItem buildIqroStandaloneMediaItem({
  required String id,
  required String title,
  String album = 'IQRO',
  String contentType = 'standalone',
  String? artist,
  Uri? artUri,
  Duration? duration,
  Map<String, dynamic>? extras,
}) {
  final normalizedId = id.trim();
  final normalizedTitle = title.trim();
  if (normalizedId.isEmpty) {
    throw ArgumentError.value(id, 'id', 'Audio ID must not be empty');
  }
  if (normalizedTitle.isEmpty) {
    throw ArgumentError.value(title, 'title', 'Audio title must not be empty');
  }
  return MediaItem(
    id: normalizedId,
    album: album.trim().isEmpty ? 'IQRO' : album.trim(),
    title: normalizedTitle,
    artist: artist?.trim().isEmpty ?? true ? null : artist!.trim(),
    artUri: artUri,
    duration: duration == null || duration <= Duration.zero ? null : duration,
    extras: <String, dynamic>{...?extras, 'content_type': contentType},
  );
}

@visibleForTesting
UriAudioSource buildIqroStandaloneAudioSource({
  required Uri uri,
  required MediaItem mediaItem,
}) => AudioSource.uri(uri, tag: mediaItem);

@immutable
class IqroStandaloneAudioState {
  const IqroStandaloneAudioState({
    required this.uri,
    required this.mediaItem,
    this.loading = false,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.repeatEnabled = false,
    this.speed = 1,
    this.error,
  });

  final Uri uri;
  final MediaItem mediaItem;
  final bool loading;
  final bool playing;
  final Duration position;
  final Duration duration;
  final bool repeatEnabled;
  final double speed;
  final String? error;

  double get progress {
    if (duration <= Duration.zero) return 0;
    final normalized = clampIqroAudioPosition(position, duration);
    return normalized.inMicroseconds / duration.inMicroseconds;
  }

  Duration get remaining {
    final normalized = clampIqroAudioPosition(position, duration);
    if (duration <= Duration.zero || normalized >= duration) {
      return Duration.zero;
    }
    return duration - normalized;
  }

  IqroStandaloneAudioState copyWith({
    bool? loading,
    bool? playing,
    Duration? position,
    Duration? duration,
    bool? repeatEnabled,
    double? speed,
    String? error,
    bool clearError = false,
  }) {
    return IqroStandaloneAudioState(
      uri: uri,
      mediaItem: mediaItem,
      loading: loading ?? this.loading,
      playing: playing ?? this.playing,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      repeatEnabled: repeatEnabled ?? this.repeatEnabled,
      speed: speed ?? this.speed,
      error: clearError ? null : error ?? this.error,
    );
  }
}

typedef _StandaloneRequest = ({String mediaId, int intent, Object? owner});

/// One surah of the listening queue, ready to become the source.
typedef ListeningQueueEntry = ({SurahPlayback playback, String surahName});

/// What the listening queue needs from the catalog outside any widget, so the
/// next surah can follow in the background and on a locked screen.
class ListeningQueueSource {
  const ListeningQueueSource({
    required this.heldSurahs,
    required this.entry,
    this.playback,
  });

  /// The surahs the recitation holds, in order (see [recitationHeldSurahs]).
  final Future<List<int>> Function(String recitationId) heldSurahs;
  final Future<ListeningQueueEntry> Function(String recitationId, int surah)
  entry;

  /// The surah's playback alone, without its name from the catalog: from its
  /// download when the device has one, else from the network.
  final Future<SurahPlayback> Function(String recitationId, int surah)?
  playback;
}

/// The surah that plays after the current one, asked for when it starts, so
/// its end only swaps the source.
class _QueuePrefetch {
  _QueuePrefetch({required this.trackId, required this.mode});

  final String trackId;
  final ListeningQueueMode mode;
  var resolved = false;
  int? target;
  ListeningQueueEntry? entry;
}

typedef _RestoredPlaybackRange = ({AudioSegment? start, AudioSegment? end});

enum AudioPlaybackSource { audio, memorization }

/// Logical ownership of the shared physical audio engine.
///
/// The engine remains shared so interruption, speed, clipping and decoder
/// handling stay in one place. Persistence and global UI are selected by this
/// channel, so contextual playback cannot overwrite Listening state.
enum AudioPlaybackChannel { listening, mushaf, memorization }

class IqroAudioState {
  const IqroAudioState({
    this.track,
    this.reciter,
    this.source = AudioPlaybackSource.audio,
    AudioPlaybackChannel? channel,
    this.surahName = '',
    this.playing = false,
    this.buffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1,
    this.repeatEnabled = false,
    this.sleepTimerMinutes,
    this.segments = const <AudioSegment>[],
    this.activeAyah,
    this.rangeStartAyah,
    this.rangeEndAyah,
    this.error,
    this.standalone,
    this.queueMode = defaultListeningQueueMode,
  }) : channel =
           channel ??
           (source == AudioPlaybackSource.memorization
               ? AudioPlaybackChannel.memorization
               : AudioPlaybackChannel.listening);

  final AudioTrack? track;
  final Reciter? reciter;
  final AudioPlaybackSource source;
  final AudioPlaybackChannel channel;
  final String surahName;
  final bool playing;
  final bool buffering;
  final Duration position;
  final Duration duration;
  final double speed;
  final bool repeatEnabled;
  final int? sleepTimerMinutes;
  final List<AudioSegment> segments;
  final int? activeAyah;
  final int? rangeStartAyah;
  final int? rangeEndAyah;
  final String? error;
  final IqroStandaloneAudioState? standalone;

  /// What follows a listening surah that ends by itself; a device setting.
  final ListeningQueueMode queueMode;

  bool get active => track != null;
  bool get anyAudioActive => active || standalone != null;

  AudioSegment? segmentForAyah(int? ayah) {
    if (ayah == null) return null;
    for (final segment in segments) {
      if (segment.ayah == ayah) return segment;
    }
    return null;
  }

  Duration get rangeStartPosition =>
      segmentForAyah(rangeStartAyah)?.start ?? Duration.zero;

  Duration get rangeEndPosition =>
      segmentForAyah(rangeEndAyah)?.end ?? duration;

  Duration get effectiveDuration {
    final value = rangeEndPosition - rangeStartPosition;
    return value.isNegative ? Duration.zero : value;
  }

  Duration get relativePosition {
    final milliseconds = (position - rangeStartPosition).inMilliseconds.clamp(
      0,
      effectiveDuration.inMilliseconds,
    );
    return Duration(milliseconds: milliseconds.toInt());
  }

  bool get hasActiveRange => rangeStartAyah != null && rangeEndAyah != null;

  Duration logicalPositionForPlayer(Duration playerPosition) =>
      hasActiveRange ? rangeStartPosition + playerPosition : playerPosition;

  Duration playerPositionForLogical(Duration logicalPosition) {
    if (!hasActiveRange) return logicalPosition;
    final milliseconds = (logicalPosition - rangeStartPosition).inMilliseconds
        .clamp(0, effectiveDuration.inMilliseconds);
    return Duration(milliseconds: milliseconds.toInt());
  }

  int? get displayedAyah => activeAyah ?? rangeEndAyah ?? rangeStartAyah;

  IqroAudioState copyWith({
    AudioTrack? track,
    Reciter? reciter,
    AudioPlaybackSource? source,
    AudioPlaybackChannel? channel,
    String? surahName,
    bool? playing,
    bool? buffering,
    Duration? position,
    Duration? duration,
    double? speed,
    bool? repeatEnabled,
    int? sleepTimerMinutes,
    List<AudioSegment>? segments,
    int? activeAyah,
    int? rangeStartAyah,
    int? rangeEndAyah,
    String? error,
    IqroStandaloneAudioState? standalone,
    ListeningQueueMode? queueMode,
    bool clearError = false,
    bool clearSleepTimer = false,
    bool clearActiveAyah = false,
    bool clearRange = false,
    bool clearStandalone = false,
  }) {
    final nextSource = source ?? this.source;
    final nextChannel =
        channel ??
        (source == null
            ? this.channel
            : source == AudioPlaybackSource.memorization
            ? AudioPlaybackChannel.memorization
            : AudioPlaybackChannel.listening);
    return IqroAudioState(
      track: track ?? this.track,
      reciter: reciter ?? this.reciter,
      source: nextSource,
      channel: nextChannel,
      surahName: surahName ?? this.surahName,
      playing: playing ?? this.playing,
      buffering: buffering ?? this.buffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      repeatEnabled: repeatEnabled ?? this.repeatEnabled,
      sleepTimerMinutes: clearSleepTimer
          ? null
          : sleepTimerMinutes ?? this.sleepTimerMinutes,
      segments: segments ?? this.segments,
      activeAyah: clearActiveAyah ? null : activeAyah ?? this.activeAyah,
      rangeStartAyah: clearRange ? null : rangeStartAyah ?? this.rangeStartAyah,
      rangeEndAyah: clearRange ? null : rangeEndAyah ?? this.rangeEndAyah,
      error: clearError ? null : error ?? this.error,
      standalone: clearStandalone ? null : standalone ?? this.standalone,
      queueMode: queueMode ?? this.queueMode,
    );
  }
}

bool isPrimaryAudioPlayback(IqroAudioState state) =>
    state.active && state.channel == AudioPlaybackChannel.listening;

typedef IqroAudioPresentation = ({
  AudioTrack? track,
  Reciter? reciter,
  AudioPlaybackSource source,
  AudioPlaybackChannel channel,
  String surahName,
  bool playing,
  bool buffering,
  IqroStandaloneAudioPresentation? standalone,
});

typedef IqroStandaloneAudioPresentation = ({
  String id,
  String title,
  String? artist,
  String? album,
  String contentType,
});

IqroAudioPresentation iqroAudioPresentation(IqroAudioState state) {
  final standalone = state.standalone;
  return (
    track: state.track,
    reciter: state.reciter,
    source: state.source,
    channel: state.channel,
    surahName: state.surahName,
    playing: standalone?.playing ?? state.playing,
    buffering: standalone?.loading ?? state.buffering,
    standalone: standalone == null
        ? null
        : (
            id: standalone.mediaItem.id,
            title: standalone.mediaItem.title,
            artist: standalone.mediaItem.artist,
            album: standalone.mediaItem.album,
            contentType:
                standalone.mediaItem.extras?['content_type']?.toString() ??
                'standalone',
          ),
  );
}

class AudioController extends StateNotifier<IqroAudioState> {
  AudioController({
    AudioPlayer? player,
    IqroAudioEngine? engine,
    AudioPlaybackStore? playbackStore,
    ListeningMediaService? mediaService,
    Future<ListeningMediaService?>? mediaServiceStarting,
    ListeningQueueSource? queueSource,
    ListeningMediaLabels Function()? mediaLabels,
    Duration persistenceDelay = const Duration(seconds: 5),
    void Function(IqroAudioState state)? onPlaybackStarted,
  }) : assert(player == null || engine == null),
       _player = engine ?? JustAudioEngine(player, mediaServiceStarting),
       _playbackStore = playbackStore,
       _persistenceDelay = persistenceDelay,
       _mediaService = mediaService,
       _queueSource = queueSource,
       _mediaLabels = mediaLabels,
       _onPlaybackStarted = onPlaybackStarted,
       super(const IqroAudioState()) {
    _subscriptions.add(
      _player.playerStateStream.listen((playerState) {
        if (_disposed) return;
        final completed =
            playerState.processingState == ProcessingState.completed;
        final generation = _sourceGeneration;
        final intent = _sourceIntent;
        final standalone = state.standalone;
        if (standalone == null && !state.active) {
          if (playerState.playing) _rejectUnownedPlayback(intent);
          return;
        }
        if (standalone != null) {
          final mediaId = standalone.mediaItem.id;
          state = state.copyWith(
            standalone: standalone.copyWith(
              playing: playerState.playing && !completed,
              loading:
                  playerState.processingState == ProcessingState.loading ||
                  playerState.processingState == ProcessingState.buffering,
              position: completed && standalone.duration > Duration.zero
                  ? standalone.duration
                  : standalone.position,
            ),
          );
          if (completed && playerState.playing) {
            _pauseCompletedSource(
              generation: generation,
              intent: intent,
              standaloneMediaId: mediaId,
            );
          }
          return;
        }
        state = state.copyWith(
          playing: playerState.playing && !completed,
          buffering:
              playerState.processingState == ProcessingState.loading ||
              playerState.processingState == ProcessingState.buffering,
        );
        // Once per loaded recitation, when the sound actually starts.
        if (state.playing && _reportedGeneration != generation) {
          _reportedGeneration = generation;
          _onPlaybackStarted?.call(state);
        }
        if (state.playing) _prefetchListeningQueue();
        if (completed &&
            playerState.playing &&
            !_followListeningQueue(generation: generation, intent: intent)) {
          _pauseCompletedSource(
            generation: generation,
            intent: intent,
            quranTrackId: state.track!.id,
          );
        }
        _schedulePersistence(immediate: completed || !playerState.playing);
      }),
    );
    _subscriptions.add(
      _player.positionStream.listen((position) {
        if (_disposed) return;
        final standalone = state.standalone;
        if (standalone != null) {
          state = state.copyWith(
            standalone: standalone.copyWith(
              position: clampIqroAudioPosition(position, standalone.duration),
            ),
          );
          return;
        }
        final logicalPosition = state.logicalPositionForPlayer(position);
        final beforeRange =
            state.hasActiveRange && logicalPosition < state.rangeStartPosition;
        final completedRange =
            state.hasActiveRange && logicalPosition >= state.rangeEndPosition;
        final activeSegment = beforeRange || completedRange
            ? null
            : _ayahSegmentAt(state.segments, logicalPosition);
        final completedRangeAyah = completedRange ? state.rangeEndAyah : null;
        state = state.copyWith(
          position: logicalPosition,
          activeAyah: activeSegment?.ayah ?? completedRangeAyah,
          clearActiveAyah: activeSegment == null && completedRangeAyah == null,
        );
        _schedulePersistence();
      }),
    );
    _subscriptions.add(
      _player.durationStream.listen((duration) {
        if (_disposed) return;
        final standalone = state.standalone;
        if (standalone != null && duration != null && !duration.isNegative) {
          state = state.copyWith(
            standalone: standalone.copyWith(
              duration: duration,
              position: clampIqroAudioPosition(standalone.position, duration),
            ),
          );
          return;
        }
        if (duration != null && state.track?.duration == Duration.zero) {
          state = state.copyWith(duration: duration);
          _schedulePersistence();
        }
      }),
    );
    _subscriptions.add(
      _player.errorStream.listen((error) {
        if (_disposed) return;
        final standalone = state.standalone;
        if (standalone != null) {
          state = state.copyWith(
            standalone: standalone.copyWith(
              loading: false,
              playing: false,
              error: error.message,
            ),
          );
          return;
        }
        state = state.copyWith(
          playing: false,
          buffering: false,
          error: error.message,
        );
      }),
    );
    _bindMediaService();
    _removeMediaListener = addListener(
      (_) => _publishListeningMedia(),
      fireImmediately: true,
    );
    // The app opens before the media service has started; the system media
    // card gets the current recitation as soon as it has.
    mediaServiceStarting?.then((service) {
      if (_disposed || service == null) return;
      _mediaService = service;
      _bindMediaService();
      _publishListeningMedia();
    });
  }

  void _bindMediaService() => _mediaService?.bind(
    this,
    play: () async {
      if (_contextMediaHeld) return _setContextMediaPlaying(true);
      await activateListening();
    },
    pause: () =>
        _contextMediaHeld ? _setContextMediaPlaying(false) : pauseListening(),
    seek: (position) => _contextMediaHeld
        ? _seekContextMedia(position)
        : seekListening(position),
    skipToNext: () =>
        _contextMediaHeld ? _skipContextAyah(1) : skipListeningSurah(1),
    skipToPrevious: () =>
        _contextMediaHeld ? _skipContextAyah(-1) : skipListeningSurah(-1),
    // The card's speed belongs to the Audio tab.
    setSpeed: (speed) =>
        _contextMediaHeld ? Future<void>.value() : setListeningSpeed(speed),
    labels: _mediaLabels,
  );

  /// Whether the sound of the Mushaf, of memorization or of a dua owns the
  /// decoder. Short clips (a word, a tajweed example, a name) never do.
  static bool _isContextMedia(IqroAudioState state) {
    final standalone = state.standalone;
    if (standalone != null) {
      return standalone.mediaItem.extras?['content_type'] == 'dua';
    }
    return state.track != null &&
        state.reciter != null &&
        state.channel != AudioPlaybackChannel.listening;
  }

  /// Whether the Mushaf reads several ayahs, so the card can step by ayah.
  bool get _contextAyahSkip =>
      state.standalone == null &&
      state.channel == AudioPlaybackChannel.mushaf &&
      state.rangeStartAyah != null &&
      state.rangeEndAyah != null &&
      state.rangeStartAyah != state.rangeEndAyah;

  Future<void> _setContextMediaPlaying(bool playing) {
    final standalone = state.standalone;
    if (standalone != null) {
      if (standalone.playing == playing) return Future<void>.value();
      return toggleStandaloneFromGlobalPlayer(standalone.mediaItem.id);
    }
    if (state.playing == playing) return Future<void>.value();
    return toggle();
  }

  /// [position] counts from the start of what the card shows: the dua, or
  /// the ayahs being read.
  Future<void> _seekContextMedia(Duration position) {
    final standalone = state.standalone;
    if (standalone != null) {
      return seekStandalone(
        standalone.mediaItem.id,
        position,
        owner: _standaloneRequest?.owner,
      );
    }
    return seek(state.rangeStartPosition + position);
  }

  /// The next or the previous ayah of the ayahs the Mushaf is reading; before
  /// the first one, that ayah again.
  Future<void> _skipContextAyah(int delta) {
    final ayah = state.displayedAyah;
    final first = state.rangeStartAyah;
    final last = state.rangeEndAyah;
    if (!_contextAyahSkip || ayah == null || first == null || last == null) {
      return Future<void>.value();
    }
    final target = ayah + delta;
    if (target > last) return Future<void>.value();
    final segment = state.segmentForAyah(target < first ? first : target);
    if (segment == null) return Future<void>.value();
    return seek(segment.start);
  }

  /// The ayah being recited at [position]; in a pause between two ayahs the
  /// one just recited, so the ayah number does not blink to a dash (some
  /// recordings pause up to three seconds between ayahs).
  AudioSegment? _ayahSegmentAt(List<AudioSegment> segments, Duration position) {
    final segment = _segmentAt(segments, position);
    if (segment != null ||
        segments.isEmpty ||
        position < segments.first.start ||
        position >= segments.last.end) {
      return segment;
    }
    AudioSegment? previous;
    for (final candidate in segments) {
      if (candidate.end > position) break;
      previous = candidate;
    }
    return previous;
  }

  AudioSegment? _segmentAt(List<AudioSegment> segments, Duration position) {
    var low = 0;
    var high = segments.length - 1;
    while (low <= high) {
      final middle = (low + high) >> 1;
      final segment = segments[middle];
      if (position < segment.start) {
        high = middle - 1;
      } else if (position >= segment.end) {
        low = middle + 1;
      } else {
        return segment;
      }
    }
    return null;
  }

  final IqroAudioEngine _player;
  final AudioPlaybackStore? _playbackStore;
  ListeningMediaService? _mediaService;
  final ListeningQueueSource? _queueSource;
  final ListeningMediaLabels Function()? _mediaLabels;

  /// The system media card shows the sound of the Mushaf, of memorization or
  /// of a dua from the moment it sounds until its screen is left or another
  /// sound takes the decoder; a pause from the lock screen keeps it there, so
  /// the same button resumes it.
  var _contextMediaHeld = false;
  _QueuePrefetch? _queuePrefetch;
  final void Function(IqroAudioState state)? _onPlaybackStarted;
  int? _reportedGeneration;
  void Function()? _removeMediaListener;
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  Timer? _sleepTimer;
  Timer? _persistenceTimer;
  final Duration _persistenceDelay;
  var _disposed = false;
  var _restoreStarted = false;
  var _restoring = false;
  DateTime? _restoredSavedAt;
  Future<void> _sourceQueue = Future<void>.value();
  var _sourceGeneration = 0;
  var _sourceIntent = 0;
  var _activeSourceIntent = -1;
  var _sourceTransitionActive = false;
  _StandaloneRequest? _standaloneRequest;
  var _memorizationSessionActive = false;
  AudioPlaybackSnapshot? _listeningSnapshotBeforeMemorization;
  AudioPlaybackSnapshot? _lastListeningSnapshot;
  AudioPlaybackSnapshot? _pendingRestoreSnapshot;
  var _navigationEpoch = 0;

  /// Invalidates an Audio-tab request that was waiting on the network when a
  /// route with its own sound took focus.
  int get navigationEpoch => _navigationEpoch;

  bool get hasListeningPlayback =>
      (state.channel == AudioPlaybackChannel.listening &&
          state.track != null &&
          state.standalone == null) ||
      _lastListeningSnapshot != null;

  int? get listeningSurah =>
      state.channel == AudioPlaybackChannel.listening &&
          state.standalone == null &&
          state.track != null
      ? state.track?.surah
      : _lastListeningSnapshot?.playback.track.surah;

  String? get listeningSurahName =>
      state.channel == AudioPlaybackChannel.listening &&
          state.standalone == null &&
          state.track != null
      ? state.surahName
      : _lastListeningSnapshot?.surahName;

  Reciter? get listeningReciter =>
      state.channel == AudioPlaybackChannel.listening &&
          state.standalone == null &&
          state.track != null
      ? state.reciter
      : _lastListeningSnapshot?.reciter;

  /// The Audio tab's widget keeps its own identity while another section owns
  /// the shared decoder. The saved session is deliberately shown as paused.
  IqroAudioPresentation listeningPresentation(IqroAudioState current) {
    if (current.channel == AudioPlaybackChannel.listening &&
        current.standalone == null &&
        current.track != null) {
      return iqroAudioPresentation(current);
    }
    final snapshot = _lastListeningSnapshot;
    return (
      track: snapshot?.playback.track,
      reciter: snapshot?.reciter,
      source: AudioPlaybackSource.audio,
      channel: AudioPlaybackChannel.listening,
      surahName: snapshot?.surahName ?? '',
      playing: false,
      buffering: false,
      standalone: null,
    );
  }

  void _publishListeningMedia() {
    final service = _mediaService;
    if (service == null) return;
    if (!_isContextMedia(state)) {
      _contextMediaHeld = false;
    } else if (state.standalone?.playing ?? state.playing) {
      _contextMediaHeld = true;
    }
    if (_contextMediaHeld) {
      _publishContextMedia(service);
      return;
    }
    final listening =
        state.channel == AudioPlaybackChannel.listening &&
        state.standalone == null &&
        state.track != null &&
        state.reciter != null;
    final snapshot = _lastListeningSnapshot;
    final track = listening ? state.track : snapshot?.playback.track;
    final reciter = listening ? state.reciter : snapshot?.reciter;
    if (track == null || reciter == null) {
      service.publish(item: null);
      return;
    }
    service.publish(
      item: _mediaItemFor(
        track: track,
        reciter: reciter,
        surahName: listening ? state.surahName : snapshot!.surahName,
        startAyah: listening ? state.rangeStartAyah : snapshot?.rangeStartAyah,
        endAyah: listening ? state.rangeEndAyah : snapshot?.rangeEndAyah,
      ),
      playing: listening && state.playing,
      buffering: listening && state.buffering,
      position: listening ? state.position : snapshot!.position,
      speed: listening ? state.speed : snapshot!.speed,
      canSkip: listening && _queueSource != null,
    );
  }

  void _publishContextMedia(ListeningMediaService service) {
    final standalone = state.standalone;
    if (standalone != null) {
      final item = standalone.mediaItem;
      service.publish(
        item: item.duration == null && standalone.duration > Duration.zero
            ? item.copyWith(duration: standalone.duration)
            : item,
        playing: standalone.playing,
        buffering: standalone.loading,
        position: standalone.position,
        speed: standalone.speed,
      );
      return;
    }
    final start = state.segmentForAyah(state.rangeStartAyah);
    final end = state.segmentForAyah(state.rangeEndAyah);
    service.publish(
      item: _mediaItemFor(
        track: state.track!,
        reciter: state.reciter!,
        surahName: state.surahName,
        startAyah: state.rangeStartAyah,
        endAyah: state.rangeEndAyah,
        clipStart: start?.start,
        clipEnd: end?.end,
      ),
      playing: state.playing,
      buffering: state.buffering,
      position: state.relativePosition,
      speed: state.speed,
      ayahSkip: _contextAyahSkip,
    );
  }

  Future<void> pauseListening() {
    if (state.channel != AudioPlaybackChannel.listening ||
        state.standalone != null ||
        state.track == null) {
      return Future<void>.value();
    }
    final generation = _sourceGeneration;
    final trackId = state.track!.id;
    return _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      await _player.pause();
      if (!_ownsQuran(generation, trackId)) return;
      state = state.copyWith(playing: false, buffering: false);
      _schedulePersistence(immediate: true);
    });
  }

  Future<void> seekListening(Duration position) async {
    if (state.channel != AudioPlaybackChannel.listening ||
        state.standalone != null ||
        state.track == null) {
      if (!await activateListening(play: false)) return;
    }
    await seek(position);
  }

  ({int intent, Future<void> interruption}) _beginSourceIntent({
    String? standaloneMediaId,
    Object? standaloneOwner,
  }) {
    final intent = ++_sourceIntent;
    if (standaloneMediaId != null) {
      _standaloneRequest = (
        mediaId: standaloneMediaId,
        intent: intent,
        owner: standaloneOwner,
      );
    }
    final interruption = state.anyAudioActive || _sourceTransitionActive
        ? _interruptCurrentSource()
        : Future<void>.value();
    return (intent: intent, interruption: interruption);
  }

  Future<void> _interruptCurrentSource() async {
    try {
      await _player.stop();
    } on Object {
      // A superseded load may report its own interruption; the latest intent
      // will either replace it or stop playback completely.
    }
  }

  Future<void> _pauseAndInterruptCurrentSource() async {
    try {
      await _player.pause();
    } on Object {
      // Stopping the source below is still required if the pause is rejected
      // by a platform audio session during route teardown.
    }
    await _interruptCurrentSource();
  }

  Future<void> _serializeSource(Future<void> Function() operation) {
    final completer = Completer<void>();
    _sourceQueue = _sourceQueue.then((_) async {
      if (_disposed) {
        completer.complete();
        return;
      }
      try {
        await operation();
        completer.complete();
      } on Object catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  void _pauseCompletedSource({
    required int generation,
    required int intent,
    String? quranTrackId,
    String? standaloneMediaId,
  }) {
    unawaited(
      _serializeSource(() async {
        if (_disposed || intent != _sourceIntent) return;
        final ownsSource = standaloneMediaId != null
            ? _ownsStandalone(generation, standaloneMediaId)
            : quranTrackId != null && _ownsQuran(generation, quranTrackId);
        if (!ownsSource ||
            _player.processingState != ProcessingState.completed) {
          return;
        }
        await _player.pause();
      }).catchError((Object _) {}),
    );
  }

  void _rejectUnownedPlayback(int intent) {
    unawaited(
      _serializeSource(() async {
        if (_disposed || intent != _sourceIntent || state.anyAudioActive) {
          return;
        }
        if (_player.playing) await _player.pause();
        if (_disposed || intent != _sourceIntent || state.anyAudioActive) {
          return;
        }
        await _player.clearAudioSources();
      }).catchError((Object _) {}),
    );
  }

  Future<void> restore() async {
    await _restoreFromStore(force: false);
  }

  Future<void> restoreLatestIfIdle() async {
    if (state.anyAudioActive &&
        state.channel != AudioPlaybackChannel.listening) {
      return;
    }
    await _restoreFromStore(force: true);
  }

  /// A deliberate play action in the Audio tab hands the shared decoder back
  /// to the saved Listening session, without changing the other role choices.
  Future<bool> activateListening({bool play = true}) async {
    if (_disposed) return false;
    final navigationEpoch = _navigationEpoch;
    if (state.channel == AudioPlaybackChannel.listening &&
        state.track != null &&
        state.standalone == null) {
      if (play && !state.playing) await toggle();
      return state.channel == AudioPlaybackChannel.listening &&
          state.track != null;
    }
    final snapshot = _lastListeningSnapshot ?? await _playbackStore?.read();
    if (_disposed || navigationEpoch != _navigationEpoch || snapshot == null) {
      return false;
    }
    await _stopCurrentSource();
    if (_disposed || navigationEpoch != _navigationEpoch) return false;
    _restoredSavedAt = null;
    _pendingRestoreSnapshot = snapshot;
    try {
      await restoreLatestIfIdle();
    } finally {
      _pendingRestoreSnapshot = null;
    }
    if (_disposed ||
        navigationEpoch != _navigationEpoch ||
        state.channel != AudioPlaybackChannel.listening ||
        state.track == null) {
      return false;
    }
    if (play) await toggle();
    return state.channel == AudioPlaybackChannel.listening &&
        state.track != null;
  }

  Future<void> restoreAudioAfterMemorization() async {
    if (!_memorizationSessionActive &&
        state.channel != AudioPlaybackChannel.memorization) {
      return;
    }
    final fallbackSnapshot = _listeningSnapshotBeforeMemorization;
    try {
      // Invalidate a queued memorization load and stop its physical source,
      // while retaining the regular Listening snapshot for the hand-off.
      await _stopCurrentSource(preserveMemorizationSession: true);
      _memorizationSessionActive = false;

      // The snapshot may already have been restored during app startup. It is
      // still the correct regular-audio source after memorization has stopped,
      // so allow this explicit hand-off to load that same snapshot again.
      _restoredSavedAt = null;
      _pendingRestoreSnapshot = fallbackSnapshot;
      await restoreLatestIfIdle();
    } finally {
      _memorizationSessionActive = false;
      _pendingRestoreSnapshot = null;
      _listeningSnapshotBeforeMemorization = null;
    }
  }

  Future<void> _restoreFromStore({required bool force}) async {
    if ((!force && _restoreStarted) ||
        _restoring ||
        _playbackStore == null && _pendingRestoreSnapshot == null ||
        state.standalone != null ||
        (force &&
            (state.playing ||
                state.buffering ||
                state.standalone?.playing == true ||
                state.standalone?.loading == true))) {
      return;
    }
    _restoreStarted = true;
    _restoring = true;
    final restoreIntent = _sourceIntent;
    var snapshotValidated = false;
    try {
      final snapshot = _pendingRestoreSnapshot ?? await _playbackStore?.read();
      if (snapshot == null ||
          _disposed ||
          restoreIntent != _sourceIntent ||
          (!force && state.anyAudioActive) ||
          (force &&
              _restoredSavedAt != null &&
              !snapshot.savedAt.isAfter(_restoredSavedAt!))) {
        return;
      }
      var playback = snapshot.playback.normalized();
      _lastListeningSnapshot = snapshot;
      var restoredRange = _validatedRestoredRange(snapshot, playback);
      snapshotValidated = true;
      state = state.copyWith(
        speed: snapshot.speed,
        repeatEnabled: snapshot.repeatEnabled,
        queueMode: snapshot.queueMode,
      );
      final current = await _withCurrentFile(snapshot.playback);
      if (_disposed ||
          restoreIntent != _sourceIntent ||
          (!force && state.anyAudioActive)) {
        return;
      }
      if (!identical(current, snapshot.playback)) {
        final normalized = current.normalized();
        try {
          restoredRange = _validatedRestoredRange(snapshot, normalized);
          playback = normalized;
        } on FormatException {
          // The surah as served now lacks the saved range's timings: the
          // saved copy is loaded, as before.
        }
      }
      await _serializeSource(
        () => _loadPlayback(
          playback: playback,
          reciter: snapshot.reciter,
          source: AudioPlaybackSource.audio,
          channel: AudioPlaybackChannel.listening,
          surahName: snapshot.surahName,
          startSegment: restoredRange.start,
          endSegment: restoredRange.end,
          autoplay: false,
          intent: restoreIntent,
        ),
      );
      if (_disposed || restoreIntent != _sourceIntent) return;
      final generation = _sourceGeneration;
      final trackId = playback.track.id;
      var restored = false;
      await _serializeSource(() async {
        if (restoreIntent != _sourceIntent ||
            !_ownsQuran(generation, trackId)) {
          return;
        }
        final playerPosition = state.playerPositionForLogical(
          snapshot.position,
        );
        await _player.seek(playerPosition);
        if (!_ownsQuran(generation, trackId)) return;
        final logicalPosition = state.logicalPositionForPlayer(playerPosition);
        state = state.copyWith(
          playing: false,
          buffering: false,
          position: logicalPosition,
          activeAyah: _ayahSegmentAt(state.segments, logicalPosition)?.ayah,
          clearActiveAyah:
              _ayahSegmentAt(state.segments, logicalPosition) == null,
          clearError: true,
        );
        restored = true;
      });
      if (restored) _restoredSavedAt = snapshot.savedAt;
    } on Object catch (error) {
      if (_disposed || restoreIntent != _sourceIntent) return;
      if (snapshotValidated || !_isCorruptPlaybackSnapshotError(error)) {
        // Loading a valid saved stream can fail temporarily (for example when
        // the device is offline or the decoder temporarily rejects a source).
        // Keep the snapshot so a later restore can retry instead of
        // permanently losing the user's last position. In particular, do not
        // classify a FormatException raised by the audio engine as corrupt
        // persisted JSON after the snapshot itself has passed validation.
        if (!state.anyAudioActive) {
          state = state.copyWith(
            playing: false,
            buffering: false,
            error: error.toString(),
          );
        }
        return;
      }
      try {
        await _serializeSource(() async {
          if (_disposed || restoreIntent != _sourceIntent) return;
          await _playbackStore?.clear();
          if (!_disposed && restoreIntent == _sourceIntent) {
            state = IqroAudioState(queueMode: state.queueMode);
            _activeSourceIntent = -1;
          }
        });
      } on Object {
        // A broken local store must not prevent the app from starting.
      }
    } finally {
      _restoring = false;
    }
  }

  void _captureListeningSnapshotForMemorization() {
    final track = state.track;
    final reciter = state.reciter;
    if (state.channel != AudioPlaybackChannel.listening ||
        track == null ||
        reciter == null) {
      return;
    }
    _listeningSnapshotBeforeMemorization = AudioPlaybackSnapshot(
      playback: SurahPlayback(track: track, segments: state.segments),
      reciter: reciter,
      surahName: state.surahName,
      position: state.position,
      speed: state.speed,
      repeatEnabled: state.repeatEnabled,
      rangeStartAyah: state.rangeStartAyah,
      rangeEndAyah: state.rangeEndAyah,
      savedAt: DateTime.now().toUtc(),
      queueMode: state.queueMode,
    );
  }

  /// A surah saved while it played from a download points at that file. An
  /// iOS update can move the app's folder, and the download may have been
  /// deleted since: then the surah is asked for again, from its download's
  /// current place or from the network. A slow network keeps the saved copy.
  Future<SurahPlayback> _withCurrentFile(SurahPlayback playback) async {
    final uri = Uri.tryParse(playback.track.url);
    final source = _queueSource;
    if (uri == null || !uri.isScheme('file') || source == null) {
      return playback;
    }
    try {
      if (await File.fromUri(uri).exists()) return playback;
      final track = playback.track;
      final lookup = source.playback;
      final current = lookup != null
          ? lookup(track.recitationId, track.surah)
          : source
                .entry(track.recitationId, track.surah)
                .then((entry) => entry.playback);
      return await current.timeout(const Duration(seconds: 5));
    } on Object {
      return playback;
    }
  }

  _RestoredPlaybackRange _validatedRestoredRange(
    AudioPlaybackSnapshot snapshot,
    SurahPlayback playback,
  ) {
    final startAyah = snapshot.rangeStartAyah;
    final endAyah = snapshot.rangeEndAyah;
    if ((startAyah == null) != (endAyah == null)) {
      throw const FormatException(
        'Saved Quran playback range must have both boundaries',
      );
    }
    if (startAyah == null) return (start: null, end: null);
    if (startAyah < 1 || endAyah! < startAyah) {
      throw const FormatException(
        'Saved Quran playback range boundaries are invalid',
      );
    }
    final start = playback.segmentFor(startAyah);
    final end = playback.segmentFor(endAyah);
    if (start == null || end == null) {
      throw const FormatException(
        'Saved Quran playback range has no audio timings',
      );
    }
    if (start.start > end.start || start.end > end.end) {
      throw const FormatException(
        'Saved Quran playback range timings are not chronological',
      );
    }
    return (start: start, end: end);
  }

  Future<void> load({
    required AudioTrack track,
    required Reciter reciter,
    required String surahName,
    bool autoplay = true,
  }) async {
    await loadPlayback(
      playback: SurahPlayback(track: track, segments: const <AudioSegment>[]),
      reciter: reciter,
      surahName: surahName,
      autoplay: autoplay,
    );
  }

  Future<void> loadPlayback({
    required SurahPlayback playback,
    required Reciter reciter,
    required String surahName,
    AudioPlaybackSource source = AudioPlaybackSource.audio,
    AudioPlaybackChannel? channel,
    int? startAyah,
    int? endAyah,
    bool autoplay = true,
  }) {
    final navigationEpoch = _navigationEpoch;
    final normalizedPlayback = playback.normalized();
    final memorizing =
        channel == AudioPlaybackChannel.memorization ||
        (channel == null && source == AudioPlaybackSource.memorization);
    if (normalizedPlayback.segments.isEmpty && !memorizing) {
      // A surah the reciter has no ayah timings for (the catalog lists it in
      // `untimed_surah_numbers`) plays whole instead of failing; memorization
      // needs ayahs, so it still refuses below.
      startAyah = null;
      endAyah = null;
    }
    if (endAyah != null && startAyah == null) {
      throw ArgumentError('An end ayah requires a start ayah');
    }
    if (startAyah != null && endAyah != null && startAyah > endAyah) {
      throw ArgumentError('The start ayah must not be after the end ayah');
    }
    final startSegment = startAyah == null
        ? null
        : normalizedPlayback.segmentFor(startAyah);
    final endSegment = endAyah == null
        ? startSegment
        : normalizedPlayback.segmentFor(endAyah);
    if (startAyah != null && startSegment == null) {
      throw StateError('Ayah $startAyah has no audio timing');
    }
    if (endAyah != null && endSegment == null) {
      throw StateError('Ayah $endAyah has no audio timing');
    }
    if (startSegment != null &&
        endSegment != null &&
        endSegment.end <= startSegment.start) {
      throw StateError('The selected ayah range has invalid audio timings');
    }
    final effectiveChannel =
        channel ??
        (source == AudioPlaybackSource.memorization
            ? AudioPlaybackChannel.memorization
            : AudioPlaybackChannel.listening);
    if (effectiveChannel == AudioPlaybackChannel.memorization) {
      _memorizationSessionActive = true;
      _captureListeningSnapshotForMemorization();
    } else {
      _memorizationSessionActive = false;
      _listeningSnapshotBeforeMemorization = null;
      _pendingRestoreSnapshot = null;
    }
    final sourceIntent = _beginSourceIntent();
    return _serializeSource(
      () => _loadPlayback(
        playback: normalizedPlayback,
        reciter: reciter,
        source: source,
        channel: effectiveChannel,
        surahName: surahName,
        startSegment: startSegment,
        endSegment: endSegment,
        autoplay: autoplay,
        navigationEpoch: navigationEpoch,
        intent: sourceIntent.intent,
        interruption: sourceIntent.interruption,
      ),
    );
  }

  Future<void> _loadPlayback({
    required SurahPlayback playback,
    required Reciter reciter,
    required AudioPlaybackSource source,
    required AudioPlaybackChannel channel,
    required String surahName,
    AudioSegment? startSegment,
    AudioSegment? endSegment,
    required bool autoplay,
    int? navigationEpoch,
    required int intent,
    Future<void>? interruption,
  }) async {
    if (_disposed ||
        intent != _sourceIntent ||
        (channel != AudioPlaybackChannel.listening &&
            navigationEpoch != null &&
            navigationEpoch != _navigationEpoch)) {
      return;
    }
    final generation = ++_sourceGeneration;
    final track = playback.track;
    _sourceTransitionActive = true;
    try {
      await _persistCurrent();
      if (interruption != null) await interruption;
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration ||
          (channel != AudioPlaybackChannel.listening &&
              navigationEpoch != null &&
              navigationEpoch != _navigationEpoch)) {
        return;
      }
      final mediaItem = _mediaItemFor(
        track: track,
        reciter: reciter,
        surahName: surahName,
        startAyah: startSegment?.ayah,
        endAyah: endSegment?.ayah,
        clipStart: startSegment?.start,
        clipEnd: endSegment?.end,
      );
      if (_player.playing) await _player.pause();
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration) {
        return;
      }
      state = IqroAudioState(
        track: track,
        reciter: reciter,
        source: source,
        channel: channel,
        surahName: surahName,
        buffering: true,
        duration: track.duration,
        speed: state.speed,
        repeatEnabled: state.repeatEnabled,
        sleepTimerMinutes: state.sleepTimerMinutes,
        segments: playback.segments,
        position: startSegment?.start ?? Duration.zero,
        activeAyah: startSegment?.ayah,
        rangeStartAyah: startSegment?.ayah,
        rangeEndAyah: endSegment?.ayah,
        queueMode: state.queueMode,
      );
      _activeSourceIntent = intent;
      await _player.setAudioSource(
        buildIqroAudioSource(
          track: track,
          mediaItem: mediaItem,
          start: startSegment?.start,
          end: endSegment?.end,
        ),
      );
      if (!_ownsQuran(generation, track.id)) return;
      await _player.setSpeed(state.speed);
      if (!_ownsQuran(generation, track.id)) return;
      await _player.setLoopMode(
        state.repeatEnabled ? LoopMode.one : LoopMode.off,
      );
      if (!_ownsQuran(generation, track.id)) return;
      _schedulePersistence(immediate: true);
      if (channel != AudioPlaybackChannel.listening &&
          navigationEpoch != null &&
          navigationEpoch != _navigationEpoch) {
        await _player.pause();
        if (_ownsQuran(generation, track.id)) {
          state = state.copyWith(playing: false, buffering: false);
        }
        return;
      }
      if (autoplay) _startQuranPlayback(generation, track.id);
    } on Object catch (error) {
      if (_disposed || intent != _sourceIntent) return;
      if (_ownsQuran(generation, track.id)) {
        state = state.copyWith(
          playing: false,
          buffering: false,
          error: error.toString(),
        );
      }
      rethrow;
    } finally {
      _sourceTransitionActive = false;
    }
  }

  Future<void> toggle() async {
    final trackId = state.track?.id;
    if (trackId == null || state.standalone != null) return;
    final generation = _sourceGeneration;
    await _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      if (_player.processingState == ProcessingState.completed) {
        await _player.pause();
        if (!_ownsQuran(generation, trackId)) return;
        await _player.seek(Duration.zero);
        if (_ownsQuran(generation, trackId)) {
          _startQuranPlayback(generation, trackId);
        }
        return;
      }
      if (_player.playing) {
        await _player.pause();
        if (_ownsQuran(generation, trackId)) {
          _schedulePersistence(immediate: true);
        }
        return;
      }
      _startQuranPlayback(generation, trackId);
    });
  }

  Future<void> pauseForQuranEntry() {
    _navigationEpoch += 1;
    return _pauseForNavigation(preserveMushaf: true);
  }

  Future<void> pauseForDuaEntry() {
    _navigationEpoch += 1;
    return _pauseForNavigation(preserveStandaloneType: 'dua');
  }

  Future<void> pauseForSalahEntry() {
    _navigationEpoch += 1;
    return _pauseForNavigation(preserveStandaloneType: 'salah');
  }

  Future<void> pauseForMemorizationEntry() {
    _navigationEpoch += 1;
    return _pauseForNavigation();
  }

  /// A lesson video starts: reading, dua and prayer audio all pause.
  Future<void> pauseForLessonVideo() {
    _navigationEpoch += 1;
    return _pauseForNavigation();
  }

  Future<void> pauseForQuranExit() => _pauseContextOnExit(
    (current) =>
        current.standalone == null &&
        current.channel == AudioPlaybackChannel.mushaf &&
        current.track != null,
  );

  Future<void> pauseForDuaExit() => _pauseContextOnExit(
    (current) => current.standalone?.mediaItem.extras?['content_type'] == 'dua',
  );

  Future<void> pauseForSalahExit() => _pauseContextOnExit(
    (current) =>
        current.standalone?.mediaItem.extras?['content_type'] == 'salah',
  );

  Future<void> pauseForMemorizationExit() => _pauseContextOnExit(
    (current) =>
        current.standalone == null &&
        current.channel == AudioPlaybackChannel.memorization &&
        current.track != null,
  );

  Future<void> _pauseContextOnExit(bool Function(IqroAudioState) owns) {
    _navigationEpoch += 1;
    if (_disposed || !owns(state)) return Future<void>.value();
    final intent = _sourceIntent;
    final generation = _sourceGeneration;
    final standalone = state.standalone;
    // Its screen is left: the media card goes back to the Audio tab.
    _contextMediaHeld = false;
    state = standalone == null
        ? state.copyWith(playing: false, buffering: false)
        : state.copyWith(
            standalone: standalone.copyWith(playing: false, loading: false),
          );
    // Pause the decoder now; a queued source load may still be awaiting the
    // network and must not delay the user's exit action.
    final immediatePause = _player.pause();
    return _serializeSource(() async {
      try {
        await immediatePause;
      } on Object {
        // Retry below when the decoder finishes its pending source change.
      }
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration ||
          !owns(state)) {
        return;
      }
      if (_player.playing) await _player.pause();
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration ||
          !owns(state)) {
        return;
      }
      final currentStandalone = state.standalone;
      state = currentStandalone == null
          ? state.copyWith(playing: false, buffering: false)
          : state.copyWith(
              standalone: currentStandalone.copyWith(
                playing: false,
                loading: false,
              ),
            );
    });
  }

  Future<void> _pauseForNavigation({
    String? preserveStandaloneType,
    bool preserveMushaf = false,
  }) {
    final intent = _sourceIntent;
    return _serializeSource(() async {
      if (_disposed || intent != _sourceIntent) return;
      final generation = _sourceGeneration;
      final standalone = state.standalone;
      if (preserveMushaf &&
          standalone == null &&
          state.channel == AudioPlaybackChannel.mushaf) {
        return;
      }
      if (standalone != null) {
        if (preserveStandaloneType != null &&
            standalone.mediaItem.extras?['content_type'] ==
                preserveStandaloneType) {
          return;
        }
        final mediaId = standalone.mediaItem.id;
        if (!_ownsStandalone(generation, mediaId)) return;
        if (!_player.playing && !standalone.playing && !standalone.loading) {
          return;
        }
        await _player.pause();
        if (!_ownsStandalone(generation, mediaId)) return;
        _contextMediaHeld = false;
        state = state.copyWith(
          standalone: state.standalone!.copyWith(
            playing: false,
            loading: false,
          ),
        );
        return;
      }

      final trackId = state.track?.id;
      if (trackId == null || !_ownsQuran(generation, trackId)) return;
      if (!_player.playing && !state.playing && !state.buffering) return;
      await _player.pause();
      if (!_ownsQuran(generation, trackId)) return;
      _contextMediaHeld = false;
      state = state.copyWith(playing: false, buffering: false);
      _schedulePersistence(immediate: true);
    });
  }

  void _startQuranPlayback(int generation, String trackId) {
    if (!_ownsQuran(generation, trackId)) return;
    unawaited(
      _player.play().catchError((Object error) {
        if (!_ownsQuran(generation, trackId)) return;
        state = state.copyWith(
          playing: false,
          buffering: false,
          error: error.toString(),
        );
      }),
    );
  }

  bool _ownsQuran(int generation, String trackId) =>
      !_disposed &&
      generation == _sourceGeneration &&
      _activeSourceIntent == _sourceIntent &&
      state.standalone == null &&
      state.track?.id == trackId;

  /// With [clipStart] or [clipEnd] only that part of the file plays, for
  /// example one word of a surah track; the item then stops at its end.
  Future<void> loadStandalone({
    required String id,
    required String url,
    required String title,
    String album = 'IQRO',
    String contentType = 'standalone',
    String? artist,
    Uri? artUri,
    Duration? duration,
    Map<String, dynamic>? extras,
    bool autoplay = true,
    Object? owner,
    double speed = 1,
    Duration? clipStart,
    Duration? clipEnd,
  }) {
    final navigationEpoch = _navigationEpoch;
    final uri = validateIqroStreamingAudioUrl(url);
    final mediaItem = buildIqroStandaloneMediaItem(
      id: id,
      title: title,
      album: album,
      contentType: contentType,
      artist: artist,
      artUri: artUri,
      duration: duration,
      extras: extras,
    );
    final sourceIntent = _beginSourceIntent(
      standaloneMediaId: mediaItem.id,
      standaloneOwner: owner,
    );
    return _serializeSource(() async {
      if (_disposed ||
          sourceIntent.intent != _sourceIntent ||
          navigationEpoch != _navigationEpoch) {
        return;
      }
      final generation = ++_sourceGeneration;
      _sourceTransitionActive = true;
      final repeatEnabled = state.standalone?.repeatEnabled ?? false;
      try {
        await _persistCurrent();
        await sourceIntent.interruption;
        if (_disposed ||
            sourceIntent.intent != _sourceIntent ||
            generation != _sourceGeneration) {
          return;
        }
        _sleepTimer?.cancel();
        _persistenceTimer?.cancel();
        if (_player.playing) await _player.pause();
        if (_disposed ||
            sourceIntent.intent != _sourceIntent ||
            generation != _sourceGeneration) {
          return;
        }

        final requestedDuration = duration == null || duration <= Duration.zero
            ? Duration.zero
            : duration;
        state = IqroAudioState(
          speed: state.speed,
          repeatEnabled: state.repeatEnabled,
          queueMode: state.queueMode,
          standalone: IqroStandaloneAudioState(
            uri: uri,
            mediaItem: mediaItem,
            loading: true,
            duration: requestedDuration,
            repeatEnabled: repeatEnabled,
            speed: speed,
          ),
        );
        _activeSourceIntent = sourceIntent.intent;
        final source = buildIqroStandaloneAudioSource(
          uri: uri,
          mediaItem: mediaItem,
        );
        final resolvedDuration = await _player.setAudioSource(
          clipStart == null && clipEnd == null
              ? source
              : ClippingAudioSource(
                  child: source,
                  start: clipStart,
                  end: clipEnd,
                  tag: mediaItem,
                  duration: clipStart != null && clipEnd != null
                      ? clipEnd - clipStart
                      : null,
                ),
        );
        if (!_ownsStandalone(generation, mediaItem.id)) return;
        await _player.setSpeed(speed);
        if (!_ownsStandalone(generation, mediaItem.id)) return;
        await _player.setLoopMode(repeatEnabled ? LoopMode.one : LoopMode.off);
        if (!_ownsStandalone(generation, mediaItem.id)) return;
        final normalizedDuration =
            resolvedDuration == null || resolvedDuration <= Duration.zero
            ? requestedDuration
            : resolvedDuration;
        state = state.copyWith(
          standalone: state.standalone!.copyWith(
            loading: false,
            duration: normalizedDuration,
            clearError: true,
          ),
        );
        if (navigationEpoch != _navigationEpoch) {
          await _player.pause();
          if (_ownsStandalone(generation, mediaItem.id)) {
            state = state.copyWith(
              standalone: state.standalone!.copyWith(
                loading: false,
                playing: false,
              ),
            );
          }
          return;
        }
        if (autoplay) _startStandalonePlayback(generation, mediaItem.id);
      } on Object catch (error) {
        if (_disposed || sourceIntent.intent != _sourceIntent) return;
        if (_ownsStandalone(generation, mediaItem.id)) {
          state = state.copyWith(
            standalone: state.standalone!.copyWith(
              loading: false,
              playing: false,
              error: error.toString(),
            ),
          );
        }
        rethrow;
      } finally {
        _sourceTransitionActive = false;
      }
    });
  }

  Future<void> toggleStandalone(String mediaId, {Object? owner}) {
    final request = _matchingStandaloneRequest(mediaId, owner);
    if (request == null) return Future<void>.value();
    final generation = _sourceGeneration;
    return _serializeSource(() async {
      if (!_ownsStandaloneRequest(generation, request)) return;
      if (_player.processingState == ProcessingState.completed) {
        await _player.pause();
        if (!_ownsStandaloneRequest(generation, request)) return;
        await _player.seek(Duration.zero);
        if (_ownsStandaloneRequest(generation, request)) {
          _startStandalonePlayback(generation, mediaId);
        }
        return;
      }
      if (_player.playing) {
        await _player.pause();
        if (_ownsStandaloneRequest(generation, request)) {
          state = state.copyWith(
            standalone: state.standalone!.copyWith(playing: false),
          );
        }
        return;
      }
      _startStandalonePlayback(generation, mediaId);
    });
  }

  Future<void> seekStandalone(
    String mediaId,
    Duration position, {
    Object? owner,
  }) {
    final request = _matchingStandaloneRequest(mediaId, owner);
    if (request == null) return Future<void>.value();
    final generation = _sourceGeneration;
    return _serializeSource(() async {
      if (!_ownsStandaloneRequest(generation, request)) return;
      final standalone = state.standalone!;
      final target = clampIqroAudioPosition(position, standalone.duration);
      await _player.seek(target);
      if (_ownsStandaloneRequest(generation, request)) {
        state = state.copyWith(
          standalone: state.standalone!.copyWith(
            position: target,
            clearError: true,
          ),
        );
      }
    });
  }

  /// Lets the app-shell player control the current standalone item without
  /// giving route-owned UI access to another route's owner token.
  Future<void> toggleStandaloneFromGlobalPlayer(String mediaId) {
    final request = _standaloneRequest;
    if (request == null ||
        request.mediaId != mediaId ||
        request.intent != _sourceIntent ||
        state.standalone?.mediaItem.id != mediaId) {
      return Future<void>.value();
    }
    return toggleStandalone(mediaId, owner: request.owner);
  }

  Future<void> toggleStandaloneRepeat(String mediaId, {Object? owner}) {
    final request = _matchingStandaloneRequest(mediaId, owner);
    if (request == null) return Future<void>.value();
    final generation = _sourceGeneration;
    return _serializeSource(() async {
      if (!_ownsStandaloneRequest(generation, request)) return;
      final enabled = !state.standalone!.repeatEnabled;
      await _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);
      if (_ownsStandaloneRequest(generation, request)) {
        state = state.copyWith(
          standalone: state.standalone!.copyWith(
            repeatEnabled: enabled,
            clearError: true,
          ),
        );
      }
    });
  }

  /// Sets the playback speed of the standalone item. Loading another item
  /// starts it at its requested speed, 1× by default.
  Future<void> setStandaloneSpeed(
    String mediaId,
    double speed, {
    Object? owner,
  }) {
    final request = _matchingStandaloneRequest(mediaId, owner);
    if (request == null) return Future<void>.value();
    final generation = _sourceGeneration;
    return _serializeSource(() async {
      if (!_ownsStandaloneRequest(generation, request)) return;
      await _player.setSpeed(speed);
      if (_ownsStandaloneRequest(generation, request)) {
        state = state.copyWith(
          standalone: state.standalone!.copyWith(speed: speed),
        );
      }
    });
  }

  Future<void> stopStandalone(String mediaId, {Object? owner}) {
    final request = _standaloneRequest;
    if (request == null ||
        request.mediaId != mediaId ||
        request.intent != _sourceIntent ||
        !identical(request.owner, owner)) {
      return Future<void>.value();
    }
    final stopIntent = ++_sourceIntent;
    ++_sourceGeneration;
    final interruption = _interruptCurrentSource();
    return _serializeSource(() async {
      if (_disposed || stopIntent != _sourceIntent) return;
      await interruption;
      if (_disposed || stopIntent != _sourceIntent) return;
      await _player.clearAudioSources();
      if (_disposed || stopIntent != _sourceIntent) return;
      if (state.standalone?.mediaItem.id == mediaId) {
        state = IqroAudioState(
          speed: state.speed,
          repeatEnabled: state.repeatEnabled,
          queueMode: state.queueMode,
        );
        _activeSourceIntent = -1;
      }
      if (_standaloneRequest?.intent == request.intent) {
        _standaloneRequest = null;
      }
    });
  }

  /// Stops whichever standalone item [owner] started, if it is still the
  /// current one.
  Future<void> stopStandaloneOf(Object owner) {
    final request = _standaloneRequest;
    if (request == null || !identical(request.owner, owner)) {
      return Future<void>.value();
    }
    return stopStandalone(request.mediaId, owner: owner);
  }

  void _startStandalonePlayback(int generation, String mediaId) {
    if (!_ownsStandalone(generation, mediaId)) return;
    state = state.copyWith(
      standalone: state.standalone!.copyWith(playing: true, clearError: true),
    );
    unawaited(
      _player.play().catchError((Object error) {
        if (!_ownsStandalone(generation, mediaId)) return;
        state = state.copyWith(
          standalone: state.standalone!.copyWith(
            loading: false,
            playing: false,
            error: error.toString(),
          ),
        );
      }),
    );
  }

  bool _ownsStandalone(int generation, String mediaId) =>
      !_disposed &&
      generation == _sourceGeneration &&
      _activeSourceIntent == _sourceIntent &&
      state.standalone?.mediaItem.id == mediaId;

  _StandaloneRequest? _matchingStandaloneRequest(
    String mediaId,
    Object? owner,
  ) {
    final request = _standaloneRequest;
    if (request == null ||
        request.mediaId != mediaId ||
        request.intent != _sourceIntent ||
        !identical(request.owner, owner)) {
      return null;
    }
    return request;
  }

  bool _ownsStandaloneRequest(int generation, _StandaloneRequest request) {
    final current = _standaloneRequest;
    return current != null &&
        current.intent == request.intent &&
        current.mediaId == request.mediaId &&
        identical(current.owner, request.owner) &&
        _ownsStandalone(generation, request.mediaId);
  }

  MediaItem _mediaItemFor({
    required AudioTrack track,
    required Reciter reciter,
    required String surahName,
    int? startAyah,
    int? endAyah,
    Duration? clipStart,
    Duration? clipEnd,
  }) {
    final clipDuration =
        clipStart != null && clipEnd != null && clipEnd > clipStart
        ? clipEnd - clipStart
        : null;
    final rangeLabel = startAyah == null
        ? ''
        : startAyah == endAyah || endAyah == null
        ? ' · $startAyah'
        : ' · $startAyah–$endAyah';
    return MediaItem(
      id: startAyah == null
          ? track.id
          : '${track.id}:$startAyah-${endAyah ?? startAyah}',
      album: 'IQRO · Quran',
      title: '$surahName$rangeLabel',
      artist: reciter.nameEn,
      duration:
          clipDuration ??
          (track.duration == Duration.zero ? null : track.duration),
      artUri: reciter.portraitUrl == null
          ? null
          : Uri.tryParse(reciter.portraitUrl!),
    );
  }

  Future<void> seek(Duration position) {
    final generation = _sourceGeneration;
    final trackId = state.track?.id;
    if (trackId == null || state.standalone != null) {
      return Future<void>.value();
    }
    return _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      await _player.seek(state.playerPositionForLogical(position));
    });
  }

  Future<void> seekInActiveRange(
    Duration relativePosition, {
    String? expectedTrackId,
    int? expectedStartAyah,
    int? expectedEndAyah,
  }) {
    final generation = _sourceGeneration;
    final trackId = state.track?.id;
    if (trackId == null || state.standalone != null) {
      return Future<void>.value();
    }
    if (expectedTrackId != null &&
        (trackId != expectedTrackId ||
            state.rangeStartAyah != expectedStartAyah ||
            state.rangeEndAyah != expectedEndAyah)) {
      return Future<void>.value();
    }
    return _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      if (expectedTrackId != null &&
          (state.track?.id != expectedTrackId ||
              state.rangeStartAyah != expectedStartAyah ||
              state.rangeEndAyah != expectedEndAyah)) {
        return;
      }
      final clamped = relativePosition.inMilliseconds.clamp(
        0,
        state.effectiveDuration.inMilliseconds,
      );
      await _player.seek(Duration(milliseconds: clamped.toInt()));
    });
  }

  Future<void> skipAyah(int delta) async {
    if (state.segments.isEmpty) {
      return seekInActiveRange(
        state.relativePosition + Duration(seconds: 30 * delta),
      );
    }
    final start = state.rangeStartAyah ?? state.segments.first.ayah;
    final end = state.rangeEndAyah ?? state.segments.last.ayah;
    final current = state.displayedAyah ?? start;
    final target = (current + delta).clamp(start, end);
    final segment = state.segmentForAyah(target);
    if (segment != null) {
      await seek(segment.start);
    }
  }

  Future<void> setAyahRange(
    int startAyah,
    int endAyah, {
    bool autoplay = true,
  }) {
    if (startAyah > endAyah) {
      throw ArgumentError('The start ayah must not be after the end ayah');
    }
    final start = state.segmentForAyah(startAyah);
    final end = state.segmentForAyah(endAyah);
    if (start == null || end == null) {
      throw StateError('The selected ayah range has no audio timings');
    }
    if (end.end <= start.start) {
      throw StateError('The selected ayah range has invalid audio timings');
    }
    final track = state.track;
    final reciter = state.reciter;
    if (track == null || reciter == null) {
      throw StateError('No audio track is loaded');
    }
    final surahName = state.surahName;
    final sourceIntent = _beginSourceIntent();
    return _serializeSource(
      () => _setAyahRange(
        start: start,
        end: end,
        track: track,
        reciter: reciter,
        surahName: surahName,
        autoplay: autoplay,
        intent: sourceIntent.intent,
        interruption: sourceIntent.interruption,
      ),
    );
  }

  Future<void> _setAyahRange({
    required AudioSegment start,
    required AudioSegment end,
    required AudioTrack track,
    required Reciter reciter,
    required String surahName,
    required bool autoplay,
    required int intent,
    required Future<void> interruption,
  }) async {
    if (_disposed || intent != _sourceIntent) return;
    final generation = ++_sourceGeneration;
    _sourceTransitionActive = true;
    try {
      await interruption;
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration) {
        return;
      }
      if (_player.playing) await _player.pause();
      if (_disposed ||
          intent != _sourceIntent ||
          generation != _sourceGeneration) {
        return;
      }
      state = state.copyWith(
        buffering: true,
        position: start.start,
        activeAyah: start.ayah,
        rangeStartAyah: start.ayah,
        rangeEndAyah: end.ayah,
        clearError: true,
      );
      _activeSourceIntent = intent;
      await _player.setAudioSource(
        buildIqroAudioSource(
          track: track,
          mediaItem: _mediaItemFor(
            track: track,
            reciter: reciter,
            surahName: surahName,
            startAyah: start.ayah,
            endAyah: end.ayah,
            clipStart: start.start,
            clipEnd: end.end,
          ),
          start: start.start,
          end: end.end,
        ),
      );
      if (!_ownsQuran(generation, track.id)) return;
      await _player.setSpeed(state.speed);
      if (!_ownsQuran(generation, track.id)) return;
      await _player.setLoopMode(
        state.repeatEnabled ? LoopMode.one : LoopMode.off,
      );
      if (!_ownsQuran(generation, track.id)) return;
      _schedulePersistence(immediate: true);
      if (autoplay) _startQuranPlayback(generation, track.id);
    } on Object catch (error) {
      if (_disposed || intent != _sourceIntent) return;
      if (_ownsQuran(generation, track.id)) {
        state = state.copyWith(
          playing: false,
          buffering: false,
          error: error.toString(),
        );
      }
      rethrow;
    } finally {
      _sourceTransitionActive = false;
    }
  }

  Future<void> setSpeed(double speed) {
    final generation = _sourceGeneration;
    final trackId = state.track?.id;
    if (trackId == null || state.standalone != null) {
      return Future<void>.value();
    }
    return _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      await _player.setSpeed(speed);
      if (!_ownsQuran(generation, trackId)) return;
      state = state.copyWith(speed: speed);
      _schedulePersistence(immediate: true);
    });
  }

  /// The media card's speed button and the rate command of iOS Now Playing:
  /// they change the Audio tab's speed, never another section's.
  Future<void> setListeningSpeed(double speed) {
    if (state.channel != AudioPlaybackChannel.listening ||
        state.standalone != null) {
      return Future<void>.value();
    }
    return setSpeed(speed);
  }

  void updateReciterMetadata(Reciter reciter, {String? currentReciterId}) {
    if (_disposed || state.standalone != null) return;
    if (state.reciter?.id != (currentReciterId ?? reciter.id)) return;
    state = state.copyWith(reciter: reciter);
    _schedulePersistence(immediate: true);
  }

  Future<void> toggleRepeat() {
    final generation = _sourceGeneration;
    final trackId = state.track?.id;
    if (trackId == null || state.standalone != null) {
      return Future<void>.value();
    }
    return _serializeSource(() async {
      if (!_ownsQuran(generation, trackId)) return;
      final enabled = !state.repeatEnabled;
      await _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);
      if (!_ownsQuran(generation, trackId)) return;
      state = state.copyWith(repeatEnabled: enabled);
      if (state.playing) _prefetchListeningQueue();
      _schedulePersistence(immediate: true);
    });
  }

  /// The mode is kept with the listening snapshot and survives a restart.
  void setQueueMode(ListeningQueueMode mode) {
    if (_disposed || state.queueMode == mode) return;
    state = state.copyWith(queueMode: mode);
    if (state.playing) _prefetchListeningQueue();
    _schedulePersistence(immediate: true);
  }

  /// The lock screen's surah buttons: the nearest held surah that way, past
  /// the ends only in the loop mode.
  Future<void> skipListeningSurah(int direction) async {
    final source = _queueSource;
    final track = state.track;
    final reciter = state.reciter;
    if (_disposed ||
        source == null ||
        track == null ||
        reciter == null ||
        state.standalone != null ||
        state.channel != AudioPlaybackChannel.listening) {
      return;
    }
    final intent = _sourceIntent;
    final generation = _sourceGeneration;
    final ListeningQueueEntry next;
    try {
      final held = await source.heldSurahs(track.recitationId);
      final target = adjacentQueueSurah(
        held,
        track.surah,
        direction,
        state.queueMode,
      );
      if (target == null) return;
      final prefetch = _queuePrefetch;
      final entry = prefetch?.trackId == track.id && prefetch?.target == target
          ? prefetch?.entry
          : null;
      next = entry ?? await source.entry(track.recitationId, target);
    } on Object {
      // Offline without the surah: the lock screen button does nothing.
      return;
    }
    if (intent != _sourceIntent || !_ownsQuran(generation, track.id)) return;
    await _loadQueuedSurah(next, reciter);
  }

  void _prefetchListeningQueue() {
    final source = _queueSource;
    final track = state.track;
    final mode = state.queueMode;
    if (source == null ||
        track == null ||
        state.standalone != null ||
        state.channel != AudioPlaybackChannel.listening ||
        state.repeatEnabled ||
        state.hasActiveRange ||
        mode == ListeningQueueMode.stop) {
      return;
    }
    final current = _queuePrefetch;
    if (current != null &&
        current.trackId == track.id &&
        current.mode == mode) {
      return;
    }
    final prefetch = _QueuePrefetch(trackId: track.id, mode: mode);
    _queuePrefetch = prefetch;
    unawaited(() async {
      try {
        final held = await source.heldSurahs(track.recitationId);
        final target = surahAfter(held, track.surah, mode);
        prefetch.target = target;
        if (target != null) {
          prefetch.entry = await source.entry(track.recitationId, target);
        }
        prefetch.resolved = true;
      } on Object {
        // The end of the surah asks again.
        if (identical(_queuePrefetch, prefetch)) _queuePrefetch = null;
      }
    }());
  }

  /// At the natural end of a listening surah: plays what the queue mode
  /// holds next. False leaves the finished source to pause as before.
  bool _followListeningQueue({required int generation, required int intent}) {
    final source = _queueSource;
    final track = state.track;
    final reciter = state.reciter;
    final mode = state.queueMode;
    if (source == null ||
        track == null ||
        reciter == null ||
        _sourceTransitionActive ||
        state.standalone != null ||
        state.channel != AudioPlaybackChannel.listening ||
        state.repeatEnabled ||
        state.hasActiveRange ||
        mode == ListeningQueueMode.stop) {
      return false;
    }
    final prefetch = _queuePrefetch;
    final prefetched =
        prefetch != null &&
        prefetch.resolved &&
        prefetch.trackId == track.id &&
        prefetch.mode == mode;
    if (prefetched && prefetch.target == null) return false;
    bool owns() =>
        !_disposed &&
        intent == _sourceIntent &&
        _ownsQuran(generation, track.id) &&
        _player.processingState == ProcessingState.completed;
    unawaited(
      () async {
        var entry = prefetched ? prefetch.entry : null;
        if (entry == null) {
          // Not asked for yet: the finished surah pauses meanwhile, as before.
          await _serializeSource(() async {
            if (owns()) await _player.pause();
          });
          final held = await source.heldSurahs(track.recitationId);
          final target = surahAfter(held, track.surah, mode);
          if (target == null) return;
          entry = await source.entry(track.recitationId, target);
        }
        final next = entry;
        await _serializeSource(() async {
          if (owns()) unawaited(_loadQueuedSurah(next, reciter));
        });
      }().catchError((Object _) {}),
    );
    return true;
  }

  /// Loads a surah of the same recitation and plays it. Unlike a manual load
  /// it keeps the finished source's platform player, so the queue goes on in
  /// the background.
  Future<void> _loadQueuedSurah(ListeningQueueEntry entry, Reciter reciter) {
    final intent = ++_sourceIntent;
    final interruption = _sourceTransitionActive
        ? _interruptCurrentSource()
        : null;
    return _serializeSource(
      () => _loadPlayback(
        playback: entry.playback.normalized(),
        reciter: reciter,
        source: AudioPlaybackSource.audio,
        channel: AudioPlaybackChannel.listening,
        surahName: entry.surahName,
        autoplay: true,
        intent: intent,
        interruption: interruption,
      ),
    );
  }

  void setSleepTimer(Duration? duration) {
    if (_disposed || !state.active || state.standalone != null) return;
    _sleepTimer?.cancel();
    if (duration == null) {
      state = state.copyWith(clearSleepTimer: true);
      return;
    }
    state = state.copyWith(sleepTimerMinutes: duration.inMinutes);
    _sleepTimer = Timer(duration, () {
      unawaited(
        _serializeSource(() async {
          if (_disposed || !state.active || state.standalone != null) return;
          await _player.pause();
          if (_disposed || !state.active || state.standalone != null) return;
          state = state.copyWith(clearSleepTimer: true);
        }).catchError((Object _) {}),
      );
    });
  }

  Future<void> stop() => _stopCurrentSource();

  Future<void> _stopCurrentSource({bool preserveMemorizationSession = false}) {
    if (!preserveMemorizationSession) {
      _memorizationSessionActive = false;
      _listeningSnapshotBeforeMemorization = null;
      _pendingRestoreSnapshot = null;
    }
    final clearStoredPlayback =
        !preserveMemorizationSession &&
        state.standalone == null &&
        state.track != null &&
        state.channel == AudioPlaybackChannel.listening;
    final intent = ++_sourceIntent;
    ++_sourceGeneration;
    final interruption = preserveMemorizationSession
        ? _pauseAndInterruptCurrentSource()
        : _interruptCurrentSource();
    return _serializeSource(() async {
      if (_disposed || intent != _sourceIntent) return;
      _sleepTimer?.cancel();
      _persistenceTimer?.cancel();
      await interruption;
      if (_disposed || intent != _sourceIntent) return;
      await _player.clearAudioSources();
      if (_disposed || intent != _sourceIntent) return;
      state = IqroAudioState(queueMode: state.queueMode);
      _activeSourceIntent = -1;
      _standaloneRequest = null;
      if (clearStoredPlayback) {
        _lastListeningSnapshot = null;
        await _playbackStore?.clear();
        _publishListeningMedia();
      }
    });
  }

  void _schedulePersistence({bool immediate = false}) {
    if (_disposed ||
        _restoring ||
        _playbackStore == null ||
        !state.active ||
        state.channel != AudioPlaybackChannel.listening) {
      return;
    }
    if (immediate) {
      _persistenceTimer?.cancel();
      _persistenceTimer = null;
      unawaited(_persistCurrent());
      return;
    }
    // Throttle, not debounce: position ticks arrive every 16-200 ms while
    // playing, so restarting the timer on each tick would never save anything.
    // The pending write reads the latest state when it fires.
    if (_persistenceTimer?.isActive ?? false) return;
    _persistenceTimer = Timer(
      _persistenceDelay,
      () => unawaited(_persistCurrent()),
    );
  }

  Future<void> _persistCurrent() async {
    final store = _playbackStore;
    final track = state.track;
    final reciter = state.reciter;
    if (track == null ||
        reciter == null ||
        state.channel != AudioPlaybackChannel.listening) {
      return;
    }
    final snapshot = AudioPlaybackSnapshot(
      playback: SurahPlayback(track: track, segments: state.segments),
      reciter: reciter,
      surahName: state.surahName,
      position: state.position,
      speed: state.speed,
      repeatEnabled: state.repeatEnabled,
      rangeStartAyah: state.rangeStartAyah,
      rangeEndAyah: state.rangeEndAyah,
      savedAt: DateTime.now().toUtc(),
      queueMode: state.queueMode,
    );
    _lastListeningSnapshot = snapshot;
    if (store == null) return;
    try {
      await store.write(snapshot);
    } on Object {
      // Playback must continue even if local state persistence is unavailable.
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _persistenceTimer?.cancel();
    final persistence = _persistCurrent();
    _disposed = true;
    _removeMediaListener?.call();
    _mediaService?.unbind(this);
    ++_sourceGeneration;
    ++_sourceIntent;
    _sleepTimer?.cancel();
    final playerDisposal = _player.dispose().catchError((Object _) {});
    unawaited(
      _disposeResources(persistence, playerDisposal).catchError((Object _) {}),
    );
    super.dispose();
  }

  Future<void> _disposeResources(
    Future<void> persistence,
    Future<void> playerDisposal,
  ) async {
    await persistence;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await playerDisposal;
  }
}
