import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/reminders/reminder_models.dart';

enum ReaderMode { text, mushaf }

enum DailyUnit { minutes, pages, ayahs }

enum RecitationPreferenceRole { listening, mushaf, memorization }

const defaultReaderArabicFontSize = 30.0;
const minReaderArabicFontSize = 24.0;
const maxReaderArabicFontSize = 40.0;
const defaultReaderLineHeight = 1.9;

/// The Arabic size of the plain text a swipe opens from the reader: larger
/// by default, and its own, so the cards keep theirs.
const defaultReaderFlowFontSize = 40.0;
const minReaderFlowFontSize = 24.0;
const maxReaderFlowFontSize = 72.0;
const minReaderLineHeight = 1.5;
const maxReaderLineHeight = 2.4;
const defaultReaderAyahSpacing = 10.0;
const minReaderAyahSpacing = 4.0;
const maxReaderAyahSpacing = 20.0;
const defaultPreferredAudioQuality = 'auto';
const defaultPlayerBackgroundId = 'bundled:desert-night';
const defaultReminderAdhan = ReminderAdhan.makkah;
const supportedAudioQualityPreferences = <String>{
  defaultPreferredAudioQuality,
  'economy',
  'standard',
  'high',
};

/// The mini player shows that it folds at most this many times.
const miniPlayerHintLimit = 5;

/// The reader shows that its text can be swiped this many times at most.
const readerSwipeHintLimit = 3;

class AppPreferences {
  const AppPreferences({
    required this.onboardingComplete,
    required this.locale,
    required this.themeMode,
    required this.readerMode,
    required this.mushafVariant,
    required this.goal,
    required this.dailyUnit,
    required this.dailyTarget,
    this.readerArabicFontSize = defaultReaderArabicFontSize,
    this.readerLineHeight = defaultReaderLineHeight,
    this.readerAyahSpacing = defaultReaderAyahSpacing,
    this.readerFocusMode = false,
    this.readerFlowFontSize = defaultReaderFlowFontSize,
    this.readerHaptics = true,
    this.duaShowTransliteration = true,
    this.duaShowTranslation = true,
    this.hijriAdjustment = 0,
    this.preferredTranslationSourceId,
    this.preferredTafsirSourceId,
    this.readerShowTafsir = true,
    this.preferredRecitationId,
    this.listeningRecitationId,
    this.mushafRecitationId,
    this.memorizationDefaultRecitationId,
    this.preferredAudioQuality = defaultPreferredAudioQuality,
    this.playerBackgroundId = defaultPlayerBackgroundId,
    this.reminderAdhan = defaultReminderAdhan,
    this.reminderSoundChecked = false,
    this.mushafNight = false,
    this.playerHintsShown = 0,
    this.playerHintShownAt,
    this.readerSwipeHintsShown = 0,
    this.recitationNoticeSeen = false,
    this.notificationsAsked = false,
  });

  const AppPreferences.defaults()
    : onboardingComplete = false,
      locale = 'ru',
      themeMode = ThemeMode.system,
      readerMode = ReaderMode.text,
      mushafVariant = defaultMushafVariant,
      goal = 'reading',
      dailyUnit = DailyUnit.pages,
      dailyTarget = 6,
      readerArabicFontSize = defaultReaderArabicFontSize,
      readerLineHeight = defaultReaderLineHeight,
      readerAyahSpacing = defaultReaderAyahSpacing,
      readerFocusMode = false,
      readerFlowFontSize = defaultReaderFlowFontSize,
      readerHaptics = true,
      duaShowTransliteration = true,
      duaShowTranslation = true,
      hijriAdjustment = 0,
      preferredTranslationSourceId = null,
      preferredTafsirSourceId = null,
      readerShowTafsir = true,
      preferredRecitationId = null,
      listeningRecitationId = null,
      mushafRecitationId = null,
      memorizationDefaultRecitationId = null,
      preferredAudioQuality = defaultPreferredAudioQuality,
      playerBackgroundId = defaultPlayerBackgroundId,
      reminderAdhan = defaultReminderAdhan,
      reminderSoundChecked = false,
      mushafNight = false,
      playerHintsShown = 0,
      playerHintShownAt = null,
      readerSwipeHintsShown = 0,
      recitationNoticeSeen = false,
      notificationsAsked = false;

