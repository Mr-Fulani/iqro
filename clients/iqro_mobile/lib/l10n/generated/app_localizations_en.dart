// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String homePrayerIn(String time) {
    return 'In $time';
  }

  @override
  String get homeSavedHint => 'Saved ayahs and duas';

  @override
  String get homeDownloads => 'Downloads';

  @override
  String get homeSections => 'Sections';

  @override
  String get homeAllSections => 'All sections';

  @override
  String get homeReadingPractice => 'Reading practice';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get emptyBookmarks =>
      'No bookmarks yet. Save an ayah using the bookmark icon in the reader.';

  @override
  String get bookmarksLoadError => 'Could not load bookmarks';

  @override
  String get notes => 'Notes';

  @override
  String get emptyNotes => 'No notes yet. Add a note to an ayah in the Mushaf.';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get noteHint => 'Write a note about this ayah';

  @override
  String get noteLabel => 'YOUR NOTE';

  @override
  String noteWordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '$count word',
    );
    return '$_temp0';
  }

  @override
  String get removeNote => 'Remove note';

  @override
  String get noteSaved => 'Note saved';

  @override
  String get noteRemoved => 'Note removed';

  @override
  String get highlightAyah => 'Highlight';

  @override
  String get chooseHighlightColor => 'Choose highlight color';

  @override
  String get highlightColorEmerald => 'Emerald';

  @override
  String get highlightColorYellow => 'Yellow';

  @override
  String get highlightColorPink => 'Pink';

  @override
  String get highlightColorLime => 'Lime';

  @override
  String get highlightColorBlue => 'Blue';

  @override
  String get highlightColorLavender => 'Lavender';

  @override
  String get removeHighlight => 'Remove highlight';

  @override
  String get removeHighlightWithNote =>
      'This ayah\'s note will be removed too.';

  @override
  String get highlightRemoved => 'Highlight removed';

  @override
  String get repeatSelectedAyah => 'Repeat selected ayah';

  @override
  String get copyAyah => 'Copy ayah';

  @override
  String get shareAyah => 'Share ayah';

  @override
  String get copied => 'Ayah copied';

  @override
  String get copyAyahFailed => 'Couldn\'t copy ayah';

  @override
  String get mushafFitWidth => 'Fit width';

  @override
  String get mushafFitPage => 'Whole page';

  @override
  String get checkMushafUpdates => 'Check for updates';

  @override
  String get mushafUpToDate => 'Your downloaded Mushaf is up to date';

  @override
  String get updateMushaf => 'Update Mushaf';

  @override
  String updateMushafConfirmation(String size) {
    return 'Download the updated pages ($size). Your current Mushaf stays available until the new package has been downloaded and verified.';
  }

  @override
  String get hijriCalendar => 'Hijri calendar';

  @override
  String get hijriMethod => 'Umm al-Qura · offline';

  @override
  String get hijriDisclaimer =>
      'Calculated dates may differ from local moon sighting. Confirm Ramadan and Eid with your local community. The Islamic day begins at sunset on the preceding civil day.';

  @override
  String get hijriAdjustment => 'Date adjustment';

  @override
  String get hijriAdjustmentHint =>
      'Match your local community\'s calendar. The adjustment applies throughout the calendar.';

  @override
  String get hijriSources => 'References and sources';

  @override
  String get hijriNoEvents => 'No special markers for this day.';

  @override
  String get hijriUnavailable =>
      'Date outside the supported calendar (1937–2077).';

  @override
  String get hijriToday => 'Today in Hijri';

  @override
  String get hijriCivilDate => 'Civil date';

  @override
  String get hijriSunsetDate => 'Date adjusted for local Maghrib';

  @override
  String get hijriCivilHint =>
      'Without today\'s Maghrib time, the civil day\'s date is shown.';

  @override
  String get hijriYearSuffix => 'AH';

  @override
  String get hijriEventHint =>
      'These are reference markers, not a personal religious ruling. Eid is not marked as a voluntary fasting day; pilgrims have separate guidance for Arafah.';

  @override
  String get appLicenses => 'Component licenses';

  @override
  String hijriMonthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muharram',
      'm2': 'Safar',
      'm3': 'Rabi al-Awwal',
      'm4': 'Rabi al-Thani',
      'm5': 'Jumada al-Ula',
      'm6': 'Jumada al-Thani',
      'm7': 'Rajab',
      'm8': 'Shaban',
      'm9': 'Ramadan',
      'm10': 'Shawwal',
      'm11': 'Dhul-Qadah',
      'm12': 'Dhul-Hijjah',
      'other': 'Hijri',
    });
    return '$_temp0';
  }

  @override
  String hijriEventName(String event) {
    String _temp0 = intl.Intl.selectLogic(event, {
      'ramadan': 'Ramadan',
      'eidFitr': 'Eid al-Fitr',
      'arafah': 'Day of Arafah',
      'eidAdha': 'Eid al-Adha',
      'tashriq': 'Days of Tashriq',
      'ashura': 'Ashura',
      'whiteDays': 'White days · 13–15',
      'lastTenNights': 'Last ten nights of Ramadan',
      'other': 'Notable date',
    });
    return '$_temp0';
  }

  @override
  String get appName => 'IQRO';

  @override
  String get navHome => 'Home';

  @override
  String get navQuran => 'Quran';

  @override
  String get navPlan => 'Plan';

  @override
  String get navAudio => 'Audio';

  @override
  String get navMore => 'More';

  @override
  String get back => 'Back';

  @override
  String get open => 'Open';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Try again';

  @override
  String get newsTitle => 'What\'s new';

  @override
  String get newsDescription =>
      'New reciters, features and content on the site and in the app.';

  @override
  String get newsEmpty => 'No news yet.';

  @override
  String get newsLoadMore => 'Show more';

  @override
  String get newsLoadError => 'Could not load the news. Try again later.';

  @override
  String get newsAll => 'All';

  @override
  String get newsFilterLabel => 'News type';

  @override
  String get newsFilterReciter => 'Reciters';

  @override
  String get newsFilterFeature => 'Features';

  @override
  String get newsFilterContent => 'Content';

  @override
  String get newsFilterAppRelease => 'App';

  @override
  String get newsFilterGeneral => 'General';

  @override
  String get newsKindReciter => 'New reciter';

  @override
  String get newsKindFeature => 'What\'s new';

  @override
  String get newsKindAppRelease => 'New version';

  @override
  String get newsKindContent => 'New content';

  @override
  String get newsKindGeneral => 'Announcement';

  @override
  String get newsUnread => 'Unread';

  @override
  String get newsHowTo => 'How to use it';

  @override
  String get newsMore => 'Details';

  @override
  String get newsPrevious => 'Previous';

  @override
  String get newsNext => 'Next';

  @override
  String newsCounter(int current, int total) {
    return '$current of $total';
  }

  @override
  String newsBubble(int count) {
    return 'New: $count. Open';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String get done => 'Done';

  @override
  String get namesOfAllah => 'Names of Allah';

  @override
  String get namesSoonTitle => 'This section is being prepared';

  @override
  String get namesSoonText =>
      'The list of names is being checked against the books. It will appear here soon.';

  @override
  String get namesSound => 'Sound';

  @override
  String get namesLabelsGroup => 'Labels and voice';

  @override
  String get namesLabelsLocale => 'Eng';

  @override
  String get namesSeen => 'Seen';

  @override
  String namesSeenCount(int seen, int total) {
    return '$seen of $total';
  }

  @override
  String get namesWheelLabel => 'Wheel of names: left and right arrows';

  @override
  String get namesNext => 'Next name';

  @override
  String get namesOpenCard => 'Open the card';

  @override
  String get namesHint =>
      'Turn the wheel with a finger. A tap on the centre moves to the next name. Tap the name under the wheel to open its card.';

  @override
  String namesCardNumber(int number, int total) {
    return 'Name $number of $total';
  }

  @override
  String get namesListen => 'Listen';

  @override
  String get namesStop => 'Stop';

  @override
  String get namesLearned => 'Learned';

  @override
  String get namesMarkLearned => 'Mark as learned';

  @override
  String get namesNoRecording =>
      'The recording is not available now. Check your connection and try again.';

  @override
  String get namesTafsir => 'Explanation';

  @override
  String namesSource(String source) {
    return 'Source: $source';
  }

  @override
  String get namesInQuran => 'In the Quran';

  @override
  String namesListSource(String source) {
    return 'List of names: $source';
  }

  @override
  String get namesPrevious => 'Previous';

  @override
  String get namesFollowing => 'Next';

  @override
  String get soon => 'Soon';

  @override
  String get search => 'Search';

  @override
  String get settings => 'Settings';

  @override
  String get welcomeTitle => 'A calmer daily practice';

  @override
  String get welcomeBody =>
      'Read, listen and keep your rhythm in one private, focused app.';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get chooseGoal => 'What would you like to focus on?';

  @override
  String get goalReading => 'Daily reading';

  @override
  String get goalMemorization => 'Memorization';

  @override
  String get goalPrayer => 'Prayer support';

  @override
  String get goalDua => 'Dua';

  @override
  String get dailyNorm => 'Choose a comfortable daily norm';

  @override
  String get minutes => 'minutes';

  @override
  String get pages => 'pages';

  @override
  String get ayahs => 'ayahs';

  @override
  String get startAsGuest => 'Start privately';

  @override
  String get guestNote =>
      'Your progress starts on this device. You can connect an account later.';

  @override
  String get greeting => 'Assalamu alaikum';

  @override
  String get continueReading => 'Continue reading';

  @override
  String get read => 'Read';

  @override
  String get nextPrayer => 'Next prayer';

  @override
  String get yourRhythm => 'Your rhythm';

  @override
  String get today => 'Today';

  @override
  String get openPlan => 'Open plan';

  @override
  String get calmPace => 'A calm pace';

  @override
  String get afterPrayer => 'After prayer';

  @override
  String get memorization => 'Memorization';

  @override
  String get recentReciter => 'Recent reciter';

  @override
  String get duaOfDay => 'Dua of the day';

  @override
  String get readingAsGuest => 'Reading as guest';

  @override
  String get guestSyncHint => 'Sign in to continue on another device';

  @override
  String get quranSubtitle => 'Madani Mushaf · Hafs';

  @override
  String get alFatiha => 'Al-Fatiha';

  @override
  String get textMode => 'Tafsir';

  @override
  String get mushafMode => 'Mushaf';

  @override
  String get mushafNightOn => 'Night mode';

  @override
  String get mushafNightOff => 'Light page';

  @override
  String get readerPlainText => 'Arabic text';

  @override
  String get readerSwipeHint =>
      'Swipe right for the Arabic text, left for the Mushaf';

  @override
  String readerPlainTextPlace(String ayah, String page) {
    return 'Ayah $ayah · p. $page';
  }

  @override
  String get selectedMushaf => 'Selected Mushaf';

  @override
  String get chooseMushaf => 'Choose Mushaf';

  @override
  String get mushafCatalogEmpty => 'Mushafs have not been loaded yet';

  @override
  String get mushafPreviewDescription => 'Hafs · IQRO layout · preview';

  @override
  String get mushafPublishedDescription => 'Hafs · online and offline reading';

  @override
  String get mushafPickerHint => 'Tap a page to see it up close';

  @override
  String get mushafMakePrimary => 'Make primary';

  @override
  String get mushafIsPrimary => 'Primary Mushaf';

  @override
  String get mushafTextDescription => 'Crisp text adapted to your screen';

  @override
  String get mushafWebOnly =>
      'This font is currently available in the web version only';

  @override
  String get mushafUnavailable => 'Temporarily unavailable from the source';

  @override
  String get mushafCachedDescription =>
      'Downloaded on first open · then available offline';

  @override
  String get mushafLoading => 'Loading the page and official font…';

  @override
  String get mushafFontError =>
      'The official font could not be opened. Try again while online.';

  @override
  String get mushafOfflineMissing =>
      'This page has not been saved on this device yet. Connect to the internet and try again.';

  @override
  String get continueSaved => 'Continue from saved position';

  @override
  String get surahs => 'Surahs';

  @override
  String get juz => 'Juz';

  @override
  String get hizb => 'Hizb';

  @override
  String get rubElHizb => 'Rub al-hizb';

  @override
  String rubMarkJuz(String number) {
    return 'Juz $number';
  }

  @override
  String rubMarkHizb(String number) {
    return 'Hizb $number';
  }

  @override
  String rubMarkQuarter(String number) {
    return '¼ Hizb $number';
  }

  @override
  String rubMarkHalf(String number) {
    return '½ Hizb $number';
  }

  @override
  String rubMarkThreeQuarters(String number) {
    return '¾ Hizb $number';
  }

  @override
  String get page => 'Page';

  @override
  String get surah => 'Surah';

  @override
  String get ayah => 'Ayah';

  @override
  String get quickJump => 'Quick jump';

  @override
  String get navigation => 'Navigation';

  @override
  String get meccan => 'Meccan';

  @override
  String get medinan => 'Medinan';

  @override
  String get noQuranData => 'Quran catalog is unavailable';

  @override
  String get quranTextNotDownloaded => 'The Quran text is not downloaded yet';

  @override
  String get quranTextDownloadsItself =>
      'Connect to the internet: the text downloads by itself, and every surah then opens offline.';

  @override
  String get offlineUsingCache => 'Offline — showing saved content';

  @override
  String get readerSettings => 'Reading settings';

  @override
  String get textAppearance => 'Text appearance';

  @override
  String get arabicTextSize => 'Arabic text size';

  @override
  String get lineSpacing => 'Line spacing';

  @override
  String get ayahSpacing => 'Spacing between ayahs';

  @override
  String get focusMode => 'Focus mode';

  @override
  String get focusModeDescription => 'Hide the top bar and secondary hints';

  @override
  String get exitFocusMode => 'Exit focus mode';

  @override
  String get translation => 'Translation';

  @override
  String get tafsir => 'Tafsir';

  @override
  String get loadOnDemand => 'Load on demand';

  @override
  String get translationUnavailable =>
      'No approved translation is connected for this locale yet.';

  @override
  String get tafsirUnavailable =>
      'Tafsir is available only after an approved edition is selected.';

  @override
  String get tafsirShowAll => 'Read in full';

  @override
  String get tafsirCollapse => 'Collapse';

  @override
  String tafsirRangeTitle(int from, int to) {
    return 'Tafsir of ayahs $from–$to';
  }

  @override
  String tafsirSharedNote(int from, int to, int ayah) {
    return 'Tafsir of ayahs $from–$to — see ayah $ayah';
  }

  @override
  String get bookmarkAdded => 'Added to favorites';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get listen => 'Listen';

  @override
  String get tapForControls => 'Tap for player and controls';

  @override
  String get zoom => 'Zoom';

  @override
  String get listenPage => 'Listen to this page';

  @override
  String get audioTitle => 'Listen to the Quran';

  @override
  String get chooseReciter => 'Choose reciter';

  @override
  String get allReciters => 'All reciters';

  @override
  String get recitationStyle => 'Recitation style';

  @override
  String get chooseRecitationStyle => 'Choose recitation style';

  @override
  String get styleMurattal => 'Murattal';

  @override
  String get styleMujawwad => 'Mujawwad';

  @override
  String get styleMuallim => 'Muallim';

  @override
  String get styleKidsRepeat => 'Children\'s repeat';

  @override
  String get refreshReciters => 'Refresh reciter catalog';

  @override
  String get recitersUpdated => 'Reciter catalog updated';

  @override
  String get recitersRefreshFailed =>
      'Could not refresh the catalog. Saved data is shown.';

  @override
  String get noAudio => 'No playable audio is available';

  @override
  String get searchReciters => 'Find a reciter';

  @override
  String get reciterNotFound => 'No reciter found';

  @override
  String get fullReciterHint => 'Also in the Mushaf and Memorize';

  @override
  String showAllReciters(int count) {
    return 'Show all: $count';
  }

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get mushafReciter => 'Mushaf reciter';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get previousSurah => 'Previous surah';

  @override
  String get nextSurah => 'Next surah';

  @override
  String get previousAyah => 'Previous ayah';

  @override
  String get nextAyah => 'Next ayah';

  @override
  String get nextSurahHint => 'Pull up or tap';

  @override
  String nextSurahRelease(String number) {
    return 'Let go to open surah $number';
  }

  @override
  String get quranEnd => 'End of the Quran';

  @override
  String quranEndNote(String surah) {
    return 'This is the last surah — $surah. There is none after it.';
  }

  @override
  String get toSurahList => 'To the list of surahs';

  @override
  String get mediaBack10 => 'Back 10 seconds';

  @override
  String get mediaForward10 => 'Forward 10 seconds';

  @override
  String mediaSpeed(String speed) {
    return 'Speed $speed×';
  }

  @override
  String get speed => 'Speed';

  @override
  String get audioQuality => 'Audio quality';

  @override
  String get playerBackground => 'Player background';

  @override
  String get qualityAutomatic => 'Automatic';

  @override
  String get qualityEconomy => 'Data saver';

  @override
  String get qualityStandard => 'Standard';

  @override
  String get qualityHigh => 'High';

  @override
  String audioBitrate(int bitrate) {
    return '$bitrate kbps';
  }

  @override
  String get range => 'Range';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatOff => 'Repeat off';

  @override
  String get repeatOn => 'Repeat on';

  @override
  String get off => 'Off';

  @override
  String get backgroundPlayback => 'Background and lock-screen controls';

  @override
  String get dailyPlan => 'Daily plan';

  @override
  String get dailyGoal => 'Daily goal';

  @override
  String get completed => 'Completed';

  @override
  String get remaining => 'Remaining';

  @override
  String get history => 'History';

  @override
  String get manualEntry => 'Add reading';

  @override
  String get addPages => 'Add pages';

  @override
  String get afterPrayerPlan => 'After-prayer plan';

  @override
  String get prayer => 'Prayer times';

  @override
  String get calculationMethod => 'Calculation method';

  @override
  String prayerMethodSuggestion(String recommended, String current) {
    return 'Usual method for this place: “$recommended”. Yours is “$current”.';
  }

  @override
  String get prayerMethodSuggestionAccept => 'Switch';

  @override
  String get prayerMethodSuggestionKeep => 'Keep mine';

  @override
  String get prayerMethodAuto =>
      'The usual method for the country of your place. You can pick another — it will be kept.';

  @override
  String prayerMethodRecommended(String name) {
    return '$name · recommended here';
  }

  @override
  String get prayerCalculationSettings => 'Prayer calculation settings';

  @override
  String get prayerSettingsDefault => 'Standard Asr · no manual adjustments';

  @override
  String get prayerAdjustedTimes => 'times adjusted';

  @override
  String get savedOnDevice => 'Saved on this device';

  @override
  String get prayerSettingsSyncPending =>
      'The settings work offline and will sync with your account when the network returns.';

  @override
  String get asrCalculation => 'Asr calculation';

  @override
  String get asrStandard => 'Standard';

  @override
  String get asrHanafi => 'Hanafi';

  @override
  String get asrStandardHint =>
      'Shadow factor 1, used by the Shafi\'i, Maliki and Hanbali schools.';

  @override
  String get asrHanafiHint => 'Shadow factor 2, used by the Hanafi school.';

  @override
  String get manualPrayerAdjustments => 'Manual time adjustments';

  @override
  String get manualPrayerAdjustmentsHint =>
      'Add or subtract minutes only when your trusted local timetable requires it.';

  @override
  String get advancedCalculationRules => 'Advanced rules';

  @override
  String get highLatitudeRule => 'High-latitude rule';

  @override
  String get polarResolution => 'Polar-circle handling';

  @override
  String get middleOfNight => 'Middle of the night';

  @override
  String get seventhOfNight => 'Seventh of the night';

  @override
  String get twilightAngle => 'Twilight angle';

  @override
  String get noPolarSubstitution => 'No substitution';

  @override
  String get nearestLatitude => 'Nearest latitude';

  @override
  String get nearestDay => 'Nearest day';

  @override
  String get sunrise => 'Sunrise';

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String get currentLocation => 'Current location';

  @override
  String get locationNotSelected => 'Location not selected';

  @override
  String get cityFallbackHint => 'Use device location or choose a city';

  @override
  String get chooseCity => 'Choose city';

  @override
  String get chooseCityInstead => 'Choose a city instead';

  @override
  String get cityFallbackDescription =>
      'A city is a private on-device fallback when precise location is unavailable.';

  @override
  String get searchCity => 'Search city';

  @override
  String get cityNotFound => 'No matching city';

  @override
  String get qibla => 'Qibla';

  @override
  String get qiblaDirection => 'Qibla direction';

  @override
  String get fromGeographicNorth => 'from geographic north';

  @override
  String get qiblaNorthHint =>
      'This is a geographic bearing, not a live compass. Align the top of the phone with north before following the arrow.';

  @override
  String get qiblaNorth => 'N';

  @override
  String get qiblaLiveHint =>
      'Device compass is on: hold the phone flat — the arrow shows the Qibla relative to its top.';

  @override
  String get qiblaFacing => 'You are facing the Qibla';

  @override
  String get qiblaCalibrationNeeded => 'The compass needs calibration';

  @override
  String get qiblaCalibrationHint =>
      'Move the phone through the air in a figure eight a few times, away from metal and magnets, including magnetic cases.';

  @override
  String get qiblaCompassUnavailable =>
      'The compass is not available on this device.';

  @override
  String get prayerCalendar => 'Monthly prayer calendar';

  @override
  String get prayerCalendarHint =>
      'All daily times for the selected month, available offline';

  @override
  String get prayerCalendarUnavailable => 'Could not calculate this month';

  @override
  String get prayerCalendarNeedsLocation =>
      'Choose a location on the prayer screen first';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get prayerWidget => 'Prayer times widget';

  @override
  String get prayerWidgetHint =>
      'The current prayer, the time left until the next one and the day\'s times on your home screen, even offline';

  @override
  String get homeWidgets => 'Home screen widgets';

  @override
  String get planWidget => 'Reading plan widget';

  @override
  String get planWidgetHint => 'Daily goal, the palm and reading after prayers';

  @override
  String get planWidgetEmpty =>
      'Open your plan in IQRO to see today’s goal here';

  @override
  String get addPrayerWidget => 'Add widget';

  @override
  String get homeWidgetAlreadyAdded =>
      'Widget already added. Its data has been updated.';

  @override
  String get prayerWidgetPinRequested =>
      'Choose where to place the IQRO widget on your home screen';

  @override
  String get prayerWidgetManualAndroid =>
      'Touch and hold an empty area of the home screen, open Widgets, and choose IQRO.';

  @override
  String get prayerWidgetManualIos =>
      'Touch and hold an empty area of the Home Screen, then tap Edit → Add Widget (on iOS 17 and earlier, tap +). Find IQRO and add the widget.';

  @override
  String get prayerWidgetNeedsLocation =>
      'Choose a location and calculate prayer times first';

  @override
  String get prayerLocationPrivacy =>
      'Coordinates are sent to the IQRO server only to calculate prayer times: the server does not store them, and they never go into usage statistics.';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get locationDenied =>
      'Location access is off. You can enable it in the device settings.';

  @override
  String get locationServicesDisabled => 'Location is turned off';

  @override
  String get locationServicesDisabledBody =>
      'Turn on location services, then return to IQRO to calculate prayer times automatically.';

  @override
  String get locationPermissionRequired => 'Location access is required';

  @override
  String get locationPermissionRequiredBody =>
      'Allow access once to calculate prayer times. The IQRO server does not store your coordinates.';

  @override
  String get locationUnavailable => 'Location could not be determined';

  @override
  String get prayerCalculationFailed =>
      'Prayer times could not be calculated. Check the calculation method and try again.';

  @override
  String get prayerUnavailable => 'Prayer times are not calculated yet';

  @override
  String get fajr => 'Fajr';

  @override
  String get dhuhr => 'Dhuhr';

  @override
  String get asr => 'Asr';

  @override
  String get maghrib => 'Maghrib';

  @override
  String get isha => 'Isha';

  @override
  String get memorizationTitle => 'Memorization practice';

  @override
  String get memorizationCreatePlan => 'Create a memorization plan';

  @override
  String get memorizationEditPlan => 'Edit plan';

  @override
  String get memorizationPlanDescription =>
      'Choose a surah, ayah range, daily target, pause, and recitation. The plan syncs with your account.';

  @override
  String get memorizationDailyRepetitions => 'Repetitions per day';

  @override
  String get memorizationPauseSeconds => 'Pause between repetitions, sec.';

  @override
  String get memorizationReciter => 'Reciter for practice';

  @override
  String get memorizationWithoutAudio => 'Without audio';

  @override
  String get memorizationSavePlan => 'Save plan';

  @override
  String get memorizationPlanSaved => 'Memorization plan saved';

  @override
  String get memorizationRangeInvalid =>
      'Check the start and end of the ayah range';

  @override
  String get memorizationTodayCompleted => 'Today\'s target is complete';

  @override
  String get memorizationRemaining => 'Repetitions remaining';

  @override
  String get repetitionTarget => 'Repetitions';

  @override
  String get again => 'Again';

  @override
  String get hard => 'Hard';

  @override
  String get good => 'Good';

  @override
  String get resetToday => 'Reset today';

  @override
  String get resetConfirm => 'Clear only today\'s repetition result?';

  @override
  String get dua => 'Dua';

  @override
  String get duaSubtitle => 'Duas and adhkar from traceable sources';

  @override
  String get duaFavoritesSubtitle => 'Saved duas';

  @override
  String get duaDisplayOptions => 'What to show';

  @override
  String get duaShowTransliteration => 'Transliteration';

  @override
  String get duaShowTranslation => 'Translation';

  @override
  String duaReferenceHisn(int number) {
    return 'Hisn al-Muslim, No. $number';
  }

  @override
  String duaReferenceQuran(String reference) {
    return 'Quran $reference';
  }

  @override
  String duaReferenceEntry(String source, int number) {
    return '$source, No. $number';
  }

  @override
  String duaChapterNumber(int number) {
    return 'Chapter $number';
  }

  @override
  String duaCounterRemaining(int count) {
    return '$count left';
  }

  @override
  String get duaAudioFailed => 'The audio could not be played';

  @override
  String duaCount(int count) {
    return '$count duas';
  }

  @override
  String get noDuaCategories => 'No dua categories are available yet';

  @override
  String get noDuaFound => 'No matching dua found';

  @override
  String get duaSearchMinCharacters => 'Enter at least 2 characters to search';

  @override
  String get duaUnavailable => 'This dua is unavailable';

  @override
  String get cachedDuaWarning =>
      'A saved copy is shown. Audio becomes available after the current version is verified.';

  @override
  String get duaAudio => 'Dua audio';

  @override
  String get duaAudioStreaming =>
      'An internet connection is required to listen';

  @override
  String get duaPractice => 'Repetition practice';

  @override
  String get duaPracticeHint =>
      'Tap after each reading. This counter stays on this screen only.';

  @override
  String get reset => 'Reset';

  @override
  String get sourceAndVerification => 'Source and verification';

  @override
  String get sourceDeclared => 'Source provided';

  @override
  String get sourceUnavailable => 'Source details unavailable';

  @override
  String get editoriallyVerified => 'Editorially verified';

  @override
  String get copyText => 'Copy text';

  @override
  String get textCopied => 'Text copied';

  @override
  String get shareDua => 'Share dua';

  @override
  String get shareReadInIqro => 'Read in IQRO';

  @override
  String get duaReader => 'Reader';

  @override
  String get practiceStage => 'Stage';

  @override
  String get markRepetition => 'Count repetition';

  @override
  String get author => 'Author';

  @override
  String get translator => 'Translator';

  @override
  String get reviewer => 'Reviewer';

  @override
  String get sourceVersion => 'Source version';

  @override
  String get sourceReference => 'Reference';

  @override
  String get grade => 'Grade';

  @override
  String get rights => 'Usage terms';

  @override
  String get favorites => 'Favorites';

  @override
  String get all => 'All';

  @override
  String get emptyFavorites => 'Save an ayah or dua to find it here.';

  @override
  String get account => 'Account';

  @override
  String get personalProfile => 'Personal profile';

  @override
  String get signIn => 'Sign in';

  @override
  String get email => 'Email';

  @override
  String get invalidEmail => 'Check the email format.';

  @override
  String get verificationCode => 'Verification code';

  @override
  String get sendCode => 'Send code';

  @override
  String get googleContinue => 'Continue with Google';

  @override
  String get googleOrEmail => 'or with an email code';

  @override
  String googleSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get verify => 'Verify';

  @override
  String get signOut => 'Sign out';

  @override
  String get accountSwitch => 'Switch account';

  @override
  String get accountSwitchHint =>
      'Sign out and choose another Google account or email';

  @override
  String get accountSwitchHintEmail =>
      'Sign out and sign in with another email';

  @override
  String get devices => 'Devices';

  @override
  String get currentDevice => 'This device';

  @override
  String get noDevices => 'No devices found.';

  @override
  String get feedbackTitle => 'Feedback and religious audit';

  @override
  String get feedbackAccountHint =>
      'Report an issue with text, audio, prayer times or the app.';

  @override
  String get feedbackSignInRequired => 'Sign in to send a request';

  @override
  String get ayahTimingsMissing => 'no ayah timings';

  @override
  String get surahPlaysWhole =>
      'This reciter has no ayah timings in this surah, so the whole surah plays.';

  @override
  String get memorizationSurahUntimed =>
      'This reciter has no ayah timings in this surah. Choose another reciter to memorize it.';

  @override
  String get feedbackDescription =>
      'Report inaccuracies in text, timings, or prayer calculations to the religious editorial team.';

  @override
  String get feedbackCreate => 'Create request';

  @override
  String get feedbackCategory => 'Request category';

  @override
  String get feedbackSubject => 'Subject';

  @override
  String get feedbackSubjectPlaceholder => 'Brief description';

  @override
  String get feedbackMessage => 'Message';

  @override
  String get feedbackMessagePlaceholder =>
      'Detailed description of the question or issue…';

  @override
  String get feedbackSend => 'Send request';

  @override
  String get feedbackNone => 'No active requests.';

  @override
  String feedbackTicket(String id) {
    return 'Request $id';
  }

  @override
  String feedbackTeam(String team) {
    return 'Team: $team';
  }

  @override
  String get feedbackNoMessages => 'No messages yet.';

  @override
  String get feedbackAddMessage => 'Add a message';

  @override
  String get feedbackReplyPlaceholder => 'Your reply to editorial or support';

  @override
  String get feedbackSendMessage => 'Send message';

  @override
  String get feedbackReopen => 'Reopen';

  @override
  String get feedbackCloseTicket => 'Close request';

  @override
  String get feedbackCloseConfirmation =>
      'Close this request? You can reopen it later.';

  @override
  String get feedbackNoFurtherActions =>
      'No more messages can be sent for this request.';

  @override
  String get feedbackRequiredFields => 'Enter a subject and message.';

  @override
  String get feedbackRateLimited => 'Too many requests. Try again later.';

  @override
  String get feedbackActionError =>
      'Could not complete this request action. Try again later.';

  @override
  String get feedbackCategoryReligious => 'Religious content';

  @override
  String get feedbackCategoryLayout => 'Mushaf page or layout';

  @override
  String get feedbackCategoryAudio => 'Audio, timing or reciter';

  @override
  String get feedbackCategoryAdvertisement => 'Advertisement';

  @override
  String get feedbackCategoryTechnical => 'Technical problem';

  @override
  String get feedbackCategoryAccount => 'Account or synchronization';

  @override
  String get feedbackCategoryDonation => 'Donation or external link';

  @override
  String get feedbackCategoryAccessibility => 'Accessibility or localization';

  @override
  String get feedbackCategoryGeneral => 'General suggestion';

  @override
  String get feedbackCategoryOther => 'Other';

  @override
  String get feedbackStatusNew => 'New';

  @override
  String get feedbackStatusTriaged => 'Triaged';

  @override
  String get feedbackStatusProgress => 'In progress';

  @override
  String get feedbackStatusWaiting => 'Waiting for you';

  @override
  String get feedbackStatusResolved => 'Resolved';

  @override
  String get feedbackStatusRejected => 'Rejected';

  @override
  String get feedbackStatusDuplicate => 'Duplicate';

  @override
  String get feedbackStatusClosed => 'Closed';

  @override
  String get feedbackSupport => 'Support';

  @override
  String get feedbackYou => 'You';

  @override
  String get feedbackSystem => 'System';

  @override
  String get signOutConfirmation => 'Sign out of this device?';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncHint =>
      'Send local changes and receive updates from your other devices.';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get shareApp => 'Share IQRO';

  @override
  String get shareTitle => 'Invite someone to IQRO';

  @override
  String get shareBody =>
      'IQRO — a Quran reading trainer: read aloud and the app checks your reading. Plus audio, prayer times, duas and courses.';

  @override
  String get shareButton => 'Share app';

  @override
  String get copyLink => 'Copy link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get referralSummary => 'Your invitations';

  @override
  String get invited => 'Invited';

  @override
  String get qualified => 'Qualified';

  @override
  String get rewardBalance => 'Reward balance';

  @override
  String get referralRequiresAccount =>
      'Personal referral links become available after email verification.';

  @override
  String get remoteCopy => 'Campaign text is managed by IQRO';

  @override
  String get bundledCopy => 'Using the built-in sharing text';

  @override
  String get networkError => 'Could not reach IQRO';

  @override
  String get sessionExpired => 'Your session expired. Offline work is safe.';

  @override
  String get syncConflict => 'Your other device has newer progress.';

  @override
  String get loading => 'Loading…';

  @override
  String get offline => 'Offline';

  @override
  String get offlineMushaf => 'Offline Mushaf';

  @override
  String get offlineMushafDescription =>
      'Download every page and ayah map. Files are verified before activation.';

  @override
  String get downloadForOffline => 'Download';

  @override
  String get mushafDownloading => 'Downloading Mushaf';

  @override
  String get mushafAvailableOffline => 'Available offline';

  @override
  String get mushafDownloadFailed =>
      'The download stopped. You can resume from the saved point.';

  @override
  String get resumeDownload => 'Resume';

  @override
  String get offlineAudio => 'Offline audio';

  @override
  String get offlineAudioDescription =>
      'Download all 114 surahs for this recitation. Every file is verified before activation.';

  @override
  String get audioDownloading => 'Downloading audio';

  @override
  String get audioAvailableOffline => 'Audio available offline';

  @override
  String get audioDownloadFailed =>
      'The audio download stopped. You can resume from the saved point.';

  @override
  String get audioOfflineUnavailable =>
      'This recording is not licensed for offline download.';

  @override
  String get offlineStorage => 'Offline storage';

  @override
  String get offlineStorageSettingsSubtitle =>
      'Downloaded Mushaf pages, audio and prayer course pictures';

  @override
  String offlineStorageUsed(String size) {
    return 'Used offline: $size';
  }

  @override
  String get offlineStorageDescription =>
      'Only files downloaded by the app are shown here. Nothing is removed automatically.';

  @override
  String offlineStorageQuota(String size) {
    return 'App limit: $size';
  }

  @override
  String get offlineStorageQuotaExceeded =>
      'This package does not fit within the offline storage limit. Delete an unneeded package first.';

  @override
  String downloadOfflineConfirmation(String size) {
    return 'The complete package will use about $size. Start downloading?';
  }

  @override
  String get downloadedContent => 'Downloaded content';

  @override
  String get noOfflinePackages =>
      'No offline packages have been downloaded yet.';

  @override
  String get noOfflinePackagesHint =>
      'Download a reciter on the Audio tab or the Mushaf pages on the Quran tab to use them without internet. The prayer course pictures are downloaded inside the course. Everything you download appears here.';

  @override
  String get offlineStorageGetAudio => 'Download audio';

  @override
  String get offlineStorageGetMushaf => 'Download Mushaf';

  @override
  String get storageReadFailed => 'Could not read offline storage';

  @override
  String get tryAgain => 'Please try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get deleteOfflinePackage => 'Delete offline package';

  @override
  String deleteOfflinePackageConfirmation(String name, String size) {
    return 'Delete “$name” ($size) from this device? You will need to download it again for offline use.';
  }

  @override
  String deletePlayingAudioConfirmation(String name, String size) {
    return '“$name” is playing now. Stop the player and delete its offline package ($size) from this device?';
  }

  @override
  String get offlinePackageDeleted => 'Offline package deleted';

  @override
  String get offlinePackageDeleteFailed =>
      'Could not delete the offline package';

  @override
  String packageTotalSize(String size) {
    return 'full size $size';
  }

  @override
  String get completeMushafPages => 'Complete Mushaf pages';

  @override
  String get offlinePreviousVersion => 'Previous version';

  @override
  String get completeRecitation => 'Complete Quran recitation';

  @override
  String get downloadInProgress => 'Download in progress';

  @override
  String get downloadFailed => 'Download interrupted';

  @override
  String get notReady => 'Not ready';

  @override
  String get availableOffline => 'Available offline';

  @override
  String get moreTools => 'Practice and tools';

  @override
  String get books => 'Books';

  @override
  String get quizzes => 'Quizzes';

  @override
  String get support => 'Support';

  @override
  String get privacy => 'Privacy';

  @override
  String get analyticsTitle => 'Usage statistics';

  @override
  String get analyticsCardText =>
      'With your consent we count app usage with Google Analytics to learn which sections help. Without consent the app works the same.';

  @override
  String get analyticsPolicy => 'Privacy policy';

  @override
  String get analyticsAccept => 'Accept';

  @override
  String get analyticsDecline => 'Decline';

  @override
  String get analyticsStateGranted =>
      'You allowed statistics: Google Analytics is on for this device.';

  @override
  String get analyticsStateDenied =>
      'You declined statistics: Google Analytics is off on this device.';

  @override
  String get analyticsStateUnset =>
      'You have not chosen yet. Until you do, Google Analytics stays off.';

  @override
  String get analyticsReminderText =>
      'You have been using IQRO for a month. Allow usage statistics with Google Analytics — it helps us improve the app. Without it the app works the same.';

  @override
  String get analyticsReminderAccept => 'Allow';

  @override
  String get analyticsReminderDecline => 'No, thanks';

  @override
  String get reminders => 'Reminders';

  @override
  String get remindersSubtitle => 'Prayer and adhan';

  @override
  String get notificationAccess => 'Allow notifications';

  @override
  String get notificationAccessBody =>
      'IQRO will remind you at the selected time, even when the app is closed.';

  @override
  String get notificationsForReminders => 'Notifications for reminders';

  @override
  String get notificationsOff => 'Notifications are off';

  @override
  String get allowNotifications => 'Allow notifications';

  @override
  String get notificationDenied =>
      'Notifications are disabled in device settings.';

  @override
  String get approximateDelivery =>
      'The system may deliver reminders with a small delay to save battery.';

  @override
  String get prayerReminders => 'Prayer reminders';

  @override
  String get adhan => 'Adhan';

  @override
  String get adhanMakkah => 'Makkah';

  @override
  String get adhanMadinah => 'Madinah';

  @override
  String get adhanSystemSound => 'Standard';

  @override
  String get adhanHint =>
      'A short adhan at the prayer time. Your phone’s sound needs to be on.';

  @override
  String get prayerReminderSetup =>
      'First choose a calculation method and set your location in Prayer times.';

  @override
  String get quranReviewReminders => 'Quran review';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get noReminders => 'No review reminders yet.';

  @override
  String get reviewReminder => 'Verse review';

  @override
  String get reminderTime => 'Time';

  @override
  String get reminderDays => 'Days';

  @override
  String get everyDay => 'Every day';

  @override
  String get signal => 'Alert';

  @override
  String get sound => 'Sound';

  @override
  String get vibration => 'Vibration';

  @override
  String get silent => 'Silent';

  @override
  String get timezone => 'Time zone';

  @override
  String get deviceTimezone => 'Use device time zone';

  @override
  String get fixedTimezone => 'Fixed';

  @override
  String get timezoneName => 'IANA time zone';

  @override
  String get startAyah => 'First verse';

  @override
  String get endAyah => 'Last verse';

  @override
  String get delete => 'Delete';

  @override
  String get deleteReminderConfirm => 'Delete this reminder?';

  @override
  String get reminderSaved => 'Reminder saved';

  @override
  String get mondayShort => 'Mon';

  @override
  String get tuesdayShort => 'Tue';

  @override
  String get wednesdayShort => 'Wed';

  @override
  String get thursdayShort => 'Thu';

  @override
  String get fridayShort => 'Fri';

  @override
  String get saturdayShort => 'Sat';

  @override
  String get sundayShort => 'Sun';

  @override
  String get readerHaptics => 'Page-turn vibration';

  @override
  String get readerHapticsHint =>
      'A short pulse when the Mushaf page changes. Android touch feedback must also be enabled.';

  @override
  String get readerHapticsHintIos =>
      'A short pulse when the Mushaf page changes.';

  @override
  String get mushafPageCaching =>
      'Pages load as you read. Opened pages and their fonts are saved on this device and remain available offline.';

  @override
  String get planCreditedToday => 'Credited today';

  @override
  String get planGoalLabel => 'Daily target';

  @override
  String get planEditGoal => 'Change target';

  @override
  String get planGoalReached => 'Daily target reached';

  @override
  String planRemainingAmount(String amount) {
    return 'Left to reach your target: $amount';
  }

  @override
  String planGoalAmount(String amount) {
    return 'Target: $amount';
  }

  @override
  String planCreditedAmount(String amount) {
    return 'Credited: $amount';
  }

  @override
  String get planManualEntry => 'Add reading manually';

  @override
  String get planManualHelp =>
      'Add reading that has not already been counted. This increases today’s progress; it does not change your target.';

  @override
  String get planHowCounted => 'How progress is counted';

  @override
  String get planPagesHelp =>
      'Turning to the next page in the reader adds a page automatically. Manual entries also count. Turning pages does not confirm that you have read them.';

  @override
  String get planMinutesHelp =>
      'Active time in the reader is counted automatically. Minutes added manually also count.';

  @override
  String get planAyahsHelp =>
      'Sequential progress through ayahs in the reader is counted automatically. Ayahs added manually also count.';

  @override
  String get planDailyHelp =>
      'Progress is counted separately for each day. Changing your target does not reset it; previous days stay in your history.';

  @override
  String get planResetHelp =>
      'Use − to undo pages marked after prayer. This screen cannot reset all of today’s progress.';

  @override
  String get planPrayerTitle => 'After-prayer reading';

  @override
  String get planPrayerSummary =>
      'Your daily goal is split between the five prayers. It starts again by itself every new day — just mark what you read.';

  @override
  String get planEditPrayer => 'Edit today’s entries';

  @override
  String get planPrayerInstructions =>
      'Your daily goal is split between the five prayers and carries over to each new day by itself — nothing to enter again. When you have read, tap “Mark”. Adjust the exact amount with + and −. Reading continues from where you stopped.';

  @override
  String planPrayerPortion(String amount) {
    return 'Portion: $amount';
  }

  @override
  String get planPrayerMark => 'Mark';

  @override
  String planRemovePage(String prayer) {
    return 'Remove one page: $prayer';
  }

  @override
  String planAddPage(String prayer) {
    return 'Add one page: $prayer';
  }

  @override
  String get planUnavailable =>
      'The plan could not be updated. Saved progress is shown; changes will be available after a successful refresh.';

  @override
  String get planGoalHint =>
      'Choose your daily target in minutes, pages or ayahs. This sets a target; it does not record completed reading.';

  @override
  String planBestStreak(String streak) {
    return 'Best streak: $streak';
  }

  @override
  String planActiveTime(String amount) {
    return 'Active reading: $amount';
  }

  @override
  String planPages(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages',
      one: '$countString page',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString minutes',
      one: '$countString minute',
    );
    return '$_temp0';
  }

  @override
  String planAyahs(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ayahs',
      one: '$countString ayah',
    );
    return '$_temp0';
  }

  @override
  String planStreak(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days in a row',
      one: '$countString day in a row',
    );
    return '$_temp0';
  }

  @override
  String get palmTitle => 'Your date palm';

  @override
  String get palmStageSeed => 'Date seed';

  @override
  String get palmStageSprout => 'Sprout';

  @override
  String get palmStageSeedling => 'Seedling';

  @override
  String get palmStageYoungPalm => 'Young palm';

  @override
  String get palmStagePalm => 'Palm tree';

  @override
  String get palmStageFruitingPalm => 'Palm with dates';

  @override
  String get palmMoodPlanting => 'Plant the seed: read your first page';

  @override
  String get palmMoodFlourishing =>
      'Today\'s goal is done — the palm reaches for the sun';

  @override
  String get palmMoodGrowing =>
      'Today\'s reading is already nourishing your palm';

  @override
  String get palmMoodWaiting => 'Your palm is waiting for today\'s reading';

  @override
  String get palmMoodResting =>
      'Your palm is resting in the shade. Even one page will make it glad';

  @override
  String palmNextStage(String stage) {
    return 'Next: $stage';
  }

  @override
  String get palmFullyGrown => 'Fully grown — may it keep bearing fruit';

  @override
  String get palmHowItGrows =>
      'A day of reading is +1, a completed goal +2. Missed days never harm the palm — it simply rests.';

  @override
  String get planSummaryTitle => 'Progress summary';

  @override
  String planSummaryRange(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Last $_temp0';
  }

  @override
  String get planReadingDays => 'reading days';

  @override
  String get planCompletedDays => 'targets met';

  @override
  String get planPartialDays => 'partial days';

  @override
  String get planCalendarTitle => 'Progress calendar';

  @override
  String get planCalendarHint =>
      'Choose a day to see its target, reading and after-prayer marks.';

  @override
  String get planCalendarEmpty => 'There is no data for this period.';

  @override
  String get planSelectedDay => 'Selected day';

  @override
  String get planRelatedTools => 'Related sections';

  @override
  String get planHistoryEmpty => 'No reading records for this period.';

  @override
  String planPrayerCount(num count) {
    return 'After-prayer marks: $count';
  }

  @override
  String planAutomaticSessions(num count) {
    return 'Automatic sessions: $count';
  }

  @override
  String get planManualRecord => 'Added manually';

  @override
  String get planEditEntry => 'Edit entry';

  @override
  String get planDeleteEntry => 'Delete entry';

  @override
  String get planDeleteEntryTitle => 'Delete entry?';

  @override
  String get planDeleteEntryConfirm =>
      'This manual entry will be deleted and progress recalculated.';

  @override
  String get planReadingAmount => 'Amount';

  @override
  String get planReadingDate => 'Reading date';

  @override
  String get planStateNoGoal => 'No target';

  @override
  String get planStatePending => 'Today';

  @override
  String get planStateMissed => 'Missed';

  @override
  String get planStatePartial => 'Partial';

  @override
  String get planStateCompleted => 'Completed';

  @override
  String planDays(num count) {
    return '$count days';
  }

  @override
  String get salahTitle => 'Learn to pray';

  @override
  String get salahHint => 'Step by step: wudu and the five prayers';

  @override
  String salahLessonsProgress(int done, int total) {
    return '$done of $total lessons';
  }

  @override
  String get salahContinue => 'Continue';

  @override
  String get salahStart => 'Start';

  @override
  String salahStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String salahRakatOf(int current, int total) {
    return 'Rak‘ah $current of $total';
  }

  @override
  String get salahBack => 'Back';

  @override
  String get salahNext => 'Next';

  @override
  String get salahFinish => 'Finish';

  @override
  String get salahNextStep => 'Next step';

  @override
  String get salahPreviousStep => 'Previous step';

  @override
  String get salahModeLearn => 'Learn';

  @override
  String get salahModePractice => 'Practice';

  @override
  String get salahDisplayOptions => 'What to show';

  @override
  String get salahShowArabic => 'Arabic text';

  @override
  String get salahShowTransliteration => 'Transliteration';

  @override
  String get salahShowTranslation => 'Translation';

  @override
  String get salahStepAudio => 'Step voice-over';

  @override
  String get salahNotes => 'Notes on this step';

  @override
  String get salahNoteHelp => 'Help';

  @override
  String get salahNoteWarning => 'Important';

  @override
  String get salahNoteClose => 'Close the note';

  @override
  String salahMinutes(int count) {
    return '$count min';
  }

  @override
  String get salahLessonCompleted => 'Lesson complete';

  @override
  String get salahStatusCompleted => 'Completed';

  @override
  String get salahStatusInProgress => 'In progress';

  @override
  String get salahUnavailable => 'The course is not available yet';

  @override
  String get salahLessonNotFound => 'This lesson is not in the course';

  @override
  String get salahRulingShart => 'Condition (shart)';

  @override
  String get salahRulingRukn => 'Pillar (rukn)';

  @override
  String get salahRulingWajib => 'Obligatory (wajib)';

  @override
  String get salahRulingSunnah => 'Sunnah';

  @override
  String get salah3dSchematic => 'Schematic 3D illustration';

  @override
  String get salah3dPlay => 'Play the movement';

  @override
  String get salah3dPause => 'Pause the movement';

  @override
  String salah3dSpeed(String speed) {
    return 'Movement speed: $speed';
  }

  @override
  String get salah3dReplay => 'Replay';

  @override
  String get salah3dTurnLeft => 'Turn left';

  @override
  String get salah3dTurnRight => 'Turn right';

  @override
  String get salah3dResetView => 'Reset view';

  @override
  String get salahOfflineTitle => 'Pictures offline';

  @override
  String get salahOfflineImages => 'Course illustrations';

  @override
  String get salahOfflineSaved => 'Saved on this device';

  @override
  String get salahOfflineUpdateAvailable => 'A new version is available';

  @override
  String get salahOfflineUpdate => 'Update';

  @override
  String get accountSignOutEverywhere => 'Sign out on all devices';

  @override
  String get accountSignOutEverywhereTitle => 'End all sessions?';

  @override
  String get accountSignOutEverywhereDescription =>
      'The current session and sign-ins on other devices will be revoked. You will need a new email code to continue.';

  @override
  String get accountSignOutEverywhereConfirm => 'Confirm sign-out everywhere';

  @override
  String get accountSignOutEverywhereError =>
      'Could not end all sessions. Try again.';

  @override
  String get accountDangerZone => 'Danger zone';

  @override
  String get accountDeletionTitle => 'Account deletion';

  @override
  String get accountDeletionDescription =>
      'After email re-verification, a 7-day cancellation period begins. Irreversible deletion does not occur before it ends.';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeletionRequestTitle => 'Schedule account deletion?';

  @override
  String get accountDeletionRequestDescription =>
      'Normal access is blocked immediately. After 7 days, synchronized data is deleted and the account is anonymized.';

  @override
  String get accountDeletionCancelTitle => 'Cancel deletion?';

  @override
  String get accountDeletionCancelDescription =>
      'To restore the account, verify email ownership with a new one-time code.';

  @override
  String accountSendCodeTo(String email) {
    return 'Send code to $email';
  }

  @override
  String get accountConfirmDeletion => 'Confirm deletion';

  @override
  String get accountRestore => 'Restore account';

  @override
  String get accountNewCode => 'Request a new code';

  @override
  String get accountPendingDeletionTitle => 'Account deletion scheduled';

  @override
  String accountPendingDeletionDescription(String date) {
    return 'The account and synchronized data will be deleted after $date. Until then, deletion can be cancelled after email verification.';
  }

  @override
  String get accountCancelDeletion => 'Cancel deletion';

  @override
  String get accountDeletionScheduledNotice =>
      'Account deletion is scheduled. You can cancel it before the stated date.';

  @override
  String get accountDeletionCancelledNotice =>
      'Account deletion was cancelled.';

  @override
  String get accountCodeSendError => 'Could not send the code. Try again.';

  @override
  String get accountCodeVerifyError => 'Could not verify the code.';

  @override
  String get accountCodeExpired =>
      'The confirmation has expired. Request a new code.';

  @override
  String get accountActionError => 'Could not complete the account action.';

  @override
  String downloadOfflineSurahsConfirmation(int count, String size) {
    return 'Surahs: $count, about $size. Start downloading?';
  }

  @override
  String audioOfflineSurahs(int count) {
    return 'Surahs on this device: $count';
  }

  @override
  String audioOfflineNewSurahs(int count) {
    return 'New surahs: $count';
  }

  @override
  String get apiErrorEmailInvalid =>
      'The code is invalid or the session changed. Request a new code.';

  @override
  String get apiErrorEmailExpired => 'The code expired. Request a new code.';

  @override
  String get apiErrorEmailDelivery =>
      'Could not send the code. Try again later.';

  @override
  String get apiErrorGoogleFailed =>
      'Could not sign in with Google. Try again or use an email code.';

  @override
  String get apiErrorGoogleEmailUnverified =>
      'This Google account\'s email is not verified. Sign in with an email code.';

  @override
  String get apiErrorGoogleUnavailable =>
      'Google sign-in is unavailable right now. Sign in with an email code.';

  @override
  String get apiErrorRateLimited => 'Too many attempts. Try again later.';

  @override
  String get apiErrorInstallationMissing =>
      'The device session was lost. Request a new code.';

  @override
  String get apiErrorLinkUnavailable =>
      'This sign-in cannot be completed in the current session.';

  @override
  String get apiErrorIdentityLinked =>
      'This email is already linked to another account.';

  @override
  String get apiErrorReauthRequired =>
      'A new email code is required for this action.';

  @override
  String get apiErrorLifecycleUnavailable =>
      'This account action is currently unavailable.';

  @override
  String get apiErrorCurrentDevice =>
      'Use regular sign-out for the current device.';

  @override
  String get apiErrorDeviceNotFound =>
      'The device is already disconnected or unavailable.';

  @override
  String get apiErrorCursorExpired =>
      'Sync history expired. A full reconciliation is running.';

  @override
  String get apiErrorUnknown => 'Try again later.';

  @override
  String get tajweedLegendAyah => 'Tajweed rules in this ayah';

  @override
  String get tajweedWordTitle => 'Tajweed in this word';

  @override
  String get tajweedRuleTitle => 'Tajweed rule';

  @override
  String get tajweedWhyHere => 'Why here';

  @override
  String get tajweedWhenApplies => 'When it applies';

  @override
  String tajweedWordRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules in this word',
      one: '$count rule in this word',
    );
    return '$_temp0';
  }

  @override
  String get tajweedNamesLabel => 'Rule names';

  @override
  String get tajweedNamesSimple => 'Simple';

  @override
  String get tajweedNamesTerms => 'Terms';

  @override
  String get tajweedHowDetail => 'How to read — in detail';

  @override
  String tajweedCounts(String counts) {
    return 'Counts: $counts';
  }

  @override
  String get tajweedHowToRead => 'How to read';

  @override
  String get tajweedOccurrencesAyah => 'Where in this ayah';

  @override
  String get tajweedListen => 'Listen to this word';

  @override
  String get tajweedStop => 'Stop';

  @override
  String get tajweedSlow => '0.75×';

  @override
  String get tajweedSlowLabel => 'Slower, 0.75×';

  @override
  String get tajweedClose => 'Close';

  @override
  String get tajweedReviewNote =>
      'These explanations are being reviewed by a tajweed teacher.';

  @override
  String get tajweedAudioError => 'Could not play this word.';

  @override
  String get tajweedAudioUnavailable =>
      'No reciter has timings for these words, so they cannot play alone. You can listen to the whole ayah.';

  @override
  String get tajweedBreakdown => 'Tajweed breakdown';

  @override
  String get tajweedPlayAyah => 'Listen to the whole ayah';

  @override
  String tajweedStepOf(int current, int total) {
    return '$current of $total';
  }

  @override
  String tajweedStepNumber(int number) {
    return 'Step $number';
  }

  @override
  String get tajweedPrevious => 'Back';

  @override
  String get tajweedNext => 'Next';

  @override
  String get tajweedToSummary => 'Summary';

  @override
  String get tajweedDone => 'Done';

  @override
  String get tajweedSummary => 'Summary';

  @override
  String get tajweedSummaryTitle => 'Rules met in this ayah';

  @override
  String get tajweedRestart => 'Start over';

  @override
  String get tajweedBackToSummary => 'Back to summary';

  @override
  String get tajweedNextStep => 'Next step';

  @override
  String get tajweedPreviousStep => 'Previous step';

  @override
  String get tajweedCourseTitle => 'Tajweed';

  @override
  String get tajweedCourseHint => 'Reading rules step by step';

  @override
  String tajweedCourseProgress(int completed, int total) {
    return '$completed of $total lessons';
  }

  @override
  String get tajweedCourseStart => 'Start the course';

  @override
  String get tajweedCourseContinue => 'Continue';

  @override
  String get tajweedCourseAllCompleted => 'All lessons completed';

  @override
  String get tajweedCourseStatusCompleted => 'Completed';

  @override
  String get tajweedCourseStatusInProgress => 'Started';

  @override
  String tajweedCourseStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get tajweedCourseRule => 'The rule';

  @override
  String get tajweedCourseStepExplanation => 'Explanation';

  @override
  String get tajweedCourseStepTable => 'Table';

  @override
  String get tajweedCourseStepPractise => 'How to practise';

  @override
  String get tajweedCourseLetters => 'Letters of the rule';

  @override
  String tajweedCourseExampleOf(int current, int total) {
    return 'Example $current of $total';
  }

  @override
  String tajweedCourseAyahReference(int surah, int ayah) {
    return 'Surah $surah, ayah $ayah';
  }

  @override
  String get tajweedCourseMoreExamples => 'More examples';

  @override
  String get tajweedCourseExamplesLoading => 'Finding examples in the Quran…';

  @override
  String get tajweedCourseExamplesError => 'Could not load the examples.';

  @override
  String get tajweedCourseRetry => 'Try again';

  @override
  String get tajweedCourseFindTitle => 'Find the rule in the ayah';

  @override
  String tajweedCourseFindPrompt(String rule) {
    return 'Tap the word that has $rule.';
  }

  @override
  String tajweedCourseFindCorrect(String rule) {
    return 'Correct! This is $rule.';
  }

  @override
  String get tajweedCourseFindWrong =>
      'This word does not have it — try another one.';

  @override
  String get tajweedCourseShowAnswer => 'Show the answer';

  @override
  String tajweedCourseAnswerShown(String rule) {
    return 'Here is $rule.';
  }

  @override
  String get tajweedCourseAnotherAyah => 'Another ayah';

  @override
  String get tajweedCourseFinish => 'Finish the lesson';

  @override
  String get tajweedCourseLessonCompleted => 'Lesson completed';

  @override
  String tajweedCourseNextLesson(String title) {
    return 'Next lesson: $title';
  }

  @override
  String get tajweedCourseAllLessons => 'All lessons';

  @override
  String get tajweedCourseUnavailable => 'The course is not available yet.';

  @override
  String tajweedCourseChapterCount(int completed, int total) {
    return '$completed/$total';
  }

  @override
  String tajweedCourseChapterProgress(int completed, int total) {
    return 'Lessons completed: $completed of $total';
  }

  @override
  String tajweedCourseChapterOf(String chapter, int completed, int total) {
    return '$chapter: $completed of $total';
  }

  @override
  String get tajweedCourseLessonOpen => 'Start';

  @override
  String get tajweedCourseWhatToDo => 'What to do';

  @override
  String get tajweedCourseWhen => 'When';

  @override
  String get tajweedCourseLooks => 'What it looks like';

  @override
  String get tajweedCourseHear => 'Listen';

  @override
  String get tajweedCourseDetails => 'Detailed explanation';

  @override
  String get tajweedCourseListenFor => 'Listen for';

  @override
  String get tajweedCourseLearned => 'You have learned the rule';

  @override
  String get tajweedPracticeTitle => 'Tajweed practice';

  @override
  String get tajweedPracticeShort => 'Practice';

  @override
  String get tajweedPracticeDescription =>
      'Tasks on the lessons you have passed: find a rule in an ayah, name it, recognise it by ear.';

  @override
  String get tajweedPracticeCta =>
      'Practise the rules you have passed on ayahs from the whole Quran.';

  @override
  String get tajweedPracticeOpen => 'Open the practice';

  @override
  String get tajweedPracticeStart => 'Start practising';

  @override
  String get tajweedPracticeNoLessons =>
      'Pass at least one lesson of the course first: the practice is built from the rules you have passed.';

  @override
  String get tajweedPracticeToCourse => 'To the course';

  @override
  String get tajweedPracticeScore => 'Score';

  @override
  String get tajweedPracticeStreak => 'Streak';

  @override
  String tajweedPracticeStreakDays(int count) {
    return '$count days in a row';
  }

  @override
  String tajweedPracticeReviewCount(int count) {
    return 'To review: $count';
  }

  @override
  String get tajweedPracticeLearned => 'Rules you have passed';

  @override
  String tajweedPracticeTaskOf(int current, int total) {
    return 'Task $current of $total';
  }

  @override
  String get tajweedPracticeReviewBadge => 'Review';

  @override
  String tajweedPracticeFindPrompt(String rule) {
    return 'Find in the ayah: $rule';
  }

  @override
  String get tajweedPracticeIdentifyPrompt =>
      'Which rule is in the marked place?';

  @override
  String get tajweedPracticeListenPrompt => 'Listen and name the rule';

  @override
  String get tajweedPracticeOptions => 'Answers';

  @override
  String get tajweedPracticeCorrect => 'Correct!';

  @override
  String tajweedPracticeWrong(String rule) {
    return 'Not quite. This is $rule.';
  }

  @override
  String get tajweedPracticeLoading => 'Building the tasks…';

  @override
  String get tajweedPracticeError => 'Could not build the tasks.';

  @override
  String get tajweedPracticeNext => 'Next';

  @override
  String get tajweedPracticePrevious => 'Back';

  @override
  String get tajweedPracticeFinish => 'Finish';

  @override
  String tajweedPracticeSummary(int correct, int total) {
    return '$correct of $total correct';
  }

  @override
  String get tajweedPracticeAgain => 'Practise again';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get coursesSubtitle => 'Topics with study notes';

  @override
  String get coursesOfflineBanner => 'No internet — showing saved courses';

  @override
  String get coursesEmpty => 'New courses will appear here.';

  @override
  String get coursesOfflineEmpty =>
      'No saved courses yet. Open a course online and it stays on your phone.';

  @override
  String get coursesLoadFailed => 'Could not load the courses';

  @override
  String get coursesContinue => 'Continue';

  @override
  String get coursesStart => 'Start';

  @override
  String coursesLessonCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return '$_temp0';
  }

  @override
  String coursesHours(int hours) {
    return '$hours h';
  }

  @override
  String coursesHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String coursesStatusStarted(int done, int total) {
    return 'Started · $done/$total';
  }

  @override
  String get coursesStatusCompleted => 'Completed';

  @override
  String coursesNamesHint(int count) {
    return 'Names: $count · meaning, explanation and an ayah';
  }

  @override
  String coursesNamesLearned(int done, int total) {
    return 'Learned $done of $total';
  }

  @override
  String coursesProgress(int done, int total) {
    return 'Topics studied: $done of $total';
  }

  @override
  String coursesTopicOf(int number, int total) {
    return 'Topic $number of $total';
  }

  @override
  String get coursesContinueTopic => 'Continue the topic';

  @override
  String coursesLessonOf(String course, int number, int total) {
    return '$course · topic $number of $total';
  }

  @override
  String get coursesSource => 'Author and sources';

  @override
  String get coursesLessons => 'Topics';

  @override
  String get coursesNotes => 'Study notes';

  @override
  String get coursesSources => 'Sources';

  @override
  String get coursesImportant => 'Important';

  @override
  String get coursesMarkWarning => 'Attention';

  @override
  String get coursesMarkHelp => 'Explanation';

  @override
  String get coursesMarkClose => 'Close';

  @override
  String get coursesEvidenceAyah => 'Ayah';

  @override
  String get coursesEvidenceHadith => 'Hadith';

  @override
  String get coursesLinkOpensBrowser => 'opens in the browser';

  @override
  String get coursesMarkDone => 'Mark as studied';

  @override
  String get coursesLessonDone => 'Topic studied';

  @override
  String get coursesUnmark => 'Unmark';

  @override
  String get coursesPrevious => 'Back';

  @override
  String get coursesNext => 'Next';

  @override
  String coursesPreviousTopic(String title) {
    return 'Previous: $title';
  }

  @override
  String coursesNextTopic(String title) {
    return 'Next: $title';
  }

  @override
  String get coursesAllLessons => 'All topics';

  @override
  String get coursesCompleted => 'Course completed';

  @override
  String get coursesUpdateApp => 'Update the app';

  @override
  String get coursesUpdateAppMessage =>
      'This course needs a newer version of IQRO.';

  @override
  String get coursesUnavailable => 'This course is not available';

  @override
  String get coursesLessonNotFound => 'This topic is not in the course';

  @override
  String coursesVideoMeta(String duration, int size) {
    return '$duration · $size MB';
  }

  @override
  String coursesVideoWatch(String title, String meta) {
    return 'Watch the video «$title», $meta';
  }

  @override
  String coursesVideoResumeFrom(String time) {
    return 'Continue from $time';
  }

  @override
  String coursesVideoFrom(String time) {
    return 'Video from $time';
  }

  @override
  String coursesVideoLanguage(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'ru': 'Video in Russian',
      'en': 'Video in English',
      'ar': 'Video in Arabic',
      'tr': 'Video in Turkish',
      'other': 'Video in another language',
    });
    return '$_temp0';
  }

  @override
  String get coursesVideoFailed => 'The video did not load';

  @override
  String get coursesVideoBack10 => 'Back 10 seconds';

  @override
  String get coursesVideoForward10 => 'Forward 10 seconds';

  @override
  String get coursesVideoPosition => 'Video position';

  @override
  String get coursesVideoFullscreen => 'Full screen';

  @override
  String get coursesVideoExitFullscreen => 'Exit full screen';

  @override
  String get lessonMediaSlides => 'Slides';

  @override
  String lessonMediaSlideOf(int current, int total) {
    return 'Slide $current of $total';
  }

  @override
  String lessonMediaSlideCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get lessonMediaPreviousSlide => 'Previous slide';

  @override
  String get lessonMediaNextSlide => 'Next slide';

  @override
  String get coursesShare => 'Share';

  @override
  String get coursesVoteQuestion => 'Was this lesson helpful?';

  @override
  String get coursesVoteHelpful => 'Helpful';

  @override
  String get coursesVoteNotHelpful => 'Not really';

  @override
  String get coursesVoteThanks => 'Thank you for the feedback';

  @override
  String get coursesRatingQuestion => 'How helpful was the course?';

  @override
  String coursesRatingStars(int stars) {
    return '$stars of 5';
  }

  @override
  String get coursesRatingComment => 'Comment (optional)';

  @override
  String get coursesSend => 'Send';

  @override
  String coursesRatingThanks(int stars) {
    return 'Thank you! Your rating: $stars of 5';
  }

  @override
  String get coursesRatingChange => 'Change';

  @override
  String get coursesSendFailed => 'Could not send. Please try again.';

  @override
  String get coursesSendTooOften =>
      'Too many attempts. Please try again later.';

  @override
  String get coursesReportError => 'Report an error';

  @override
  String get coursesReportType => 'Type of issue';

  @override
  String get coursesReportReligious => 'Error in religious content';

  @override
  String get coursesReportTypo => 'Typo or translation';

  @override
  String get coursesReportTechnical => 'The video or page does not work';

  @override
  String get coursesReportOther => 'Other';

  @override
  String get coursesReportMessage => 'Description of the issue';

  @override
  String get coursesReportMessageRequired => 'Describe the issue';

  @override
  String get coursesReportEmail => 'Email for a reply (optional)';

  @override
  String coursesReportThanks(String id) {
    return 'Thank you! Request number $id';
  }

  @override
  String get coursesReportOpen => 'Open the request';

  @override
  String get queueAfterSurah => 'After the surah';

  @override
  String get queueModeStop => 'Stop';

  @override
  String get queueModeNext => 'Next';

  @override
  String get queueModeLoop => 'Loop';

  @override
  String get queueTitle => 'Queue';

  @override
  String get queueUpNext => 'Up next';

  @override
  String get queueWholeQuranFromStart => 'Whole Quran from the start';

  @override
  String get listenWholeQuran => 'Listen to the whole Quran';

  @override
  String get recitationVariant => 'Recitation';

  @override
  String get chooseRecitationVariant => 'What to listen to';

  @override
  String queueHeldSurahs(int count) {
    return '$count of 114 surahs available';
  }

  @override
  String queueMissingSurahs(int from, int to) {
    return 'Surahs $from–$to not uploaded';
  }

  @override
  String queueMissingSurah(int number) {
    return 'Surah $number not uploaded';
  }

  @override
  String get recitationAllSurahs => 'All 114 surahs';

  @override
  String recitationSomeSurahs(int count) {
    return '$count of 114 surahs';
  }

  @override
  String get onboardingWelcomeTitle => 'Welcome to IQRO';

  @override
  String get onboardingWelcomeBody =>
      'Quran, du‘a, prayer and learning in one app. Choose a language: the app switches right away.';

  @override
  String get onboardingLanguageHint =>
      'Your phone\'s language is preselected. You can change it any time in Settings.';

  @override
  String get onboardingRtl => 'right to left';

  @override
  String get onboardingSkipTour => 'Skip tour';

  @override
  String get onboardingNext => 'Next';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String onboardingSlideOf(int current, int total) {
    return 'Slide $current of $total';
  }

  @override
  String get onboardingTourQuranTitle => 'Quran and Mushaf';

  @override
  String get onboardingTourQuran1 =>
      'The Quran text with translations and tafsirs in four languages.';

  @override
  String get onboardingTourQuran2 =>
      'The Mushaf page by page, like a printed copy.';

  @override
  String get onboardingTourQuran3 =>
      'Colour-coded tajweed, bookmarks and notes on ayahs.';

  @override
  String get onboardingTourAudioTitle => 'Audio and reciters';

  @override
  String get onboardingTourAudio1 =>
      'Well-known reciters and a player that highlights the current ayah.';

  @override
  String get onboardingTourAudio2 =>
      'A listening queue and controls on the lock screen.';

  @override
  String get onboardingTourAudio3 =>
      'Download surahs to listen without internet.';

  @override
  String get onboardingTourStudyTitle => 'Learn step by step';

  @override
  String get onboardingTourStudy1 =>
      'A reading plan: a daily goal and reading after prayer.';

  @override
  String get onboardingTourStudy2 => 'Memorize surahs with scheduled review.';

  @override
  String get onboardingTourStudy3 =>
      'Courses on prayer and tajweed: video, practice and quizzes.';

  @override
  String get onboardingTourDailyTitle => 'Every day';

  @override
  String get onboardingTourDaily1 =>
      'Prayer times, qibla direction and the Hijri calendar.';

  @override
  String get onboardingTourDaily2 => 'Du‘a and adhkar for many occasions.';

  @override
  String get onboardingTourDaily3 =>
      'Works offline: what you download stays with you.';

  @override
  String get onboardingGoalTitle => 'Your goal';

  @override
  String get onboardingGoalBody =>
      'We\'ll tailor the home screen and daily plan. You can change it later in Plan.';

  @override
  String get onboardingDailyNorm => 'Daily goal';

  @override
  String onboardingPerDay(String amount) {
    return '$amount a day';
  }

  @override
  String get onboardingLess => 'Less';

  @override
  String get onboardingMore => 'More';

  @override
  String get onboardingPrayerTitle => 'Prayer times';

  @override
  String get onboardingPrayerBody =>
      'To calculate prayer times and the qibla we need your city. The IQRO server gets the coordinates only for the calculation and does not store them.';

  @override
  String get onboardingUseLocation => 'Detect my location';

  @override
  String get onboardingUseLocationHint => 'Approximate, to the neighbourhood';

  @override
  String get onboardingChooseCity => 'Choose a city from the list';

  @override
  String get onboardingChooseCityHint => 'No location access needed';

  @override
  String onboardingLocationSelected(String place) {
    return 'Selected: $place';
  }

  @override
  String get onboardingPrayerOffline =>
      'No connection to the server. You can set up prayer times later on the Prayer screen.';

  @override
  String get onboardingLater => 'Later';

  @override
  String get onboardingRemindersTitle => 'Reminders';

  @override
  String get onboardingRemindersBody =>
      'We\'ll notify you when each prayer time begins. Without permission everything still works, just without reminders.';

  @override
  String get onboardingFivePrayers => 'Five daily prayers';

  @override
  String get onboardingPreviewBody => 'Prayer time has begun';

  @override
  String get onboardingNotificationsOn => 'Notifications are allowed';

  @override
  String get onboardingNotificationsBlocked =>
      'Notifications are off. You can turn them on in your phone\'s settings.';

  @override
  String get onboardingExactTitle => 'Right on time';

  @override
  String get onboardingExactBody =>
      'Android may delay notifications by a few minutes to save battery. To get prayer reminders exactly on time, allow IQRO “Alarms & reminders”.';

  @override
  String get onboardingExactStep1 => 'Tap “Open settings”';

  @override
  String get onboardingExactStep2 =>
      'Turn on “Allow setting alarms and reminders”';

  @override
  String get onboardingExactStep3 => 'Come back to IQRO';

  @override
  String get onboardingOpenSettings => 'Open settings';

  @override
  String get onboardingKeepApproximate => 'Keep approximate time';

  @override
  String get onboardingSoundTitle => 'Adhan sound';

  @override
  String get onboardingSoundBody =>
      'Notification sound is off. Without it there will be no adhan.';

  @override
  String get onboardingSoundSwitch => 'Notification sound';

  @override
  String get onboardingSoundOn => 'Sound is on, you will hear the adhan.';

  @override
  String get onboardingAnalyticsCounts =>
      'Counted: surah opens, audio plays, completed lessons, shares and sign-ins';

  @override
  String get onboardingAnalyticsNever =>
      'Never sent: your location, notes, name or email';

  @override
  String get onboardingDoneTitle => 'All set';

  @override
  String get onboardingDoneBody =>
      'May Allah make your reading easy and blessed.';

  @override
  String get onboardingSummaryPlan => 'Plan';

  @override
  String get onboardingRemindersOn => 'On';

  @override
  String get onboardingAnalyticsOn => 'Allowed';

  @override
  String get onboardingAnalyticsOff => 'Not allowed';

  @override
  String get onboardingDoneHint =>
      'You can change all of this in Settings, and replay this introduction there too.';

  @override
  String get onboardingStart => 'Start';

  @override
  String get onboardingReplay => 'Replay the introduction';

  @override
  String get onboardingReplayHint => 'Features, language and permissions';

  @override
  String get memorizationListLearn => 'Learn';

  @override
  String memorizationListLearnTitle(String range) {
    return 'Learn $range';
  }

  @override
  String get memorizationListAddedToQueue =>
      'Added to your memorization queue.';

  @override
  String get memorizationListOpen => 'Open';

  @override
  String memorizationListAlreadyIn(String range) {
    return 'Already in your list: $range.';
  }

  @override
  String get memorizationListAlreadyInShort => 'Already in your list.';

  @override
  String get memorizationListContinuesCurrent =>
      'This ayah comes right after your current range.';

  @override
  String memorizationListExtendTo(String range) {
    return 'Extend to $range';
  }

  @override
  String get memorizationListQueueSeparately => 'Queue separately';

  @override
  String memorizationListCurrentIs(String range) {
    return 'You are learning $range now.';
  }

  @override
  String get memorizationListAddToQueue => 'Add to queue';

  @override
  String get memorizationListLearnNow => 'Learn now';

  @override
  String get memorizationListCurrent => 'Learning now';

  @override
  String get memorizationListNoCurrent => 'Current range memorized';

  @override
  String memorizationListMemorizedCount(int count) {
    return 'Ayahs memorized: $count';
  }

  @override
  String get memorizationListMarkMemorized => 'Memorized';

  @override
  String memorizationListNextPrompt(String range) {
    return 'Next: $range — start?';
  }

  @override
  String get memorizationListBegin => 'Start';

  @override
  String memorizationListQueue(int count) {
    return 'Queue · $count';
  }

  @override
  String memorizationListRemove(String range) {
    return 'Remove $range from the queue';
  }

  @override
  String memorizationListItemRange(String surah, String range) {
    return '$surah, $range';
  }

  @override
  String get appUpdateTitle => 'A new version of IQRO is available';

  @override
  String get appUpdateText =>
      'The update downloads in the background, and you can keep using the app.';

  @override
  String get appUpdateRequiredText =>
      'This is an important update: please install it so the app keeps working correctly.';

  @override
  String get appUpdateLater => 'Later';

  @override
  String get appUpdateInstall => 'Update';

  @override
  String get appUpdateReadyTitle => 'Update downloaded';

  @override
  String get appUpdateReadyText =>
      'Restart to update. The app will close for a few seconds.';

  @override
  String get appUpdateRestart => 'Restart';

  @override
  String get appUpdateStoreText =>
      'The IQRO page opens in Google Play; tap “Update” there.';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get appUpdateOpenStore => 'Open Google Play';

  @override
  String get appUpdateAppStoreText =>
      'The IQRO page opens in the App Store; tap “Update” there.';

  @override
  String get appUpdateOpenAppStore => 'Update in the App Store';

  @override
  String get appUpdateDownloadingTitle => 'Downloading the update';

  @override
  String get appUpdateDownloadingText =>
      'Keep using the app as usual. When the download finishes, “Restart” appears here.';

  @override
  String appUpdateInstalled(String version) {
    return 'You have $version';
  }

  @override
  String get listenWord => 'Listen to the word';

  @override
  String get listenSelection => 'Listen to the selection';

  @override
  String get wordRangeWord => 'Word';

  @override
  String get ayahMenu => 'Ayah menu';

  @override
  String get tajweedSelectFrom => 'Select from here';

  @override
  String wordAt(String ayah, int position) {
    return '$ayah, word $position';
  }

  @override
  String wordNumberOf(int number, int count) {
    return 'Word $number of $count';
  }

  @override
  String repeatRound(int round, int total) {
    return 'repeat $round of $total';
  }

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get repeatOnce => 'Once';

  @override
  String get repeatThreeTimes => '3 times';

  @override
  String get repeatForever => 'Endless';

  @override
  String get wordRangeHint => 'Drag the handles to change the selection';

  @override
  String get wordRangeError => 'Could not play the selection.';

  @override
  String get wordTimingsUnavailable =>
      'There is no word-by-word timing here for this reciter, so this ayah plays only as a whole. Not every reciter has it, and some not in every ayah.';

  @override
  String wordRangeTeachingVoice(String reciter) {
    return 'Voice: $reciter, teaching recitation. The chosen reciter has no word-by-word timing.';
  }

  @override
  String wordRangeOtherVoice(String reciter, String style) {
    return 'Voice: $reciter · $style. The chosen reciter has no word-by-word timing here.';
  }

  @override
  String get shareCardSend => 'Share';

  @override
  String get shareCardStory => 'Story';

  @override
  String get shareCardPost => 'Post';

  @override
  String get shareCardColourEmerald => 'Emerald';

  @override
  String get shareCardColourTurquoise => 'Turquoise';

  @override
  String get shareCardColourMidnight => 'Midnight blue';

  @override
  String shareCardPart(int number, int total) {
    return 'Picture $number of $total';
  }

  @override
  String get shareCardTooLong =>
      'This text is too long for a picture. You can send it as text with a link.';

  @override
  String get shareCardSendText => 'Send as text';

  @override
  String get shareCardPreparing => 'Preparing the picture…';

  @override
  String get shareCardFailed =>
      'The picture could not be made. The text and the link can still be sent.';

  @override
  String get shareSelection => 'Share the selection';

  @override
  String shareCardFromAyah(String reference) {
    return 'from ayah $reference';
  }

  @override
  String shareCardFromAyahs(String reference) {
    return 'from ayahs $reference';
  }

  @override
  String get recitationCheck => 'Recitation check';

  @override
  String get recitationStop => 'Turn the microphone off';

  @override
  String get recitationHint => 'Tap and read aloud';

  @override
  String get recitationNoticeHow =>
      'Turn the microphone on and read aloud: the word you are reading is highlighted. If you skip a word or say another one, the highlight turns red and the phone vibrates; read the word rightly and the reading goes on.';

  @override
  String get recitationNoticeVoice =>
      'Your voice is recognised by Apple\'s speech recognition: on the device itself where it can, otherwise over the internet. IQRO does not keep the recording and does not send it to its own server. Next the system will ask for two permissions: speech recognition and the microphone.';

  @override
  String get recitationNoticeLimits =>
      'The check covers the words, not tajweed or vowel marks.';

  @override
  String get recitationNoticeVoiceOnDevice =>
      'Your voice is heard by a program on the phone itself: the sound is sent nowhere and no internet is needed. IQRO does not keep the recording. If it cannot start on this phone, Google\'s speech recognition service listens instead, and the sound then goes to it.';

  @override
  String get recitationNoticeVoiceOnDeviceApple =>
      'Your voice is heard by a program on the phone itself: the sound is sent nowhere and no internet is needed. IQRO does not keep the recording. Next the system will ask for the microphone permission. If the program cannot start on this phone, Apple\'s speech recognition listens instead: the system will also ask for the speech recognition permission, and the sound then goes to it, on the device itself where it can, otherwise over the internet.';

  @override
  String get recitationNoticeLimitsOnDevice =>
      'The check covers the words, letters and short vowels. Of tajweed, plain mistakes in ghunnah, ikhfa and iqlab, qalqalah, izhar, shaddah and madd; other rules are not checked yet. The program can be wrong and does not replace a teacher.';

  @override
  String get recitationNoticeStart => 'Turn the microphone on';

  @override
  String get recitationListening => 'Listening…';

  @override
  String get recitationNotHearing =>
      'I can\'t hear you. Read aloud and check the internet';

  @override
  String get recitationNotHearingOnDevice =>
      'I can\'t hear you. Read aloud, closer to the phone';

  @override
  String get recitationNotRecognised =>
      'I can hear you, but the word was not recognised. Read it again';

  @override
  String get recitationHintSkipped => 'A word was left out. Read it';

  @override
  String recitationHintLetter(String heard, String expected) {
    return 'Heard “$heard” instead of “$expected”';
  }

  @override
  String recitationHintVowel(String heard, String expected) {
    return 'Another vowel: heard $heard, written $expected';
  }

  @override
  String get recitationVowelFatha => 'fatha';

  @override
  String get recitationVowelKasra => 'kasra';

  @override
  String get recitationVowelDamma => 'damma';

  @override
  String get recitationHintGhunnah =>
      'The ghunnah is too short: hold the nasal sound';

  @override
  String get recitationHintMadd =>
      'The madd is too short: hold the vowel longer';

  @override
  String get recitationHintUnknown =>
      'The word was not recognised. Read it again';

  @override
  String get recitationHintIkhfa =>
      'Ikhfa: the “n” is not said clearly here — hide it in the nose';

  @override
  String get recitationHintIqlab =>
      'Iqlab: the “n” before “b” is read as a nasal “m”';

  @override
  String get recitationHintQalqalah =>
      'The qalqalah is missing: let the letter bounce';

  @override
  String get recitationHintShaddah => 'Shaddah: the letter is not doubled';

  @override
  String recitationHintShaddahLetter(String letter) {
    return 'The letter “$letter” is doubled here (shaddah): hold it';
  }

  @override
  String get recitationHintMaddNatural =>
      'A long vowel was read short: hold it for two counts';

  @override
  String get recitationHintIzhar => 'Izhar: the “n” is said short, not held';

  @override
  String get recitationHintOmitted =>
      'A sound or syllable of the word is left out';

  @override
  String get recitationHintAdded => 'There is an extra sound in the word';

  @override
  String get recitationUnavailable =>
      'Speech recognition is unavailable: the phone has no recognition service or the microphone is not allowed.';

  @override
  String get recitationDenied =>
      'The microphone or speech recognition is not allowed in iPhone Settings.';

  @override
  String get recitationDictationOff =>
      'Turn on Dictation: Settings → General → Keyboard.';

  @override
  String get recitationMicBusy =>
      'The microphone is busy in another app or unavailable.';

  @override
  String get recitationNoArabic =>
      'Speech recognition on this phone does not support Arabic.';

  @override
  String get recitationNoNetwork =>
      'No connection to the speech recognition service. Check the internet.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSubtitle =>
      'Everything IQRO reminds you of, in one place';

  @override
  String get notificationsMoreHint => 'Prayer, adhan, Friday, review';

  @override
  String get afterPrayerReadingSection => 'Reading after prayer';

  @override
  String get afterPrayerReadingSwitch => 'Remind me of the plan';

  @override
  String get afterPrayerReadingHint =>
      'The prayer notification says how many pages to read after it. The same switch as on the site.';

  @override
  String get afterPrayerReadingPagesOnly =>
      'Works when the daily goal is in pages.';

  @override
  String get fridaySection => 'Friday';

  @override
  String get occasionFridayKahf => 'Surah al-Kahf';

  @override
  String get occasionFridayKahfHint => 'On Friday, an hour after sunrise';

  @override
  String get occasionFridayLastHour => 'The last hour before Maghrib';

  @override
  String get occasionFridayLastHourHint =>
      'A time when du‘a is answered · an hour before Maghrib';

  @override
  String get salawatSection => 'Salawat upon the Prophet ﷺ';

  @override
  String get occasionFridaySalawat => 'Every hour on Friday';

  @override
  String get occasionFridaySalawatHint =>
      'From Fajr to Maghrib: a short salawat and a vibration';

  @override
  String occasionNextAt(String time) {
    return 'Next: $time';
  }

  @override
  String get occasionNextNone => 'The next one is not planned yet';

  @override
  String get phoneNotificationSettings => 'Phone notification settings';

  @override
  String get phoneNotificationSettingsHint => 'Sound, banners, Do Not Disturb';

  @override
  String get moreContactSection => 'Get in touch';

  @override
  String get moreAppSection => 'App';

  @override
  String get contactUs => 'Contact us';

  @override
  String get contactUsHint => 'A question, a mistake or a wish';

  @override
  String get contactSheetBody =>
      'Write to us by email. Once you sign in, you can write right in the app.';

  @override
  String get contactByEmail => 'Write an email';

  @override
  String get contactSignIn => 'Sign in to write in the app';

  @override
  String get followUs => 'Follow us';

  @override
  String get followUsHint => 'Telegram, Instagram, YouTube and more';

  @override
  String get socialSheetTitle => 'IQRO on social media';

  @override
  String get socialSheetBody => 'Follow us to hear IQRO news first.';

  @override
  String get socialUnavailable =>
      'The list could not be loaded. Check the internet.';

  @override
  String get rateApp => 'Rate IQRO';

  @override
  String get rateAppHintAndroid => 'A review on Google Play';

  @override
  String get rateAppHintIos => 'A review on the App Store';

  @override
  String get quranSearchTitle => 'Search the Quran';

  @override
  String get quranSearchHint => 'A word from an ayah or its translation';

  @override
  String get quranSearchIntro =>
      'Type a word in Arabic or in the language of your translation to see the ayahs that have it. A number like “2:255” or the name of a surah opens the place at once.';

  @override
  String get quranSearchEmpty =>
      'Nothing found. Check the spelling or try another word.';

  @override
  String quranSearchCount(int count) {
    return 'Ayahs found: $count';
  }

  @override
  String get quranSearchMore => 'Show more';

  @override
  String get quranSearchOffline =>
      'Search needs the internet. Check the connection and try again.';

  @override
  String get quiz => 'Quiz';

  @override
  String get quizHint => 'Test yourself on course topics';

  @override
  String get quizOther => 'Other';

  @override
  String quizQuestionCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '$count question',
    );
    return '$_temp0';
  }

  @override
  String quizBest(int correct, int total) {
    return 'Best result: $correct of $total';
  }

  @override
  String quizMistakes(int count) {
    return 'Mistakes: $count';
  }

  @override
  String get quizStart => 'Start';

  @override
  String quizRepeatMistakes(int count) {
    return 'Repeat mistakes ($count)';
  }

  @override
  String quizQuestionOf(int number, int total) {
    return 'Question $number of $total';
  }

  @override
  String get quizCorrect => 'Correct!';

  @override
  String get quizWrong => 'Wrong';

  @override
  String get quizYourAnswer => 'your answer';

  @override
  String get quizRightAnswer => 'correct answer';

  @override
  String quizSource(String source) {
    return 'Source: $source';
  }

  @override
  String quizLessonLink(String title) {
    return 'More in the topic “$title” →';
  }

  @override
  String get quizNext => 'Next';

  @override
  String get quizShowResult => 'Result';

  @override
  String quizScore(int correct, int total) {
    return '$correct of $total';
  }

  @override
  String get quizMistakesTitle => 'Mistakes';

  @override
  String get quizAllCorrect => 'All answers are correct';

  @override
  String get quizRetake => 'Take again';

  @override
  String get quizAllQuizzes => 'All quizzes';

  @override
  String get quizBackToCourse => 'Back to the course';

  @override
  String quizCourse(String title) {
    return 'Course “$title”';
  }

  @override
  String get quizCheckYourself => 'Test yourself';

  @override
  String get quizOfflineBanner => 'No internet — saved quizzes are shown';

  @override
  String get quizEmpty => 'New quizzes will appear here.';

  @override
  String get quizOfflineEmpty =>
      'No saved quizzes yet. Open this section online and the quizzes will stay on the phone.';

  @override
  String get quizLoadFailed => 'Could not load quizzes';

  @override
  String get quizUnavailable => 'This quiz is not available';

  @override
  String get quizUpdateAppMessage => 'This quiz needs a newer version of IQRO.';

  @override
  String coursesChapter(int number, String title) {
    return 'Chapter $number · $title';
  }
}