  final bool onboardingComplete;
  final String locale;
  final ThemeMode themeMode;
  final ReaderMode readerMode;
  final String mushafVariant;
  final String goal;
  final DailyUnit dailyUnit;
  final int dailyTarget;
  final double readerArabicFontSize;
  final double readerLineHeight;
  final double readerAyahSpacing;
  final bool readerFocusMode;
  final double readerFlowFontSize;
  final bool readerHaptics;

  /// What du'a cards show besides the Arabic, which they always show.
  final bool duaShowTransliteration;
  final bool duaShowTranslation;
  final int hijriAdjustment;
  final int? preferredTranslationSourceId;
  final int? preferredTafsirSourceId;

  /// The reader shows the tafsir under the ayahs until the reader says not
  /// to, where a tafsir in the app's language exists.
  final bool readerShowTafsir;

  /// Legacy alias kept for old callers and persisted clients.
  ///
  /// New code must use [listeningRecitationId], [mushafRecitationId], or
  /// [memorizationDefaultRecitationId] according to the playback role.
  final String? preferredRecitationId;
  final String? listeningRecitationId;
  final String? mushafRecitationId;
  final String? memorizationDefaultRecitationId;
  final String preferredAudioQuality;
  final String playerBackgroundId;
  final ReminderAdhan reminderAdhan;

  /// The reminder sound check has run on this device.
  final bool reminderSoundChecked;

  /// The Mushaf's pages on dark paper, for reading at night.
  final bool mushafNight;

  /// How often the mini player has shown that it folds; the limit once someone
  /// has folded it by hand.
  final int playerHintsShown;
  final DateTime? playerHintShownAt;
  final int readerSwipeHintsShown;

  /// The reader has read what the recitation check does with the voice and
  /// turned its microphone on.
  final bool recitationNoticeSeen;

  /// The app has asked the system for notifications. iOS asks the reader
  /// once: after an answer it gives the same one without asking, and only
  /// its settings change it.
  final bool notificationsAsked;

  AppPreferences copyWith({
    bool? onboardingComplete,
    String? locale,
    ThemeMode? themeMode,
    ReaderMode? readerMode,
    String? mushafVariant,
    String? goal,
    DailyUnit? dailyUnit,
    int? dailyTarget,
    double? readerArabicFontSize,
    double? readerLineHeight,
    double? readerAyahSpacing,
    bool? readerFocusMode,
    double? readerFlowFontSize,
    bool? readerHaptics,
    bool? duaShowTransliteration,
    bool? duaShowTranslation,
    int? hijriAdjustment,
    int? preferredTranslationSourceId,
    int? preferredTafsirSourceId,
    bool? readerShowTafsir,
    String? preferredRecitationId,
    String? listeningRecitationId,
    String? mushafRecitationId,
    String? memorizationDefaultRecitationId,
    String? preferredAudioQuality,
    String? playerBackgroundId,
    ReminderAdhan? reminderAdhan,
    bool? reminderSoundChecked,
    bool? mushafNight,
    int? playerHintsShown,
    DateTime? playerHintShownAt,
    int? readerSwipeHintsShown,
    bool? recitationNoticeSeen,
    bool? notificationsAsked,
  }) {
    final nextListening =
        listeningRecitationId ??
        preferredRecitationId ??
        this.listeningRecitationId;
    return AppPreferences(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      readerMode: readerMode ?? this.readerMode,
      mushafVariant: mushafVariant ?? this.mushafVariant,
      goal: goal ?? this.goal,
      dailyUnit: dailyUnit ?? this.dailyUnit,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      readerArabicFontSize: readerArabicFontSize ?? this.readerArabicFontSize,
      readerLineHeight: readerLineHeight ?? this.readerLineHeight,
      readerAyahSpacing: readerAyahSpacing ?? this.readerAyahSpacing,
      readerFocusMode: readerFocusMode ?? this.readerFocusMode,
      readerFlowFontSize: readerFlowFontSize ?? this.readerFlowFontSize,
      readerHaptics: readerHaptics ?? this.readerHaptics,
      duaShowTransliteration:
          duaShowTransliteration ?? this.duaShowTransliteration,
      duaShowTranslation: duaShowTranslation ?? this.duaShowTranslation,
      hijriAdjustment: (hijriAdjustment ?? this.hijriAdjustment).clamp(-2, 2),
      preferredTranslationSourceId:
          preferredTranslationSourceId ?? this.preferredTranslationSourceId,
      preferredTafsirSourceId:
          preferredTafsirSourceId ?? this.preferredTafsirSourceId,
      readerShowTafsir: readerShowTafsir ?? this.readerShowTafsir,
      preferredRecitationId: preferredRecitationId ?? nextListening,
      listeningRecitationId: nextListening,
      mushafRecitationId: mushafRecitationId ?? this.mushafRecitationId,
      memorizationDefaultRecitationId:
          memorizationDefaultRecitationId ??
          this.memorizationDefaultRecitationId,
      preferredAudioQuality:
          preferredAudioQuality ?? this.preferredAudioQuality,
      playerBackgroundId: playerBackgroundId ?? this.playerBackgroundId,
      reminderAdhan: reminderAdhan ?? this.reminderAdhan,
      reminderSoundChecked: reminderSoundChecked ?? this.reminderSoundChecked,
      mushafNight: mushafNight ?? this.mushafNight,
      playerHintsShown: playerHintsShown ?? this.playerHintsShown,
      playerHintShownAt: playerHintShownAt ?? this.playerHintShownAt,
      readerSwipeHintsShown:
          readerSwipeHintsShown ?? this.readerSwipeHintsShown,
      recitationNoticeSeen: recitationNoticeSeen ?? this.recitationNoticeSeen,
      notificationsAsked: notificationsAsked ?? this.notificationsAsked,
    );
  }
}

class PreferencesStore {
  PreferencesStore(this._preferences);

  static const supportedLocales = <String>{'ru', 'en', 'ar', 'tr'};
  // Additional Mushafs become selectable only after the backend publishes
  // verified native page assets and hit maps for the mobile client.
  static const supportedMushafVariants = <String>{defaultMushafVariant};
  final SharedPreferences _preferences;

  /// False until the user, or anything that saves preferences, stores one.
  bool get hasStoredLocale => _preferences.containsKey('locale');

  AppPreferences read() => _read(recitationOwnerId: null, accountScoped: false);

  /// Recitation choices belong to the active account. Other app settings are
  /// still shared on this device.
  AppPreferences readForAccount(String? ownerId) =>
      _read(recitationOwnerId: ownerId, accountScoped: true);

  /// The answer on the statistics card, kept for this device whatever account
  /// is signed in: «granted», «denied» or nothing yet. The site keeps it under
  /// the same name in localStorage.
  String? get analyticsConsent =>
      _preferences.getString('iqro_analytics_consent_v1');

  Future<void> writeAnalyticsConsent(String value) =>
      _preferences.setString('iqro_analytics_consent_v1', value);

  /// The one reminder after a refusal (`AnalyticsReminder`), as JSON.
  String? get analyticsReminder =>
      _preferences.getString('iqro_analytics_reminder_v1');

  Future<void> writeAnalyticsReminder(String value) =>
      _preferences.setString('iqro_analytics_reminder_v1', value);

  /// Google Play update checks on this device (`app_update_controller.dart`):
  /// the last check, «Позже» and an accepted download, as JSON.
  String? get appUpdateRecord => _preferences.getString('iqro_app_update_v1');

  Future<void> writeAppUpdateRecord(String value) =>
      _preferences.setString('iqro_app_update_v1', value);

  /// Whether this device has asked the store's own rating window
  /// (`store_review_prompt.dart`): it is asked once.
  bool get storeReviewAsked =>
      _preferences.getBool('iqro_store_review_asked_v1') ?? false;

  Future<void> markStoreReviewAsked() =>
      _preferences.setBool('iqro_store_review_asked_v1', true);

  AppPreferences _read({
    required String? recitationOwnerId,
    required bool accountScoped,
  }) {
    final locale = _preferences.getString('locale') ?? 'ru';
    final legacyRecitationId = accountScoped
        ? null
        : _preferences.getString('reader_recitation_id');
    final listeningRecitationId = accountScoped
        ? _accountRecitation(
            recitationOwnerId,
            RecitationPreferenceRole.listening,
          )
        : _preferences.getString('audio_listening_recitation_id') ??
              legacyRecitationId;
    return AppPreferences(
      onboardingComplete: _preferences.getBool('onboarding_complete') ?? false,
      locale: supportedLocales.contains(locale) ? locale : 'ru',
      themeMode: _themeFromName(
        _preferences.getString('theme_mode') ?? 'system',
      ),
      readerMode: _preferences.getString('reader_mode') == 'mushaf'
          ? ReaderMode.mushaf
          : ReaderMode.text,
      mushafVariant: _mushafVariant(_preferences.getString('mushaf_variant')),
      goal: _preferences.getString('primary_goal') ?? 'reading',
      dailyUnit: _unitFromName(_preferences.getString('daily_unit') ?? 'pages'),
      dailyTarget: _preferences.getInt('daily_target') ?? 6,
      readerArabicFontSize: _boundedDouble(
        'reader_arabic_font_size',
        defaultReaderArabicFontSize,
        minReaderArabicFontSize,
        maxReaderArabicFontSize,
      ),
      readerLineHeight: _boundedDouble(
        'reader_line_height',
        defaultReaderLineHeight,
        minReaderLineHeight,
        maxReaderLineHeight,
      ),
      readerAyahSpacing: _boundedDouble(
        'reader_ayah_spacing',
        defaultReaderAyahSpacing,
        minReaderAyahSpacing,
        maxReaderAyahSpacing,
      ),
      readerFocusMode: _preferences.getBool('reader_focus_mode') ?? false,
      readerFlowFontSize: _boundedDouble(
        'reader_flow_font_size',
        defaultReaderFlowFontSize,
        minReaderFlowFontSize,
        maxReaderFlowFontSize,
      ),
      readerHaptics: _preferences.getBool('reader_haptics') ?? true,
      duaShowTransliteration:
          _preferences.getBool('dua_show_transliteration') ?? true,
      duaShowTranslation: _preferences.getBool('dua_show_translation') ?? true,
      hijriAdjustment: (_preferences.getInt('hijri_adjustment') ?? 0).clamp(
        -2,
        2,
      ),
      preferredTranslationSourceId: _preferences.getInt(
        'reader_translation_source_id',
      ),
      preferredTafsirSourceId: _preferences.getInt('reader_tafsir_source_id'),
      readerShowTafsir: _preferences.getBool('reader_show_tafsir') ?? true,
      // Migrate the old single choice to each role exactly once by using it
      // as the fallback. Subsequent writes persist independent values.
      preferredRecitationId: listeningRecitationId,
      listeningRecitationId: listeningRecitationId,
      mushafRecitationId: accountScoped
          ? _accountRecitation(
              recitationOwnerId,
              RecitationPreferenceRole.mushaf,
            )
          : _preferences.getString('mushaf_recitation_id') ??
                legacyRecitationId,
      memorizationDefaultRecitationId: accountScoped
          ? _accountRecitation(
              recitationOwnerId,
              RecitationPreferenceRole.memorization,
            )
          : _preferences.getString('memorization_recitation_id') ??
                legacyRecitationId,
      preferredAudioQuality: _audioQuality(
        _preferences.getString('audio_quality'),
      ),
      playerBackgroundId: _playerBackground(
        _preferences.getString('player_background_id'),
      ),
      reminderAdhan:
          ReminderAdhan.values.asNameMap()[_preferences.getString(
            'reminder_adhan',
          )] ??
          defaultReminderAdhan,
      reminderSoundChecked:
          _preferences.getBool('reminder_sound_checked') ?? false,
      mushafNight: _preferences.getBool('mushaf_night') ?? false,
      playerHintsShown: _preferences.getInt('player_hint_count') ?? 0,
      readerSwipeHintsShown:
          _preferences.getInt('reader_swipe_hint_count') ?? 0,
      recitationNoticeSeen:
          _preferences.getBool('recitation_notice_seen') ?? false,
      notificationsAsked: _preferences.getBool('notifications_asked') ?? false,
      playerHintShownAt: DateTime.tryParse(
        _preferences.getString('player_hint_at') ?? '',
      ),
    );
  }

  Future<void> write(
    AppPreferences value, {
    bool includeLegacyRecitations = true,
  }) async {
    await Future.wait(<Future<bool>>[
      _preferences.setBool('onboarding_complete', value.onboardingComplete),
      _preferences.setString('locale', value.locale),
      _preferences.setString('theme_mode', value.themeMode.name),
      _preferences.setString('reader_mode', value.readerMode.name),
      _preferences.setString('mushaf_variant', value.mushafVariant),
      _preferences.setString('primary_goal', value.goal),
      _preferences.setString('daily_unit', value.dailyUnit.name),
      _preferences.setInt('daily_target', value.dailyTarget),
      _preferences.setDouble(
        'reader_arabic_font_size',
        value.readerArabicFontSize,
      ),
      _preferences.setDouble('reader_line_height', value.readerLineHeight),
      _preferences.setDouble('reader_ayah_spacing', value.readerAyahSpacing),
      _preferences.setBool('reader_focus_mode', value.readerFocusMode),
      _preferences.setDouble('reader_flow_font_size', value.readerFlowFontSize),
      _preferences.setBool('reader_haptics', value.readerHaptics),
      _preferences.setBool('reader_show_tafsir', value.readerShowTafsir),
      _preferences.setBool(
        'recitation_notice_seen',
        value.recitationNoticeSeen,
      ),
      _preferences.setBool('notifications_asked', value.notificationsAsked),
      _preferences.setBool(
        'dua_show_transliteration',
        value.duaShowTransliteration,
      ),
      _preferences.setBool('dua_show_translation', value.duaShowTranslation),
      _preferences.setInt(
        'hijri_adjustment',
        value.hijriAdjustment.clamp(-2, 2),
      ),
      if (value.preferredTranslationSourceId != null)
        _preferences.setInt(
          'reader_translation_source_id',
          value.preferredTranslationSourceId!,
        ),
      if (value.preferredTafsirSourceId != null)
        _preferences.setInt(
          'reader_tafsir_source_id',
          value.preferredTafsirSourceId!,
        ),
      if (includeLegacyRecitations && value.preferredRecitationId != null)
        _preferences.setString(
          'reader_recitation_id',
          value.preferredRecitationId!,
        ),
      if (includeLegacyRecitations && value.listeningRecitationId != null)
        _preferences.setString(
          'audio_listening_recitation_id',
          value.listeningRecitationId!,
        ),
      if (includeLegacyRecitations && value.mushafRecitationId != null)
        _preferences.setString(
          'mushaf_recitation_id',
          value.mushafRecitationId!,
        ),
      if (includeLegacyRecitations &&
          value.memorizationDefaultRecitationId != null)
        _preferences.setString(
          'memorization_recitation_id',
          value.memorizationDefaultRecitationId!,
        ),
      _preferences.setString('audio_quality', value.preferredAudioQuality),
      _preferences.setString('player_background_id', value.playerBackgroundId),
      _preferences.setString('reminder_adhan', value.reminderAdhan.name),
      _preferences.setBool(
        'reminder_sound_checked',
        value.reminderSoundChecked,
      ),
      _preferences.setBool('mushaf_night', value.mushafNight),
      _preferences.setInt('player_hint_count', value.playerHintsShown),
      _preferences.setInt(
        'reader_swipe_hint_count',
        value.readerSwipeHintsShown,
      ),
      if (value.playerHintShownAt case final shownAt?)
        _preferences.setString(
          'player_hint_at',
          shownAt.toUtc().toIso8601String(),
        ),
    ]);
  }

  String? _accountRecitation(String? ownerId, RecitationPreferenceRole role) {
    if (ownerId == null) return null;
    return _preferences.getString(_accountRecitationKey(ownerId, role));
  }

  // The v1 Mushaf key was written on every playback with whatever played, as
  // if chosen; v2 holds only the user's own choice, so the catalog's teaching
  // reciter plays for everyone else.
  static String _accountRecitationKey(
    String ownerId,
    RecitationPreferenceRole role,
  ) {
    final version = role == RecitationPreferenceRole.mushaf ? 'v2' : 'v1';
    return 'account:${Uri.encodeComponent(ownerId)}:'
        'recitation_${role.name}_$version';
  }

  Future<void> writeAccountRecitation(
    String ownerId,
    RecitationPreferenceRole role,
    String recitationId,
  ) async {
    await _preferences.setString(
      _accountRecitationKey(ownerId, role),
      recitationId,
    );
  }

  Future<void> writeLegacyRecitation(
    RecitationPreferenceRole role,
    String recitationId,
  ) async {
    final key = switch (role) {
      RecitationPreferenceRole.listening => 'audio_listening_recitation_id',
      RecitationPreferenceRole.mushaf => 'mushaf_recitation_id',
      RecitationPreferenceRole.memorization => 'memorization_recitation_id',
    };
    await _preferences.setString(key, recitationId);
    if (role == RecitationPreferenceRole.listening) {
      await _preferences.setString('reader_recitation_id', recitationId);
    }
  }

  /// The old device-wide choice can be assigned only to the account that was
  /// already cached during upgrade. Later accounts start with their own choice.
  Future<void> migrateLegacyRecitationsForUser(String? ownerId) async {
    if (ownerId == null || ownerId.trim().isEmpty) return;
    const marker = 'account_recitation_legacy_owner_v1';
    if (_preferences.getString(marker) != null) return;
    final legacy = read();
    final choices = <RecitationPreferenceRole, String?>{
      RecitationPreferenceRole.listening: legacy.listeningRecitationId,
      RecitationPreferenceRole.mushaf: legacy.mushafRecitationId,
      RecitationPreferenceRole.memorization:
          legacy.memorizationDefaultRecitationId,
    };
    for (final entry in choices.entries) {
      final id = entry.value;
      if (id != null &&
          id.isNotEmpty &&
          _accountRecitation(ownerId, entry.key) == null) {
        await writeAccountRecitation(ownerId, entry.key, id);
      }
    }
    await _preferences.setString(marker, ownerId);
  }

  /// Guest choices follow an explicitly confirmed account merge. Existing
  /// choices on the destination account take precedence.
  Future<void> transferAccountRecitations(
    String sourceOwnerId,
    String targetOwnerId,
  ) async {
    if (sourceOwnerId == targetOwnerId) return;
    for (final role in RecitationPreferenceRole.values) {
      final source = _accountRecitation(sourceOwnerId, role);
      if (source != null && _accountRecitation(targetOwnerId, role) == null) {
        await writeAccountRecitation(targetOwnerId, role, source);
      }
    }
  }

  static ThemeMode _themeFromName(String value) {
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }

  static DailyUnit _unitFromName(String value) {
    return DailyUnit.values.firstWhere(
      (unit) => unit.name == value,
      orElse: () => DailyUnit.pages,
    );
  }

  double _boundedDouble(
    String key,
    double fallback,
    double minimum,
    double maximum,
  ) {
    final raw = _preferences.get(key);
    if (raw is! num || !raw.toDouble().isFinite) return fallback;
    return raw.toDouble().clamp(minimum, maximum).toDouble();
  }

  static String _mushafVariant(String? value) {
    return supportedMushafVariants.contains(value) ||
            (value != null &&
                value.length <= 71 &&
                RegExp(r'^native:[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(value))
        ? value!
        : defaultMushafVariant;
  }

  static String _playerBackground(String? value) {
    return value != null &&
            value.length <= 80 &&
            RegExp(r'^(bundled|remote):[A-Za-z0-9-]+$').hasMatch(value)
        ? value
        : defaultPlayerBackgroundId;
  }

  static String _audioQuality(String? value) {
    return supportedAudioQualityPreferences.contains(value)
        ? value!
        : defaultPreferredAudioQuality;
  }
}

const defaultMushafVariant = 'auto';
