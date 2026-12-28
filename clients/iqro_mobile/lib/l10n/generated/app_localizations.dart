import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('ru'),
    Locale('tr'),
  ];

  /// No description provided for @homePrayerIn.
  ///
  /// In en, this message translates to:
  /// **'In {time}'**
  String homePrayerIn(String time);

  /// No description provided for @homeSavedHint.
  ///
  /// In en, this message translates to:
  /// **'Saved ayahs and duas'**
  String get homeSavedHint;

  /// No description provided for @homeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get homeDownloads;

  /// No description provided for @homeSections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get homeSections;

  /// No description provided for @homeAllSections.
  ///
  /// In en, this message translates to:
  /// **'All sections'**
  String get homeAllSections;

  /// No description provided for @homeReadingPractice.
  ///
  /// In en, this message translates to:
  /// **'Reading practice'**
  String get homeReadingPractice;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @emptyBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. Save an ayah using the bookmark icon in the reader.'**
  String get emptyBookmarks;

  /// No description provided for @bookmarksLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load bookmarks'**
  String get bookmarksLoadError;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @emptyNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Add a note to an ayah in the Mushaf.'**
  String get emptyNotes;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note about this ayah'**
  String get noteHint;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'YOUR NOTE'**
  String get noteLabel;

  /// No description provided for @noteWordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} word} other{{count} words}}'**
  String noteWordCount(int count);

  /// No description provided for @removeNote.
  ///
  /// In en, this message translates to:
  /// **'Remove note'**
  String get removeNote;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get noteSaved;

  /// No description provided for @noteRemoved.
  ///
  /// In en, this message translates to:
  /// **'Note removed'**
  String get noteRemoved;

  /// No description provided for @highlightAyah.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlightAyah;

  /// No description provided for @chooseHighlightColor.
  ///
  /// In en, this message translates to:
  /// **'Choose highlight color'**
  String get chooseHighlightColor;

  /// No description provided for @highlightColorEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get highlightColorEmerald;

  /// No description provided for @highlightColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get highlightColorYellow;

  /// No description provided for @highlightColorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get highlightColorPink;

  /// No description provided for @highlightColorLime.
  ///
  /// In en, this message translates to:
  /// **'Lime'**
  String get highlightColorLime;

  /// No description provided for @highlightColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get highlightColorBlue;

  /// No description provided for @highlightColorLavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get highlightColorLavender;

  /// No description provided for @removeHighlight.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get removeHighlight;

  /// No description provided for @removeHighlightWithNote.
  ///
  /// In en, this message translates to:
  /// **'This ayah\'s note will be removed too.'**
  String get removeHighlightWithNote;

  /// No description provided for @highlightRemoved.
  ///
  /// In en, this message translates to:
  /// **'Highlight removed'**
  String get highlightRemoved;

  /// No description provided for @repeatSelectedAyah.
  ///
  /// In en, this message translates to:
  /// **'Repeat selected ayah'**
  String get repeatSelectedAyah;

  /// No description provided for @copyAyah.
  ///
  /// In en, this message translates to:
  /// **'Copy ayah'**
  String get copyAyah;

  /// No description provided for @shareAyah.
  ///
  /// In en, this message translates to:
  /// **'Share ayah'**
  String get shareAyah;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Ayah copied'**
  String get copied;

  /// No description provided for @copyAyahFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy ayah'**
  String get copyAyahFailed;

  /// No description provided for @mushafFitWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit width'**
  String get mushafFitWidth;

  /// No description provided for @mushafFitPage.
  ///
  /// In en, this message translates to:
  /// **'Whole page'**
  String get mushafFitPage;

  /// No description provided for @checkMushafUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkMushafUpdates;

  /// No description provided for @mushafUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Your downloaded Mushaf is up to date'**
  String get mushafUpToDate;

  /// No description provided for @updateMushaf.
  ///
  /// In en, this message translates to:
  /// **'Update Mushaf'**
  String get updateMushaf;

  /// No description provided for @updateMushafConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Download the updated pages ({size}). Your current Mushaf stays available until the new package has been downloaded and verified.'**
  String updateMushafConfirmation(String size);

  /// No description provided for @hijriCalendar.
  ///
  /// In en, this message translates to:
  /// **'Hijri calendar'**
  String get hijriCalendar;

  /// No description provided for @hijriMethod.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura · offline'**
  String get hijriMethod;

  /// No description provided for @hijriDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Calculated dates may differ from local moon sighting. Confirm Ramadan and Eid with your local community. The Islamic day begins at sunset on the preceding civil day.'**
  String get hijriDisclaimer;

  /// No description provided for @hijriAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Date adjustment'**
  String get hijriAdjustment;

  /// No description provided for @hijriAdjustmentHint.
  ///
  /// In en, this message translates to:
  /// **'Match your local community\'s calendar. The adjustment applies throughout the calendar.'**
  String get hijriAdjustmentHint;

  /// No description provided for @hijriSources.
  ///
  /// In en, this message translates to:
  /// **'References and sources'**
  String get hijriSources;

  /// No description provided for @hijriNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No special markers for this day.'**
  String get hijriNoEvents;

  /// No description provided for @hijriUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Date outside the supported calendar (1937–2077).'**
  String get hijriUnavailable;

  /// No description provided for @hijriToday.
  ///
  /// In en, this message translates to:
  /// **'Today in Hijri'**
  String get hijriToday;

  /// No description provided for @hijriCivilDate.
  ///
  /// In en, this message translates to:
  /// **'Civil date'**
  String get hijriCivilDate;

  /// No description provided for @hijriSunsetDate.
  ///
  /// In en, this message translates to:
  /// **'Date adjusted for local Maghrib'**
  String get hijriSunsetDate;

  /// No description provided for @hijriCivilHint.
  ///
  /// In en, this message translates to:
  /// **'Without today\'s Maghrib time, the civil day\'s date is shown.'**
  String get hijriCivilHint;

  /// No description provided for @hijriYearSuffix.
  ///
  /// In en, this message translates to:
  /// **'AH'**
  String get hijriYearSuffix;

  /// No description provided for @hijriEventHint.
  ///
  /// In en, this message translates to:
  /// **'These are reference markers, not a personal religious ruling. Eid is not marked as a voluntary fasting day; pilgrims have separate guidance for Arafah.'**
  String get hijriEventHint;

  /// No description provided for @appLicenses.
  ///
  /// In en, this message translates to:
  /// **'Component licenses'**
  String get appLicenses;

  /// No description provided for @hijriMonthName.
  ///
  /// In en, this message translates to:
  /// **'{month, select, m1{Muharram} m2{Safar} m3{Rabi al-Awwal} m4{Rabi al-Thani} m5{Jumada al-Ula} m6{Jumada al-Thani} m7{Rajab} m8{Shaban} m9{Ramadan} m10{Shawwal} m11{Dhul-Qadah} m12{Dhul-Hijjah} other{Hijri}}'**
  String hijriMonthName(String month);

  /// No description provided for @hijriEventName.
  ///
  /// In en, this message translates to:
  /// **'{event, select, ramadan{Ramadan} eidFitr{Eid al-Fitr} arafah{Day of Arafah} eidAdha{Eid al-Adha} tashriq{Days of Tashriq} ashura{Ashura} whiteDays{White days · 13–15} lastTenNights{Last ten nights of Ramadan} other{Notable date}}'**
  String hijriEventName(String event);

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'IQRO'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get navQuran;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get navAudio;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @newsTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get newsTitle;

  /// No description provided for @newsDescription.
  ///
  /// In en, this message translates to:
  /// **'New reciters, features and content on the site and in the app.'**
  String get newsDescription;

  /// No description provided for @newsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No news yet.'**
  String get newsEmpty;

  /// No description provided for @newsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get newsLoadMore;

  /// No description provided for @newsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the news. Try again later.'**
  String get newsLoadError;

  /// No description provided for @newsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get newsAll;

  /// No description provided for @newsFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'News type'**
  String get newsFilterLabel;

  /// No description provided for @newsFilterReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciters'**
  String get newsFilterReciter;

  /// No description provided for @newsFilterFeature.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get newsFilterFeature;

  /// No description provided for @newsFilterContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get newsFilterContent;

  /// No description provided for @newsFilterAppRelease.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get newsFilterAppRelease;

  /// No description provided for @newsFilterGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get newsFilterGeneral;

  /// No description provided for @newsKindReciter.
  ///
  /// In en, this message translates to:
  /// **'New reciter'**
  String get newsKindReciter;

  /// No description provided for @newsKindFeature.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get newsKindFeature;

  /// No description provided for @newsKindAppRelease.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get newsKindAppRelease;

  /// No description provided for @newsKindContent.
  ///
  /// In en, this message translates to:
  /// **'New content'**
  String get newsKindContent;

  /// No description provided for @newsKindGeneral.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get newsKindGeneral;

  /// No description provided for @newsUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get newsUnread;

  /// No description provided for @newsHowTo.
  ///
  /// In en, this message translates to:
  /// **'How to use it'**
  String get newsHowTo;

  /// No description provided for @newsMore.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get newsMore;

  /// No description provided for @newsPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get newsPrevious;

  /// No description provided for @newsNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get newsNext;

  /// No description provided for @newsCounter.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String newsCounter(int current, int total);

  /// No description provided for @newsBubble.
  ///
  /// In en, this message translates to:
  /// **'New: {count}. Open'**
  String newsBubble(int count);

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @namesOfAllah.
  ///
  /// In en, this message translates to:
  /// **'Names of Allah'**
  String get namesOfAllah;

  /// No description provided for @namesSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'This section is being prepared'**
  String get namesSoonTitle;

  /// No description provided for @namesSoonText.
  ///
  /// In en, this message translates to:
  /// **'The list of names is being checked against the books. It will appear here soon.'**
  String get namesSoonText;

  /// No description provided for @namesSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get namesSound;

  /// No description provided for @namesLabelsGroup.
  ///
  /// In en, this message translates to:
  /// **'Labels and voice'**
  String get namesLabelsGroup;

  /// No description provided for @namesLabelsLocale.
  ///
  /// In en, this message translates to:
  /// **'Eng'**
  String get namesLabelsLocale;

  /// No description provided for @namesSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get namesSeen;

  /// No description provided for @namesSeenCount.
  ///
  /// In en, this message translates to:
  /// **'{seen} of {total}'**
  String namesSeenCount(int seen, int total);

  /// No description provided for @namesWheelLabel.
  ///
  /// In en, this message translates to:
  /// **'Wheel of names: left and right arrows'**
  String get namesWheelLabel;

  /// No description provided for @namesNext.
  ///
  /// In en, this message translates to:
  /// **'Next name'**
  String get namesNext;

  /// No description provided for @namesOpenCard.
  ///
  /// In en, this message translates to:
  /// **'Open the card'**
  String get namesOpenCard;

  /// No description provided for @namesHint.
  ///
  /// In en, this message translates to:
  /// **'Turn the wheel with a finger. A tap on the centre moves to the next name. Tap the name under the wheel to open its card.'**
  String get namesHint;

  /// No description provided for @namesCardNumber.
  ///
  /// In en, this message translates to:
  /// **'Name {number} of {total}'**
  String namesCardNumber(int number, int total);

  /// No description provided for @namesListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get namesListen;

  /// No description provided for @namesStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get namesStop;

  /// No description provided for @namesLearned.
  ///
  /// In en, this message translates to:
  /// **'Learned'**
  String get namesLearned;

  /// No description provided for @namesMarkLearned.
  ///
  /// In en, this message translates to:
  /// **'Mark as learned'**
  String get namesMarkLearned;

  /// No description provided for @namesNoRecording.
  ///
  /// In en, this message translates to:
  /// **'The recording is not available now. Check your connection and try again.'**
  String get namesNoRecording;

  /// No description provided for @namesTafsir.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get namesTafsir;

  /// No description provided for @namesSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String namesSource(String source);

  /// No description provided for @namesInQuran.
  ///
  /// In en, this message translates to:
  /// **'In the Quran'**
  String get namesInQuran;

  /// No description provided for @namesListSource.
  ///
  /// In en, this message translates to:
  /// **'List of names: {source}'**
  String namesListSource(String source);

  /// No description provided for @namesPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get namesPrevious;

  /// No description provided for @namesFollowing.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get namesFollowing;

  /// No description provided for @soon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get soon;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'A calmer daily practice'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Read, listen and keep your rhythm in one private, focused app.'**
  String get welcomeBody;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @chooseGoal.
  ///
  /// In en, this message translates to:
  /// **'What would you like to focus on?'**
  String get chooseGoal;

  /// No description provided for @goalReading.
  ///
  /// In en, this message translates to:
  /// **'Daily reading'**
  String get goalReading;

  /// No description provided for @goalMemorization.
  ///
  /// In en, this message translates to:
  /// **'Memorization'**
  String get goalMemorization;

  /// No description provided for @goalPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer support'**
  String get goalPrayer;

  /// No description provided for @goalDua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get goalDua;

  /// No description provided for @dailyNorm.
  ///
  /// In en, this message translates to:
  /// **'Choose a comfortable daily norm'**
  String get dailyNorm;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'pages'**
  String get pages;

  /// No description provided for @ayahs.
  ///
  /// In en, this message translates to:
  /// **'ayahs'**
  String get ayahs;

  /// No description provided for @startAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Start privately'**
  String get startAsGuest;

  /// No description provided for @guestNote.
  ///
  /// In en, this message translates to:
  /// **'Your progress starts on this device. You can connect an account later.'**
  String get guestNote;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Assalamu alaikum'**
  String get greeting;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @nextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get nextPrayer;

  /// No description provided for @yourRhythm.
  ///
  /// In en, this message translates to:
  /// **'Your rhythm'**
  String get yourRhythm;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @openPlan.
  ///
  /// In en, this message translates to:
  /// **'Open plan'**
  String get openPlan;

  /// No description provided for @calmPace.
  ///
  /// In en, this message translates to:
  /// **'A calm pace'**
  String get calmPace;

  /// No description provided for @afterPrayer.
  ///
  /// In en, this message translates to:
  /// **'After prayer'**
  String get afterPrayer;

  /// No description provided for @memorization.
  ///
  /// In en, this message translates to:
  /// **'Memorization'**
  String get memorization;

  /// No description provided for @recentReciter.
  ///
  /// In en, this message translates to:
  /// **'Recent reciter'**
  String get recentReciter;

  /// No description provided for @duaOfDay.
  ///
  /// In en, this message translates to:
  /// **'Dua of the day'**
  String get duaOfDay;

  /// No description provided for @readingAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Reading as guest'**
  String get readingAsGuest;

  /// No description provided for @guestSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue on another device'**
  String get guestSyncHint;

  /// No description provided for @quranSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Madani Mushaf · Hafs'**
  String get quranSubtitle;

  /// No description provided for @alFatiha.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha'**
  String get alFatiha;

  /// No description provided for @textMode.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get textMode;

  /// No description provided for @mushafMode.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get mushafMode;

  /// No description provided for @mushafNightOn.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get mushafNightOn;

  /// No description provided for @mushafNightOff.
  ///
  /// In en, this message translates to:
  /// **'Light page'**
  String get mushafNightOff;

  /// No description provided for @readerPlainText.
  ///
  /// In en, this message translates to:
  /// **'Arabic text'**
  String get readerPlainText;

  /// No description provided for @readerSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe right for the Arabic text, left for the Mushaf'**
  String get readerSwipeHint;

  /// No description provided for @readerPlainTextPlace.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} · p. {page}'**
  String readerPlainTextPlace(String ayah, String page);

  /// No description provided for @selectedMushaf.
  ///
  /// In en, this message translates to:
  /// **'Selected Mushaf'**
  String get selectedMushaf;

  /// No description provided for @chooseMushaf.
  ///
  /// In en, this message translates to:
  /// **'Choose Mushaf'**
  String get chooseMushaf;

  /// No description provided for @mushafCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'Mushafs have not been loaded yet'**
  String get mushafCatalogEmpty;

  /// No description provided for @mushafPreviewDescription.
  ///
  /// In en, this message translates to:
  /// **'Hafs · IQRO layout · preview'**
  String get mushafPreviewDescription;

  /// No description provided for @mushafPublishedDescription.
  ///
  /// In en, this message translates to:
  /// **'Hafs · online and offline reading'**
  String get mushafPublishedDescription;

  /// No description provided for @mushafPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a page to see it up close'**
  String get mushafPickerHint;

  /// No description provided for @mushafMakePrimary.
  ///
  /// In en, this message translates to:
  /// **'Make primary'**
  String get mushafMakePrimary;

  /// No description provided for @mushafIsPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary Mushaf'**
  String get mushafIsPrimary;

  /// No description provided for @mushafTextDescription.
  ///
  /// In en, this message translates to:
  /// **'Crisp text adapted to your screen'**
  String get mushafTextDescription;

  /// No description provided for @mushafWebOnly.
  ///
  /// In en, this message translates to:
  /// **'This font is currently available in the web version only'**
  String get mushafWebOnly;

  /// No description provided for @mushafUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Temporarily unavailable from the source'**
  String get mushafUnavailable;

  /// No description provided for @mushafCachedDescription.
  ///
  /// In en, this message translates to:
  /// **'Downloaded on first open · then available offline'**
  String get mushafCachedDescription;

  /// No description provided for @mushafLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the page and official font…'**
  String get mushafLoading;

  /// No description provided for @mushafFontError.
  ///
  /// In en, this message translates to:
  /// **'The official font could not be opened. Try again while online.'**
  String get mushafFontError;

  /// No description provided for @mushafOfflineMissing.
  ///
  /// In en, this message translates to:
  /// **'This page has not been saved on this device yet. Connect to the internet and try again.'**
  String get mushafOfflineMissing;

  /// No description provided for @continueSaved.
  ///
  /// In en, this message translates to:
  /// **'Continue from saved position'**
  String get continueSaved;

  /// No description provided for @surahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get surahs;

  /// No description provided for @juz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juz;

  /// No description provided for @hizb.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get hizb;

  /// No description provided for @rubElHizb.
  ///
  /// In en, this message translates to:
  /// **'Rub al-hizb'**
  String get rubElHizb;

  /// No description provided for @rubMarkJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String rubMarkJuz(String number);

  /// No description provided for @rubMarkHizb.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}'**
  String rubMarkHizb(String number);

  /// No description provided for @rubMarkQuarter.
  ///
  /// In en, this message translates to:
  /// **'¼ Hizb {number}'**
  String rubMarkQuarter(String number);

  /// No description provided for @rubMarkHalf.
  ///
  /// In en, this message translates to:
  /// **'½ Hizb {number}'**
  String rubMarkHalf(String number);

  /// No description provided for @rubMarkThreeQuarters.
  ///
  /// In en, this message translates to:
  /// **'¾ Hizb {number}'**
  String rubMarkThreeQuarters(String number);

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @surah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get surah;

  /// No description provided for @ayah.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get ayah;

  /// No description provided for @quickJump.
  ///
  /// In en, this message translates to:
  /// **'Quick jump'**
  String get quickJump;

  /// No description provided for @navigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigation;

  /// No description provided for @meccan.
  ///
  /// In en, this message translates to:
  /// **'Meccan'**
  String get meccan;

  /// No description provided for @medinan.
  ///
  /// In en, this message translates to:
  /// **'Medinan'**
  String get medinan;

  /// No description provided for @noQuranData.
  ///
  /// In en, this message translates to:
  /// **'Quran catalog is unavailable'**
  String get noQuranData;

  /// No description provided for @quranTextNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'The Quran text is not downloaded yet'**
  String get quranTextNotDownloaded;

  /// No description provided for @quranTextDownloadsItself.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet: the text downloads by itself, and every surah then opens offline.'**
  String get quranTextDownloadsItself;

  /// No description provided for @offlineUsingCache.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing saved content'**
  String get offlineUsingCache;

  /// No description provided for @readerSettings.
  ///
  /// In en, this message translates to:
  /// **'Reading settings'**
  String get readerSettings;

  /// No description provided for @textAppearance.
  ///
  /// In en, this message translates to:
  /// **'Text appearance'**
  String get textAppearance;

  /// No description provided for @arabicTextSize.
  ///
  /// In en, this message translates to:
  /// **'Arabic text size'**
  String get arabicTextSize;

  /// No description provided for @lineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get lineSpacing;

  /// No description provided for @ayahSpacing.
  ///
  /// In en, this message translates to:
  /// **'Spacing between ayahs'**
  String get ayahSpacing;

  /// No description provided for @focusMode.
  ///
  /// In en, this message translates to:
  /// **'Focus mode'**
  String get focusMode;

  /// No description provided for @focusModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Hide the top bar and secondary hints'**
  String get focusModeDescription;

  /// No description provided for @exitFocusMode.
  ///
  /// In en, this message translates to:
  /// **'Exit focus mode'**
  String get exitFocusMode;

  /// No description provided for @translation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translation;

  /// No description provided for @tafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsir;

  /// No description provided for @loadOnDemand.
  ///
  /// In en, this message translates to:
  /// **'Load on demand'**
  String get loadOnDemand;

  /// No description provided for @translationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No approved translation is connected for this locale yet.'**
  String get translationUnavailable;

  /// No description provided for @tafsirUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Tafsir is available only after an approved edition is selected.'**
  String get tafsirUnavailable;

  /// No description provided for @tafsirShowAll.
  ///
  /// In en, this message translates to:
  /// **'Read in full'**
  String get tafsirShowAll;

  /// No description provided for @tafsirCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get tafsirCollapse;

  /// No description provided for @tafsirRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tafsir of ayahs {from}–{to}'**
  String tafsirRangeTitle(int from, int to);

  /// No description provided for @tafsirSharedNote.
  ///
  /// In en, this message translates to:
  /// **'Tafsir of ayahs {from}–{to} — see ayah {ayah}'**
  String tafsirSharedNote(int from, int to, int ayah);

  /// No description provided for @bookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get bookmarkAdded;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @tapForControls.
  ///
  /// In en, this message translates to:
  /// **'Tap for player and controls'**
  String get tapForControls;

  /// No description provided for @zoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoom;

  /// No description provided for @listenPage.
  ///
  /// In en, this message translates to:
  /// **'Listen to this page'**
  String get listenPage;

  /// No description provided for @audioTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen to the Quran'**
  String get audioTitle;

  /// No description provided for @chooseReciter.
  ///
  /// In en, this message translates to:
  /// **'Choose reciter'**
  String get chooseReciter;

  /// No description provided for @allReciters.
  ///
  /// In en, this message translates to:
  /// **'All reciters'**
  String get allReciters;

  /// No description provided for @recitationStyle.
  ///
  /// In en, this message translates to:
  /// **'Recitation style'**
  String get recitationStyle;

  /// No description provided for @chooseRecitationStyle.
  ///
  /// In en, this message translates to:
  /// **'Choose recitation style'**
  String get chooseRecitationStyle;

  /// No description provided for @styleMurattal.
  ///
  /// In en, this message translates to:
  /// **'Murattal'**
  String get styleMurattal;

  /// No description provided for @styleMujawwad.
  ///
  /// In en, this message translates to:
  /// **'Mujawwad'**
  String get styleMujawwad;

  /// No description provided for @styleMuallim.
  ///
  /// In en, this message translates to:
  /// **'Muallim'**
  String get styleMuallim;

  /// No description provided for @styleKidsRepeat.
  ///
  /// In en, this message translates to:
  /// **'Children\'s repeat'**
  String get styleKidsRepeat;

  /// No description provided for @refreshReciters.
  ///
  /// In en, this message translates to:
  /// **'Refresh reciter catalog'**
  String get refreshReciters;

  /// No description provided for @recitersUpdated.
  ///
  /// In en, this message translates to:
  /// **'Reciter catalog updated'**
  String get recitersUpdated;

  /// No description provided for @recitersRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh the catalog. Saved data is shown.'**
  String get recitersRefreshFailed;

  /// No description provided for @noAudio.
  ///
  /// In en, this message translates to:
  /// **'No playable audio is available'**
  String get noAudio;

  /// No description provided for @searchReciters.
  ///
  /// In en, this message translates to:
  /// **'Find a reciter'**
  String get searchReciters;

  /// No description provided for @reciterNotFound.
  ///
  /// In en, this message translates to:
  /// **'No reciter found'**
  String get reciterNotFound;

  /// No description provided for @fullReciterHint.
  ///
  /// In en, this message translates to:
  /// **'Also in the Mushaf and Memorize'**
  String get fullReciterHint;

  /// No description provided for @showAllReciters.
  ///
  /// In en, this message translates to:
  /// **'Show all: {count}'**
  String showAllReciters(int count);

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @mushafReciter.
  ///
  /// In en, this message translates to:
  /// **'Mushaf reciter'**
  String get mushafReciter;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @previousSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous surah'**
  String get previousSurah;

  /// No description provided for @nextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get nextSurah;

  /// No description provided for @previousAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get previousAyah;

  /// No description provided for @nextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get nextAyah;

  /// No description provided for @nextSurahHint.
  ///
  /// In en, this message translates to:
  /// **'Pull up or tap'**
  String get nextSurahHint;

  /// No description provided for @nextSurahRelease.
  ///
  /// In en, this message translates to:
  /// **'Let go to open surah {number}'**
  String nextSurahRelease(String number);

  /// No description provided for @quranEnd.
  ///
  /// In en, this message translates to:
  /// **'End of the Quran'**
  String get quranEnd;

  /// No description provided for @quranEndNote.
  ///
  /// In en, this message translates to:
  /// **'This is the last surah — {surah}. There is none after it.'**
  String quranEndNote(String surah);

  /// No description provided for @toSurahList.
  ///
  /// In en, this message translates to:
  /// **'To the list of surahs'**
  String get toSurahList;

  /// No description provided for @mediaBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get mediaBack10;

  /// No description provided for @mediaForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get mediaForward10;

  /// No description provided for @mediaSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed {speed}×'**
  String mediaSpeed(String speed);

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @audioQuality.
  ///
  /// In en, this message translates to:
  /// **'Audio quality'**
  String get audioQuality;

  /// No description provided for @playerBackground.
  ///
  /// In en, this message translates to:
  /// **'Player background'**
  String get playerBackground;

  /// No description provided for @qualityAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get qualityAutomatic;

  /// No description provided for @qualityEconomy.
  ///
  /// In en, this message translates to:
  /// **'Data saver'**
  String get qualityEconomy;

  /// No description provided for @qualityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get qualityStandard;

  /// No description provided for @qualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qualityHigh;

  /// No description provided for @audioBitrate.
  ///
  /// In en, this message translates to:
  /// **'{bitrate} kbps'**
  String audioBitrate(int bitrate);

  /// No description provided for @range.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get range;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @repeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get repeatOff;

  /// No description provided for @repeatOn.
  ///
  /// In en, this message translates to:
  /// **'Repeat on'**
  String get repeatOn;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @backgroundPlayback.
  ///
  /// In en, this message translates to:
  /// **'Background and lock-screen controls'**
  String get backgroundPlayback;

  /// No description provided for @dailyPlan.
  ///
  /// In en, this message translates to:
  /// **'Daily plan'**
  String get dailyPlan;

  /// No description provided for @dailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get dailyGoal;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @manualEntry.
  ///
  /// In en, this message translates to:
  /// **'Add reading'**
  String get manualEntry;

  /// No description provided for @addPages.
  ///
  /// In en, this message translates to:
  /// **'Add pages'**
  String get addPages;

  /// No description provided for @afterPrayerPlan.
  ///
  /// In en, this message translates to:
  /// **'After-prayer plan'**
  String get afterPrayerPlan;

  /// No description provided for @prayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayer;

  /// No description provided for @calculationMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get calculationMethod;

  /// No description provided for @prayerMethodSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Usual method for this place: “{recommended}”. Yours is “{current}”.'**
  String prayerMethodSuggestion(String recommended, String current);

  /// No description provided for @prayerMethodSuggestionAccept.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get prayerMethodSuggestionAccept;

  /// No description provided for @prayerMethodSuggestionKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get prayerMethodSuggestionKeep;

  /// No description provided for @prayerMethodAuto.
  ///
  /// In en, this message translates to:
  /// **'The usual method for the country of your place. You can pick another — it will be kept.'**
  String get prayerMethodAuto;

  /// No description provided for @prayerMethodRecommended.
  ///
  /// In en, this message translates to:
  /// **'{name} · recommended here'**
  String prayerMethodRecommended(String name);

  /// No description provided for @prayerCalculationSettings.
  ///
  /// In en, this message translates to:
  /// **'Prayer calculation settings'**
  String get prayerCalculationSettings;

  /// No description provided for @prayerSettingsDefault.
  ///
  /// In en, this message translates to:
  /// **'Standard Asr · no manual adjustments'**
  String get prayerSettingsDefault;

  /// No description provided for @prayerAdjustedTimes.
  ///
  /// In en, this message translates to:
  /// **'times adjusted'**
  String get prayerAdjustedTimes;

  /// No description provided for @savedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get savedOnDevice;

  /// No description provided for @prayerSettingsSyncPending.
  ///
  /// In en, this message translates to:
  /// **'The settings work offline and will sync with your account when the network returns.'**
  String get prayerSettingsSyncPending;

  /// No description provided for @asrCalculation.
  ///
  /// In en, this message translates to:
  /// **'Asr calculation'**
  String get asrCalculation;

  /// No description provided for @asrStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get asrStandard;

  /// No description provided for @asrHanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get asrHanafi;

  /// No description provided for @asrStandardHint.
  ///
  /// In en, this message translates to:
  /// **'Shadow factor 1, used by the Shafi\'i, Maliki and Hanbali schools.'**
  String get asrStandardHint;

  /// No description provided for @asrHanafiHint.
  ///
  /// In en, this message translates to:
  /// **'Shadow factor 2, used by the Hanafi school.'**
  String get asrHanafiHint;

  /// No description provided for @manualPrayerAdjustments.
  ///
  /// In en, this message translates to:
  /// **'Manual time adjustments'**
  String get manualPrayerAdjustments;

  /// No description provided for @manualPrayerAdjustmentsHint.
  ///
  /// In en, this message translates to:
  /// **'Add or subtract minutes only when your trusted local timetable requires it.'**
  String get manualPrayerAdjustmentsHint;

  /// No description provided for @advancedCalculationRules.
  ///
  /// In en, this message translates to:
  /// **'Advanced rules'**
  String get advancedCalculationRules;

  /// No description provided for @highLatitudeRule.
  ///
  /// In en, this message translates to:
  /// **'High-latitude rule'**
  String get highLatitudeRule;

  /// No description provided for @polarResolution.
  ///
  /// In en, this message translates to:
  /// **'Polar-circle handling'**
  String get polarResolution;

  /// No description provided for @middleOfNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of the night'**
  String get middleOfNight;

  /// No description provided for @seventhOfNight.
  ///
  /// In en, this message translates to:
  /// **'Seventh of the night'**
  String get seventhOfNight;

  /// No description provided for @twilightAngle.
  ///
  /// In en, this message translates to:
  /// **'Twilight angle'**
  String get twilightAngle;

  /// No description provided for @noPolarSubstitution.
  ///
  /// In en, this message translates to:
  /// **'No substitution'**
  String get noPolarSubstitution;

  /// No description provided for @nearestLatitude.
  ///
  /// In en, this message translates to:
  /// **'Nearest latitude'**
  String get nearestLatitude;

  /// No description provided for @nearestDay.
  ///
  /// In en, this message translates to:
  /// **'Nearest day'**
  String get nearestDay;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @locationNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Location not selected'**
  String get locationNotSelected;

  /// No description provided for @cityFallbackHint.
  ///
  /// In en, this message translates to:
  /// **'Use device location or choose a city'**
  String get cityFallbackHint;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get chooseCity;

  /// No description provided for @chooseCityInstead.
  ///
  /// In en, this message translates to:
  /// **'Choose a city instead'**
  String get chooseCityInstead;

  /// No description provided for @cityFallbackDescription.
  ///
  /// In en, this message translates to:
  /// **'A city is a private on-device fallback when precise location is unavailable.'**
  String get cityFallbackDescription;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'Search city'**
  String get searchCity;

  /// No description provided for @cityNotFound.
  ///
  /// In en, this message translates to:
  /// **'No matching city'**
  String get cityNotFound;

  /// No description provided for @qibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qibla;

  /// No description provided for @qiblaDirection.
  ///
  /// In en, this message translates to:
  /// **'Qibla direction'**
  String get qiblaDirection;

  /// No description provided for @fromGeographicNorth.
  ///
  /// In en, this message translates to:
  /// **'from geographic north'**
  String get fromGeographicNorth;

  /// No description provided for @qiblaNorthHint.
  ///
  /// In en, this message translates to:
  /// **'This is a geographic bearing, not a live compass. Align the top of the phone with north before following the arrow.'**
  String get qiblaNorthHint;

  /// No description provided for @qiblaNorth.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get qiblaNorth;

  /// No description provided for @qiblaLiveHint.
  ///
  /// In en, this message translates to:
  /// **'Device compass is on: hold the phone flat — the arrow shows the Qibla relative to its top.'**
  String get qiblaLiveHint;

  /// No description provided for @qiblaFacing.
  ///
  /// In en, this message translates to:
  /// **'You are facing the Qibla'**
  String get qiblaFacing;

  /// No description provided for @qiblaCalibrationNeeded.
  ///
  /// In en, this message translates to:
  /// **'The compass needs calibration'**
  String get qiblaCalibrationNeeded;

  /// No description provided for @qiblaCalibrationHint.
  ///
  /// In en, this message translates to:
  /// **'Move the phone through the air in a figure eight a few times, away from metal and magnets, including magnetic cases.'**
  String get qiblaCalibrationHint;

  /// No description provided for @qiblaCompassUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The compass is not available on this device.'**
  String get qiblaCompassUnavailable;

  /// No description provided for @prayerCalendar.
  ///
  /// In en, this message translates to:
  /// **'Monthly prayer calendar'**
  String get prayerCalendar;

  /// No description provided for @prayerCalendarHint.
  ///
  /// In en, this message translates to:
  /// **'All daily times for the selected month, available offline'**
  String get prayerCalendarHint;

  /// No description provided for @prayerCalendarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not calculate this month'**
  String get prayerCalendarUnavailable;

  /// No description provided for @prayerCalendarNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose a location on the prayer screen first'**
  String get prayerCalendarNeedsLocation;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @prayerWidget.
  ///
  /// In en, this message translates to:
  /// **'Prayer times widget'**
  String get prayerWidget;

  /// No description provided for @prayerWidgetHint.
  ///
  /// In en, this message translates to:
  /// **'The current prayer, the time left until the next one and the day\'s times on your home screen, even offline'**
  String get prayerWidgetHint;

  /// No description provided for @homeWidgets.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get homeWidgets;

  /// No description provided for @planWidget.
  ///
  /// In en, this message translates to:
  /// **'Reading plan widget'**
  String get planWidget;

  /// No description provided for @planWidgetHint.
  ///
  /// In en, this message translates to:
  /// **'Daily goal, the palm and reading after prayers'**
  String get planWidgetHint;

  /// No description provided for @planWidgetEmpty.
  ///
  /// In en, this message translates to:
  /// **'Open your plan in IQRO to see today’s goal here'**
  String get planWidgetEmpty;

  /// No description provided for @addPrayerWidget.
  ///
  /// In en, this message translates to:
  /// **'Add widget'**
  String get addPrayerWidget;

  /// No description provided for @homeWidgetAlreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'Widget already added. Its data has been updated.'**
  String get homeWidgetAlreadyAdded;

  /// No description provided for @prayerWidgetPinRequested.
  ///
  /// In en, this message translates to:
  /// **'Choose where to place the IQRO widget on your home screen'**
  String get prayerWidgetPinRequested;

  /// No description provided for @prayerWidgetManualAndroid.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an empty area of the home screen, open Widgets, and choose IQRO.'**
  String get prayerWidgetManualAndroid;

  /// No description provided for @prayerWidgetManualIos.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an empty area of the Home Screen, then tap Edit → Add Widget (on iOS 17 and earlier, tap +). Find IQRO and add the widget.'**
  String get prayerWidgetManualIos;

  /// No description provided for @prayerWidgetNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose a location and calculate prayer times first'**
  String get prayerWidgetNeedsLocation;

  /// No description provided for @prayerLocationPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Coordinates are sent to the IQRO server only to calculate prayer times: the server does not store them, and they never go into usage statistics.'**
  String get prayerLocationPrivacy;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access is off. You can enable it in the device settings.'**
  String get locationDenied;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off'**
  String get locationServicesDisabled;

  /// No description provided for @locationServicesDisabledBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on location services, then return to IQRO to calculate prayer times automatically.'**
  String get locationServicesDisabledBody;

  /// No description provided for @locationPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Location access is required'**
  String get locationPermissionRequired;

  /// No description provided for @locationPermissionRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'Allow access once to calculate prayer times. The IQRO server does not store your coordinates.'**
  String get locationPermissionRequiredBody;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location could not be determined'**
  String get locationUnavailable;

  /// No description provided for @prayerCalculationFailed.
  ///
  /// In en, this message translates to:
  /// **'Prayer times could not be calculated. Check the calculation method and try again.'**
  String get prayerCalculationFailed;

  /// No description provided for @prayerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are not calculated yet'**
  String get prayerUnavailable;

  /// No description provided for @fajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get fajr;

  /// No description provided for @dhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get dhuhr;

  /// No description provided for @asr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asr;

  /// No description provided for @maghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get maghrib;

  /// No description provided for @isha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get isha;

  /// No description provided for @memorizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Memorization practice'**
  String get memorizationTitle;

  /// No description provided for @memorizationCreatePlan.
  ///
  /// In en, this message translates to:
  /// **'Create a memorization plan'**
  String get memorizationCreatePlan;

  /// No description provided for @memorizationEditPlan.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get memorizationEditPlan;

  /// No description provided for @memorizationPlanDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah, ayah range, daily target, pause, and recitation. The plan syncs with your account.'**
  String get memorizationPlanDescription;

  /// No description provided for @memorizationDailyRepetitions.
  ///
  /// In en, this message translates to:
  /// **'Repetitions per day'**
  String get memorizationDailyRepetitions;

  /// No description provided for @memorizationPauseSeconds.
  ///
  /// In en, this message translates to:
  /// **'Pause between repetitions, sec.'**
  String get memorizationPauseSeconds;

  /// No description provided for @memorizationReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter for practice'**
  String get memorizationReciter;

  /// No description provided for @memorizationWithoutAudio.
  ///
  /// In en, this message translates to:
  /// **'Without audio'**
  String get memorizationWithoutAudio;

  /// No description provided for @memorizationSavePlan.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get memorizationSavePlan;

  /// No description provided for @memorizationPlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Memorization plan saved'**
  String get memorizationPlanSaved;

  /// No description provided for @memorizationRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the start and end of the ayah range'**
  String get memorizationRangeInvalid;

  /// No description provided for @memorizationTodayCompleted.
  ///
  /// In en, this message translates to:
  /// **'Today\'s target is complete'**
  String get memorizationTodayCompleted;

  /// No description provided for @memorizationRemaining.
  ///
  /// In en, this message translates to:
  /// **'Repetitions remaining'**
  String get memorizationRemaining;

  /// No description provided for @repetitionTarget.
  ///
  /// In en, this message translates to:
  /// **'Repetitions'**
  String get repetitionTarget;

  /// No description provided for @again.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get again;

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// No description provided for @resetToday.
  ///
  /// In en, this message translates to:
  /// **'Reset today'**
  String get resetToday;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear only today\'s repetition result?'**
  String get resetConfirm;

  /// No description provided for @dua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get dua;

  /// No description provided for @duaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Duas and adhkar from traceable sources'**
  String get duaSubtitle;

  /// No description provided for @duaFavoritesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved duas'**
  String get duaFavoritesSubtitle;

  /// No description provided for @duaDisplayOptions.
  ///
  /// In en, this message translates to:
  /// **'What to show'**
  String get duaDisplayOptions;

  /// No description provided for @duaShowTransliteration.
  ///
  /// In en, this message translates to:
  /// **'Transliteration'**
  String get duaShowTransliteration;

  /// No description provided for @duaShowTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get duaShowTranslation;

  /// No description provided for @duaReferenceHisn.
  ///
  /// In en, this message translates to:
  /// **'Hisn al-Muslim, No. {number}'**
  String duaReferenceHisn(int number);

  /// No description provided for @duaReferenceQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran {reference}'**
  String duaReferenceQuran(String reference);

  /// No description provided for @duaReferenceEntry.
  ///
  /// In en, this message translates to:
  /// **'{source}, No. {number}'**
  String duaReferenceEntry(String source, int number);

  /// No description provided for @duaChapterNumber.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String duaChapterNumber(int number);

  /// No description provided for @duaCounterRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String duaCounterRemaining(int count);

  /// No description provided for @duaAudioFailed.
  ///
  /// In en, this message translates to:
  /// **'The audio could not be played'**
  String get duaAudioFailed;

  /// No description provided for @duaCount.
  ///
  /// In en, this message translates to:
  /// **'{count} duas'**
  String duaCount(int count);

  /// No description provided for @noDuaCategories.
  ///
  /// In en, this message translates to:
  /// **'No dua categories are available yet'**
  String get noDuaCategories;

  /// No description provided for @noDuaFound.
  ///
  /// In en, this message translates to:
  /// **'No matching dua found'**
  String get noDuaFound;

  /// No description provided for @duaSearchMinCharacters.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters to search'**
  String get duaSearchMinCharacters;

  /// No description provided for @duaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This dua is unavailable'**
  String get duaUnavailable;

  /// No description provided for @cachedDuaWarning.
  ///
  /// In en, this message translates to:
  /// **'A saved copy is shown. Audio becomes available after the current version is verified.'**
  String get cachedDuaWarning;

  /// No description provided for @duaAudio.
  ///
  /// In en, this message translates to:
  /// **'Dua audio'**
  String get duaAudio;

  /// No description provided for @duaAudioStreaming.
  ///
  /// In en, this message translates to:
  /// **'An internet connection is required to listen'**
  String get duaAudioStreaming;

  /// No description provided for @duaPractice.
  ///
  /// In en, this message translates to:
  /// **'Repetition practice'**
  String get duaPractice;

  /// No description provided for @duaPracticeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap after each reading. This counter stays on this screen only.'**
  String get duaPracticeHint;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @sourceAndVerification.
  ///
  /// In en, this message translates to:
  /// **'Source and verification'**
  String get sourceAndVerification;

  /// No description provided for @sourceDeclared.
  ///
  /// In en, this message translates to:
  /// **'Source provided'**
  String get sourceDeclared;

  /// No description provided for @sourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Source details unavailable'**
  String get sourceUnavailable;

  /// No description provided for @editoriallyVerified.
  ///
  /// In en, this message translates to:
  /// **'Editorially verified'**
  String get editoriallyVerified;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyText;

  /// No description provided for @textCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get textCopied;

  /// No description provided for @shareDua.
  ///
  /// In en, this message translates to:
  /// **'Share dua'**
  String get shareDua;

  /// No description provided for @shareReadInIqro.
  ///
  /// In en, this message translates to:
  /// **'Read in IQRO'**
  String get shareReadInIqro;

  /// No description provided for @duaReader.
  ///
  /// In en, this message translates to:
  /// **'Reader'**
  String get duaReader;

  /// No description provided for @practiceStage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get practiceStage;

  /// No description provided for @markRepetition.
  ///
  /// In en, this message translates to:
  /// **'Count repetition'**
  String get markRepetition;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @translator.
  ///
  /// In en, this message translates to:
  /// **'Translator'**
  String get translator;

  /// No description provided for @reviewer.
  ///
  /// In en, this message translates to:
  /// **'Reviewer'**
  String get reviewer;

  /// No description provided for @sourceVersion.
  ///
  /// In en, this message translates to:
  /// **'Source version'**
  String get sourceVersion;

  /// No description provided for @sourceReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get sourceReference;

  /// No description provided for @grade.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get grade;

  /// No description provided for @rights.
  ///
  /// In en, this message translates to:
  /// **'Usage terms'**
  String get rights;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @emptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'Save an ayah or dua to find it here.'**
  String get emptyFavorites;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @personalProfile.
  ///
  /// In en, this message translates to:
  /// **'Personal profile'**
  String get personalProfile;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Check the email format.'**
  String get invalidEmail;

  /// No description provided for @verificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get verificationCode;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @googleContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get googleContinue;

  /// No description provided for @googleOrEmail.
  ///
  /// In en, this message translates to:
  /// **'or with an email code'**
  String get googleOrEmail;

  /// No description provided for @googleSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String googleSignedInAs(String email);

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @accountSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get accountSwitch;

  /// No description provided for @accountSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Sign out and choose another Google account or email'**
  String get accountSwitchHint;

  /// No description provided for @accountSwitchHintEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign out and sign in with another email'**
  String get accountSwitchHintEmail;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// No description provided for @currentDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get currentDevice;

  /// No description provided for @noDevices.
  ///
  /// In en, this message translates to:
  /// **'No devices found.'**
  String get noDevices;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Feedback and religious audit'**
  String get feedbackTitle;

  /// No description provided for @feedbackAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Report an issue with text, audio, prayer times or the app.'**
  String get feedbackAccountHint;

  /// No description provided for @feedbackSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to send a request'**
  String get feedbackSignInRequired;

  /// No description provided for @ayahTimingsMissing.
  ///
  /// In en, this message translates to:
  /// **'no ayah timings'**
  String get ayahTimingsMissing;

  /// Shown when ayah playback falls back to the whole surah because the reciter has no ayah timings there.
  ///
  /// In en, this message translates to:
  /// **'This reciter has no ayah timings in this surah, so the whole surah plays.'**
  String get surahPlaysWhole;

  /// Shown when the memorization reciter has no ayah timings in the plan's surah.
  ///
  /// In en, this message translates to:
  /// **'This reciter has no ayah timings in this surah. Choose another reciter to memorize it.'**
  String get memorizationSurahUntimed;

  /// No description provided for @feedbackDescription.
  ///
  /// In en, this message translates to:
  /// **'Report inaccuracies in text, timings, or prayer calculations to the religious editorial team.'**
  String get feedbackDescription;

  /// No description provided for @feedbackCreate.
  ///
  /// In en, this message translates to:
  /// **'Create request'**
  String get feedbackCreate;

  /// No description provided for @feedbackCategory.
  ///
  /// In en, this message translates to:
  /// **'Request category'**
  String get feedbackCategory;

  /// No description provided for @feedbackSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get feedbackSubject;

  /// No description provided for @feedbackSubjectPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Brief description'**
  String get feedbackSubjectPlaceholder;

  /// No description provided for @feedbackMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get feedbackMessage;

  /// No description provided for @feedbackMessagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Detailed description of the question or issue…'**
  String get feedbackMessagePlaceholder;

  /// No description provided for @feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get feedbackSend;

  /// No description provided for @feedbackNone.
  ///
  /// In en, this message translates to:
  /// **'No active requests.'**
  String get feedbackNone;

  /// No description provided for @feedbackTicket.
  ///
  /// In en, this message translates to:
  /// **'Request {id}'**
  String feedbackTicket(String id);

  /// No description provided for @feedbackTeam.
  ///
  /// In en, this message translates to:
  /// **'Team: {team}'**
  String feedbackTeam(String team);

  /// No description provided for @feedbackNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get feedbackNoMessages;

  /// No description provided for @feedbackAddMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a message'**
  String get feedbackAddMessage;

  /// No description provided for @feedbackReplyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your reply to editorial or support'**
  String get feedbackReplyPlaceholder;

  /// No description provided for @feedbackSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get feedbackSendMessage;

  /// No description provided for @feedbackReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get feedbackReopen;

  /// No description provided for @feedbackCloseTicket.
  ///
  /// In en, this message translates to:
  /// **'Close request'**
  String get feedbackCloseTicket;

  /// No description provided for @feedbackCloseConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Close this request? You can reopen it later.'**
  String get feedbackCloseConfirmation;

  /// No description provided for @feedbackNoFurtherActions.
  ///
  /// In en, this message translates to:
  /// **'No more messages can be sent for this request.'**
  String get feedbackNoFurtherActions;

  /// No description provided for @feedbackRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Enter a subject and message.'**
  String get feedbackRequiredFields;

  /// No description provided for @feedbackRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Try again later.'**
  String get feedbackRateLimited;

  /// No description provided for @feedbackActionError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete this request action. Try again later.'**
  String get feedbackActionError;

  /// No description provided for @feedbackCategoryReligious.
  ///
  /// In en, this message translates to:
  /// **'Religious content'**
  String get feedbackCategoryReligious;

  /// No description provided for @feedbackCategoryLayout.
  ///
  /// In en, this message translates to:
  /// **'Mushaf page or layout'**
  String get feedbackCategoryLayout;

  /// No description provided for @feedbackCategoryAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio, timing or reciter'**
  String get feedbackCategoryAudio;

  /// No description provided for @feedbackCategoryAdvertisement.
  ///
  /// In en, this message translates to:
  /// **'Advertisement'**
  String get feedbackCategoryAdvertisement;

  /// No description provided for @feedbackCategoryTechnical.
  ///
  /// In en, this message translates to:
  /// **'Technical problem'**
  String get feedbackCategoryTechnical;

  /// No description provided for @feedbackCategoryAccount.
  ///
  /// In en, this message translates to:
  /// **'Account or synchronization'**
  String get feedbackCategoryAccount;

  /// No description provided for @feedbackCategoryDonation.
  ///
  /// In en, this message translates to:
  /// **'Donation or external link'**
  String get feedbackCategoryDonation;

  /// No description provided for @feedbackCategoryAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility or localization'**
  String get feedbackCategoryAccessibility;

  /// No description provided for @feedbackCategoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'General suggestion'**
  String get feedbackCategoryGeneral;

  /// No description provided for @feedbackCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feedbackCategoryOther;

  /// No description provided for @feedbackStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get feedbackStatusNew;

  /// No description provided for @feedbackStatusTriaged.
  ///
  /// In en, this message translates to:
  /// **'Triaged'**
  String get feedbackStatusTriaged;

  /// No description provided for @feedbackStatusProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get feedbackStatusProgress;

  /// No description provided for @feedbackStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you'**
  String get feedbackStatusWaiting;

  /// No description provided for @feedbackStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get feedbackStatusResolved;

  /// No description provided for @feedbackStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get feedbackStatusRejected;

  /// No description provided for @feedbackStatusDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get feedbackStatusDuplicate;

  /// No description provided for @feedbackStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get feedbackStatusClosed;

  /// No description provided for @feedbackSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get feedbackSupport;

  /// No description provided for @feedbackYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get feedbackYou;

  /// No description provided for @feedbackSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get feedbackSystem;

  /// No description provided for @signOutConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this device?'**
  String get signOutConfirmation;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncHint.
  ///
  /// In en, this message translates to:
  /// **'Send local changes and receive updates from your other devices.'**
  String get syncHint;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @shareApp.
  ///
  /// In en, this message translates to:
  /// **'Share IQRO'**
  String get shareApp;

  /// No description provided for @shareTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite someone to IQRO'**
  String get shareTitle;

  /// No description provided for @shareBody.
  ///
  /// In en, this message translates to:
  /// **'IQRO — a Quran reading trainer: read aloud and the app checks your reading. Plus audio, prayer times, duas and courses.'**
  String get shareBody;

  /// No description provided for @shareButton.
  ///
  /// In en, this message translates to:
  /// **'Share app'**
  String get shareButton;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @referralSummary.
  ///
  /// In en, this message translates to:
  /// **'Your invitations'**
  String get referralSummary;

  /// No description provided for @invited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get invited;

  /// No description provided for @qualified.
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get qualified;

  /// No description provided for @rewardBalance.
  ///
  /// In en, this message translates to:
  /// **'Reward balance'**
  String get rewardBalance;

  /// No description provided for @referralRequiresAccount.
  ///
  /// In en, this message translates to:
  /// **'Personal referral links become available after email verification.'**
  String get referralRequiresAccount;

  /// No description provided for @remoteCopy.
  ///
  /// In en, this message translates to:
  /// **'Campaign text is managed by IQRO'**
  String get remoteCopy;

  /// No description provided for @bundledCopy.
  ///
  /// In en, this message translates to:
  /// **'Using the built-in sharing text'**
  String get bundledCopy;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach IQRO'**
  String get networkError;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Offline work is safe.'**
  String get sessionExpired;

  /// No description provided for @syncConflict.
  ///
  /// In en, this message translates to:
  /// **'Your other device has newer progress.'**
  String get syncConflict;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @offlineMushaf.
  ///
  /// In en, this message translates to:
  /// **'Offline Mushaf'**
  String get offlineMushaf;

  /// No description provided for @offlineMushafDescription.
  ///
  /// In en, this message translates to:
  /// **'Download every page and ayah map. Files are verified before activation.'**
  String get offlineMushafDescription;

  /// No description provided for @downloadForOffline.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadForOffline;

  /// No description provided for @mushafDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading Mushaf'**
  String get mushafDownloading;

  /// No description provided for @mushafAvailableOffline.
  ///
  /// In en, this message translates to:
  /// **'Available offline'**
  String get mushafAvailableOffline;

  /// No description provided for @mushafDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download stopped. You can resume from the saved point.'**
  String get mushafDownloadFailed;

  /// No description provided for @resumeDownload.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeDownload;

  /// No description provided for @offlineAudio.
  ///
  /// In en, this message translates to:
  /// **'Offline audio'**
  String get offlineAudio;

  /// No description provided for @offlineAudioDescription.
  ///
  /// In en, this message translates to:
  /// **'Download all 114 surahs for this recitation. Every file is verified before activation.'**
  String get offlineAudioDescription;

  /// No description provided for @audioDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading audio'**
  String get audioDownloading;

  /// No description provided for @audioAvailableOffline.
  ///
  /// In en, this message translates to:
  /// **'Audio available offline'**
  String get audioAvailableOffline;

  /// No description provided for @audioDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The audio download stopped. You can resume from the saved point.'**
  String get audioDownloadFailed;

  /// No description provided for @audioOfflineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This recording is not licensed for offline download.'**
  String get audioOfflineUnavailable;

  /// No description provided for @offlineStorage.
  ///
  /// In en, this message translates to:
  /// **'Offline storage'**
  String get offlineStorage;

  /// No description provided for @offlineStorageSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Downloaded Mushaf pages, audio and prayer course pictures'**
  String get offlineStorageSettingsSubtitle;

  /// No description provided for @offlineStorageUsed.
  ///
  /// In en, this message translates to:
  /// **'Used offline: {size}'**
  String offlineStorageUsed(String size);

  /// No description provided for @offlineStorageDescription.
  ///
  /// In en, this message translates to:
  /// **'Only files downloaded by the app are shown here. Nothing is removed automatically.'**
  String get offlineStorageDescription;

  /// No description provided for @offlineStorageQuota.
  ///
  /// In en, this message translates to:
  /// **'App limit: {size}'**
  String offlineStorageQuota(String size);

  /// No description provided for @offlineStorageQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'This package does not fit within the offline storage limit. Delete an unneeded package first.'**
  String get offlineStorageQuotaExceeded;

  /// No description provided for @downloadOfflineConfirmation.
  ///
  /// In en, this message translates to:
  /// **'The complete package will use about {size}. Start downloading?'**
  String downloadOfflineConfirmation(String size);

  /// No description provided for @downloadedContent.
  ///
  /// In en, this message translates to:
  /// **'Downloaded content'**
  String get downloadedContent;

  /// No description provided for @noOfflinePackages.
  ///
  /// In en, this message translates to:
  /// **'No offline packages have been downloaded yet.'**
  String get noOfflinePackages;

  /// No description provided for @noOfflinePackagesHint.
  ///
  /// In en, this message translates to:
  /// **'Download a reciter on the Audio tab or the Mushaf pages on the Quran tab to use them without internet. The prayer course pictures are downloaded inside the course. Everything you download appears here.'**
  String get noOfflinePackagesHint;

  /// No description provided for @offlineStorageGetAudio.
  ///
  /// In en, this message translates to:
  /// **'Download audio'**
  String get offlineStorageGetAudio;

  /// No description provided for @offlineStorageGetMushaf.
  ///
  /// In en, this message translates to:
  /// **'Download Mushaf'**
  String get offlineStorageGetMushaf;

  /// No description provided for @storageReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read offline storage'**
  String get storageReadFailed;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get tryAgain;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @deleteOfflinePackage.
  ///
  /// In en, this message translates to:
  /// **'Delete offline package'**
  String get deleteOfflinePackage;

  /// No description provided for @deleteOfflinePackageConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” ({size}) from this device? You will need to download it again for offline use.'**
  String deleteOfflinePackageConfirmation(String name, String size);

  /// No description provided for @deletePlayingAudioConfirmation.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is playing now. Stop the player and delete its offline package ({size}) from this device?'**
  String deletePlayingAudioConfirmation(String name, String size);

  /// No description provided for @offlinePackageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Offline package deleted'**
  String get offlinePackageDeleted;

  /// No description provided for @offlinePackageDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the offline package'**
  String get offlinePackageDeleteFailed;

  /// No description provided for @packageTotalSize.
  ///
  /// In en, this message translates to:
  /// **'full size {size}'**
  String packageTotalSize(String size);

  /// No description provided for @completeMushafPages.
  ///
  /// In en, this message translates to:
  /// **'Complete Mushaf pages'**
  String get completeMushafPages;

  /// No description provided for @offlinePreviousVersion.
  ///
  /// In en, this message translates to:
  /// **'Previous version'**
  String get offlinePreviousVersion;

  /// No description provided for @completeRecitation.
  ///
  /// In en, this message translates to:
  /// **'Complete Quran recitation'**
  String get completeRecitation;

  /// No description provided for @downloadInProgress.
  ///
  /// In en, this message translates to:
  /// **'Download in progress'**
  String get downloadInProgress;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download interrupted'**
  String get downloadFailed;

  /// No description provided for @notReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready'**
  String get notReady;

  /// No description provided for @availableOffline.
  ///
  /// In en, this message translates to:
  /// **'Available offline'**
  String get availableOffline;

  /// No description provided for @moreTools.
  ///
  /// In en, this message translates to:
  /// **'Practice and tools'**
  String get moreTools;

  /// No description provided for @books.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get books;

  /// No description provided for @quizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get quizzes;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get analyticsTitle;

  /// No description provided for @analyticsCardText.
  ///
  /// In en, this message translates to:
  /// **'With your consent we count app usage with Google Analytics to learn which sections help. Without consent the app works the same.'**
  String get analyticsCardText;

  /// No description provided for @analyticsPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get analyticsPolicy;

  /// No description provided for @analyticsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get analyticsAccept;

  /// No description provided for @analyticsDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get analyticsDecline;

  /// No description provided for @analyticsStateGranted.
  ///
  /// In en, this message translates to:
  /// **'You allowed statistics: Google Analytics is on for this device.'**
  String get analyticsStateGranted;

  /// No description provided for @analyticsStateDenied.
  ///
  /// In en, this message translates to:
  /// **'You declined statistics: Google Analytics is off on this device.'**
  String get analyticsStateDenied;

  /// No description provided for @analyticsStateUnset.
  ///
  /// In en, this message translates to:
  /// **'You have not chosen yet. Until you do, Google Analytics stays off.'**
  String get analyticsStateUnset;

  /// No description provided for @analyticsReminderText.
  ///
  /// In en, this message translates to:
  /// **'You have been using IQRO for a month. Allow usage statistics with Google Analytics — it helps us improve the app. Without it the app works the same.'**
  String get analyticsReminderText;

  /// No description provided for @analyticsReminderAccept.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get analyticsReminderAccept;

  /// No description provided for @analyticsReminderDecline.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get analyticsReminderDecline;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer and adhan'**
  String get remindersSubtitle;

  /// No description provided for @notificationAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get notificationAccess;

  /// No description provided for @notificationAccessBody.
  ///
  /// In en, this message translates to:
  /// **'IQRO will remind you at the selected time, even when the app is closed.'**
  String get notificationAccessBody;

  /// No description provided for @notificationsForReminders.
  ///
  /// In en, this message translates to:
  /// **'Notifications for reminders'**
  String get notificationsForReminders;

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get notificationsOff;

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allowNotifications;

  /// No description provided for @notificationDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are disabled in device settings.'**
  String get notificationDenied;

  /// No description provided for @approximateDelivery.
  ///
  /// In en, this message translates to:
  /// **'The system may deliver reminders with a small delay to save battery.'**
  String get approximateDelivery;

  /// No description provided for @prayerReminders.
  ///
  /// In en, this message translates to:
  /// **'Prayer reminders'**
  String get prayerReminders;

  /// No description provided for @adhan.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get adhan;

  /// No description provided for @adhanMakkah.
  ///
  /// In en, this message translates to:
  /// **'Makkah'**
  String get adhanMakkah;

  /// No description provided for @adhanMadinah.
  ///
  /// In en, this message translates to:
  /// **'Madinah'**
  String get adhanMadinah;

  /// No description provided for @adhanSystemSound.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get adhanSystemSound;

  /// No description provided for @adhanHint.
  ///
  /// In en, this message translates to:
  /// **'A short adhan at the prayer time. Your phone’s sound needs to be on.'**
  String get adhanHint;

  /// No description provided for @prayerReminderSetup.
  ///
  /// In en, this message translates to:
  /// **'First choose a calculation method and set your location in Prayer times.'**
  String get prayerReminderSetup;

  /// No description provided for @quranReviewReminders.
  ///
  /// In en, this message translates to:
  /// **'Quran review'**
  String get quranReviewReminders;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No review reminders yet.'**
  String get noReminders;

  /// No description provided for @reviewReminder.
  ///
  /// In en, this message translates to:
  /// **'Verse review'**
  String get reviewReminder;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTime;

  /// No description provided for @reminderDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get reminderDays;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @signal.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get signal;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @silent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get silent;

  /// No description provided for @timezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get timezone;

  /// No description provided for @deviceTimezone.
  ///
  /// In en, this message translates to:
  /// **'Use device time zone'**
  String get deviceTimezone;

  /// No description provided for @fixedTimezone.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get fixedTimezone;

  /// No description provided for @timezoneName.
  ///
  /// In en, this message translates to:
  /// **'IANA time zone'**
  String get timezoneName;

  /// No description provided for @startAyah.
  ///
  /// In en, this message translates to:
  /// **'First verse'**
  String get startAyah;

  /// No description provided for @endAyah.
  ///
  /// In en, this message translates to:
  /// **'Last verse'**
  String get endAyah;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteReminderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this reminder?'**
  String get deleteReminderConfirm;

  /// No description provided for @reminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved'**
  String get reminderSaved;

  /// No description provided for @mondayShort.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get mondayShort;

  /// No description provided for @tuesdayShort.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tuesdayShort;

  /// No description provided for @wednesdayShort.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wednesdayShort;

  /// No description provided for @thursdayShort.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thursdayShort;

  /// No description provided for @fridayShort.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get fridayShort;

  /// No description provided for @saturdayShort.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get saturdayShort;

  /// No description provided for @sundayShort.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sundayShort;

  /// No description provided for @readerHaptics.
  ///
  /// In en, this message translates to:
  /// **'Page-turn vibration'**
  String get readerHaptics;

  /// No description provided for @readerHapticsHint.
  ///
  /// In en, this message translates to:
  /// **'A short pulse when the Mushaf page changes. Android touch feedback must also be enabled.'**
  String get readerHapticsHint;

  /// No description provided for @readerHapticsHintIos.
  ///
  /// In en, this message translates to:
  /// **'A short pulse when the Mushaf page changes.'**
  String get readerHapticsHintIos;

  /// No description provided for @mushafPageCaching.
  ///
  /// In en, this message translates to:
  /// **'Pages load as you read. Opened pages and their fonts are saved on this device and remain available offline.'**
  String get mushafPageCaching;

  /// No description provided for @planCreditedToday.
  ///
  /// In en, this message translates to:
  /// **'Credited today'**
  String get planCreditedToday;

  /// No description provided for @planGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get planGoalLabel;

  /// No description provided for @planEditGoal.
  ///
  /// In en, this message translates to:
  /// **'Change target'**
  String get planEditGoal;

  /// No description provided for @planGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Daily target reached'**
  String get planGoalReached;

  /// No description provided for @planRemainingAmount.
  ///
  /// In en, this message translates to:
  /// **'Left to reach your target: {amount}'**
  String planRemainingAmount(String amount);

  /// No description provided for @planGoalAmount.
  ///
  /// In en, this message translates to:
  /// **'Target: {amount}'**
  String planGoalAmount(String amount);

  /// No description provided for @planCreditedAmount.
  ///
  /// In en, this message translates to:
  /// **'Credited: {amount}'**
  String planCreditedAmount(String amount);

  /// No description provided for @planManualEntry.
  ///
  /// In en, this message translates to:
  /// **'Add reading manually'**
  String get planManualEntry;

  /// No description provided for @planManualHelp.
  ///
  /// In en, this message translates to:
  /// **'Add reading that has not already been counted. This increases today’s progress; it does not change your target.'**
  String get planManualHelp;

  /// No description provided for @planHowCounted.
  ///
  /// In en, this message translates to:
  /// **'How progress is counted'**
  String get planHowCounted;

  /// No description provided for @planPagesHelp.
  ///
  /// In en, this message translates to:
  /// **'Turning to the next page in the reader adds a page automatically. Manual entries also count. Turning pages does not confirm that you have read them.'**
  String get planPagesHelp;

  /// No description provided for @planMinutesHelp.
  ///
  /// In en, this message translates to:
  /// **'Active time in the reader is counted automatically. Minutes added manually also count.'**
  String get planMinutesHelp;

  /// No description provided for @planAyahsHelp.
  ///
  /// In en, this message translates to:
  /// **'Sequential progress through ayahs in the reader is counted automatically. Ayahs added manually also count.'**
  String get planAyahsHelp;

  /// No description provided for @planDailyHelp.
  ///
  /// In en, this message translates to:
  /// **'Progress is counted separately for each day. Changing your target does not reset it; previous days stay in your history.'**
  String get planDailyHelp;

  /// No description provided for @planResetHelp.
  ///
  /// In en, this message translates to:
  /// **'Use − to undo pages marked after prayer. This screen cannot reset all of today’s progress.'**
  String get planResetHelp;

  /// No description provided for @planPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'After-prayer reading'**
  String get planPrayerTitle;

  /// No description provided for @planPrayerSummary.
  ///
  /// In en, this message translates to:
  /// **'Your daily goal is split between the five prayers. It starts again by itself every new day — just mark what you read.'**
  String get planPrayerSummary;

  /// No description provided for @planEditPrayer.
  ///
  /// In en, this message translates to:
  /// **'Edit today’s entries'**
  String get planEditPrayer;

  /// No description provided for @planPrayerInstructions.
  ///
  /// In en, this message translates to:
  /// **'Your daily goal is split between the five prayers and carries over to each new day by itself — nothing to enter again. When you have read, tap “Mark”. Adjust the exact amount with + and −. Reading continues from where you stopped.'**
  String get planPrayerInstructions;

  /// No description provided for @planPrayerPortion.
  ///
  /// In en, this message translates to:
  /// **'Portion: {amount}'**
  String planPrayerPortion(String amount);

  /// No description provided for @planPrayerMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get planPrayerMark;

  /// No description provided for @planRemovePage.
  ///
  /// In en, this message translates to:
  /// **'Remove one page: {prayer}'**
  String planRemovePage(String prayer);

  /// No description provided for @planAddPage.
  ///
  /// In en, this message translates to:
  /// **'Add one page: {prayer}'**
  String planAddPage(String prayer);

  /// No description provided for @planUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The plan could not be updated. Saved progress is shown; changes will be available after a successful refresh.'**
  String get planUnavailable;

  /// No description provided for @planGoalHint.
  ///
  /// In en, this message translates to:
  /// **'Choose your daily target in minutes, pages or ayahs. This sets a target; it does not record completed reading.'**
  String get planGoalHint;

  /// No description provided for @planBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak: {streak}'**
  String planBestStreak(String streak);

  /// No description provided for @planActiveTime.
  ///
  /// In en, this message translates to:
  /// **'Active reading: {amount}'**
  String planActiveTime(String amount);

  /// No description provided for @planPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} page} other{{count} pages}}'**
  String planPages(num count);

  /// No description provided for @planMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} minute} other{{count} minutes}}'**
  String planMinutes(num count);

  /// No description provided for @planAyahs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} ayah} other{{count} ayahs}}'**
  String planAyahs(num count);

  /// No description provided for @planStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day in a row} other{{count} days in a row}}'**
  String planStreak(num count);

  /// No description provided for @palmTitle.
  ///
  /// In en, this message translates to:
  /// **'Your date palm'**
  String get palmTitle;

  /// No description provided for @palmStageSeed.
  ///
  /// In en, this message translates to:
  /// **'Date seed'**
  String get palmStageSeed;

  /// No description provided for @palmStageSprout.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get palmStageSprout;

  /// No description provided for @palmStageSeedling.
  ///
  /// In en, this message translates to:
  /// **'Seedling'**
  String get palmStageSeedling;

  /// No description provided for @palmStageYoungPalm.
  ///
  /// In en, this message translates to:
  /// **'Young palm'**
  String get palmStageYoungPalm;

  /// No description provided for @palmStagePalm.
  ///
  /// In en, this message translates to:
  /// **'Palm tree'**
  String get palmStagePalm;

  /// No description provided for @palmStageFruitingPalm.
  ///
  /// In en, this message translates to:
  /// **'Palm with dates'**
  String get palmStageFruitingPalm;

  /// No description provided for @palmMoodPlanting.
  ///
  /// In en, this message translates to:
  /// **'Plant the seed: read your first page'**
  String get palmMoodPlanting;

  /// No description provided for @palmMoodFlourishing.
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal is done — the palm reaches for the sun'**
  String get palmMoodFlourishing;

  /// No description provided for @palmMoodGrowing.
  ///
  /// In en, this message translates to:
  /// **'Today\'s reading is already nourishing your palm'**
  String get palmMoodGrowing;

  /// No description provided for @palmMoodWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your palm is waiting for today\'s reading'**
  String get palmMoodWaiting;

  /// No description provided for @palmMoodResting.
  ///
  /// In en, this message translates to:
  /// **'Your palm is resting in the shade. Even one page will make it glad'**
  String get palmMoodResting;

  /// No description provided for @palmNextStage.
  ///
  /// In en, this message translates to:
  /// **'Next: {stage}'**
  String palmNextStage(String stage);

  /// No description provided for @palmFullyGrown.
  ///
  /// In en, this message translates to:
  /// **'Fully grown — may it keep bearing fruit'**
  String get palmFullyGrown;

  /// No description provided for @palmHowItGrows.
  ///
  /// In en, this message translates to:
  /// **'A day of reading is +1, a completed goal +2. Missed days never harm the palm — it simply rests.'**
  String get palmHowItGrows;

  /// No description provided for @planSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress summary'**
  String get planSummaryTitle;

  /// No description provided for @planSummaryRange.
  ///
  /// In en, this message translates to:
  /// **'Last {days, plural, one{{days} day} other{{days} days}}'**
  String planSummaryRange(num days);

  /// No description provided for @planReadingDays.
  ///
  /// In en, this message translates to:
  /// **'reading days'**
  String get planReadingDays;

  /// No description provided for @planCompletedDays.
  ///
  /// In en, this message translates to:
  /// **'targets met'**
  String get planCompletedDays;

  /// No description provided for @planPartialDays.
  ///
  /// In en, this message translates to:
  /// **'partial days'**
  String get planPartialDays;

  /// No description provided for @planCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress calendar'**
  String get planCalendarTitle;

  /// No description provided for @planCalendarHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a day to see its target, reading and after-prayer marks.'**
  String get planCalendarHint;

  /// No description provided for @planCalendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no data for this period.'**
  String get planCalendarEmpty;

  /// No description provided for @planSelectedDay.
  ///
  /// In en, this message translates to:
  /// **'Selected day'**
  String get planSelectedDay;

  /// No description provided for @planRelatedTools.
  ///
  /// In en, this message translates to:
  /// **'Related sections'**
  String get planRelatedTools;

  /// No description provided for @planHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reading records for this period.'**
  String get planHistoryEmpty;

  /// No description provided for @planPrayerCount.
  ///
  /// In en, this message translates to:
  /// **'After-prayer marks: {count}'**
  String planPrayerCount(num count);

  /// No description provided for @planAutomaticSessions.
  ///
  /// In en, this message translates to:
  /// **'Automatic sessions: {count}'**
  String planAutomaticSessions(num count);

  /// No description provided for @planManualRecord.
  ///
  /// In en, this message translates to:
  /// **'Added manually'**
  String get planManualRecord;

  /// No description provided for @planEditEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get planEditEntry;

  /// No description provided for @planDeleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get planDeleteEntry;

  /// No description provided for @planDeleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get planDeleteEntryTitle;

  /// No description provided for @planDeleteEntryConfirm.
  ///
  /// In en, this message translates to:
  /// **'This manual entry will be deleted and progress recalculated.'**
  String get planDeleteEntryConfirm;

  /// No description provided for @planReadingAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get planReadingAmount;

  /// No description provided for @planReadingDate.
  ///
  /// In en, this message translates to:
  /// **'Reading date'**
  String get planReadingDate;

  /// No description provided for @planStateNoGoal.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get planStateNoGoal;

  /// No description provided for @planStatePending.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get planStatePending;

  /// No description provided for @planStateMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get planStateMissed;

  /// No description provided for @planStatePartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get planStatePartial;

  /// No description provided for @planStateCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get planStateCompleted;

  /// No description provided for @planDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String planDays(num count);

  /// No description provided for @salahTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn to pray'**
  String get salahTitle;

  /// No description provided for @salahHint.
  ///
  /// In en, this message translates to:
  /// **'Step by step: wudu and the five prayers'**
  String get salahHint;

  /// No description provided for @salahLessonsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} lessons'**
  String salahLessonsProgress(int done, int total);

  /// No description provided for @salahContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get salahContinue;

  /// No description provided for @salahStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get salahStart;

  /// No description provided for @salahStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String salahStepOf(int current, int total);

  /// No description provided for @salahRakatOf.
  ///
  /// In en, this message translates to:
  /// **'Rak‘ah {current} of {total}'**
  String salahRakatOf(int current, int total);

  /// No description provided for @salahBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get salahBack;

  /// No description provided for @salahNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get salahNext;

  /// No description provided for @salahFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get salahFinish;

  /// No description provided for @salahNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get salahNextStep;

  /// No description provided for @salahPreviousStep.
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get salahPreviousStep;

  /// No description provided for @salahModeLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get salahModeLearn;

  /// No description provided for @salahModePractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get salahModePractice;

  /// No description provided for @salahDisplayOptions.
  ///
  /// In en, this message translates to:
  /// **'What to show'**
  String get salahDisplayOptions;

  /// No description provided for @salahShowArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic text'**
  String get salahShowArabic;

  /// No description provided for @salahShowTransliteration.
  ///
  /// In en, this message translates to:
  /// **'Transliteration'**
  String get salahShowTransliteration;

  /// No description provided for @salahShowTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get salahShowTranslation;

  /// No description provided for @salahStepAudio.
  ///
  /// In en, this message translates to:
  /// **'Step voice-over'**
  String get salahStepAudio;

  /// No description provided for @salahNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes on this step'**
  String get salahNotes;

  /// No description provided for @salahNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get salahNoteHelp;

  /// No description provided for @salahNoteWarning.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get salahNoteWarning;

  /// No description provided for @salahNoteClose.
  ///
  /// In en, this message translates to:
  /// **'Close the note'**
  String get salahNoteClose;

  /// No description provided for @salahMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String salahMinutes(int count);

  /// No description provided for @salahLessonCompleted.
  ///
  /// In en, this message translates to:
  /// **'Lesson complete'**
  String get salahLessonCompleted;

  /// No description provided for @salahStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get salahStatusCompleted;

  /// No description provided for @salahStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get salahStatusInProgress;

  /// No description provided for @salahUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The course is not available yet'**
  String get salahUnavailable;

  /// No description provided for @salahLessonNotFound.
  ///
  /// In en, this message translates to:
  /// **'This lesson is not in the course'**
  String get salahLessonNotFound;

  /// No description provided for @salahRulingShart.
  ///
  /// In en, this message translates to:
  /// **'Condition (shart)'**
  String get salahRulingShart;

  /// No description provided for @salahRulingRukn.
  ///
  /// In en, this message translates to:
  /// **'Pillar (rukn)'**
  String get salahRulingRukn;

  /// No description provided for @salahRulingWajib.
  ///
  /// In en, this message translates to:
  /// **'Obligatory (wajib)'**
  String get salahRulingWajib;

  /// No description provided for @salahRulingSunnah.
  ///
  /// In en, this message translates to:
  /// **'Sunnah'**
  String get salahRulingSunnah;

  /// No description provided for @salah3dSchematic.
  ///
  /// In en, this message translates to:
  /// **'Schematic 3D illustration'**
  String get salah3dSchematic;

  /// No description provided for @salah3dPlay.
  ///
  /// In en, this message translates to:
  /// **'Play the movement'**
  String get salah3dPlay;

  /// No description provided for @salah3dPause.
  ///
  /// In en, this message translates to:
  /// **'Pause the movement'**
  String get salah3dPause;

  /// No description provided for @salah3dSpeed.
  ///
  /// In en, this message translates to:
  /// **'Movement speed: {speed}'**
  String salah3dSpeed(String speed);

  /// No description provided for @salah3dReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get salah3dReplay;

  /// No description provided for @salah3dTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn left'**
  String get salah3dTurnLeft;

  /// No description provided for @salah3dTurnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn right'**
  String get salah3dTurnRight;

  /// No description provided for @salah3dResetView.
  ///
  /// In en, this message translates to:
  /// **'Reset view'**
  String get salah3dResetView;

  /// No description provided for @salahOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Pictures offline'**
  String get salahOfflineTitle;

  /// No description provided for @salahOfflineImages.
  ///
  /// In en, this message translates to:
  /// **'Course illustrations'**
  String get salahOfflineImages;

  /// No description provided for @salahOfflineSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get salahOfflineSaved;

  /// No description provided for @salahOfflineUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version is available'**
  String get salahOfflineUpdateAvailable;

  /// No description provided for @salahOfflineUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get salahOfflineUpdate;

  /// No description provided for @accountSignOutEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out on all devices'**
  String get accountSignOutEverywhere;

  /// No description provided for @accountSignOutEverywhereTitle.
  ///
  /// In en, this message translates to:
  /// **'End all sessions?'**
  String get accountSignOutEverywhereTitle;

  /// No description provided for @accountSignOutEverywhereDescription.
  ///
  /// In en, this message translates to:
  /// **'The current session and sign-ins on other devices will be revoked. You will need a new email code to continue.'**
  String get accountSignOutEverywhereDescription;

  /// No description provided for @accountSignOutEverywhereConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm sign-out everywhere'**
  String get accountSignOutEverywhereConfirm;

  /// No description provided for @accountSignOutEverywhereError.
  ///
  /// In en, this message translates to:
  /// **'Could not end all sessions. Try again.'**
  String get accountSignOutEverywhereError;

  /// No description provided for @accountDangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get accountDangerZone;

  /// No description provided for @accountDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deletion'**
  String get accountDeletionTitle;

  /// No description provided for @accountDeletionDescription.
  ///
  /// In en, this message translates to:
  /// **'After email re-verification, a 7-day cancellation period begins. Irreversible deletion does not occur before it ends.'**
  String get accountDeletionDescription;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeletionRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule account deletion?'**
  String get accountDeletionRequestTitle;

  /// No description provided for @accountDeletionRequestDescription.
  ///
  /// In en, this message translates to:
  /// **'Normal access is blocked immediately. After 7 days, synchronized data is deleted and the account is anonymized.'**
  String get accountDeletionRequestDescription;

  /// No description provided for @accountDeletionCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel deletion?'**
  String get accountDeletionCancelTitle;

  /// No description provided for @accountDeletionCancelDescription.
  ///
  /// In en, this message translates to:
  /// **'To restore the account, verify email ownership with a new one-time code.'**
  String get accountDeletionCancelDescription;

  /// No description provided for @accountSendCodeTo.
  ///
  /// In en, this message translates to:
  /// **'Send code to {email}'**
  String accountSendCodeTo(String email);

  /// No description provided for @accountConfirmDeletion.
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get accountConfirmDeletion;

  /// No description provided for @accountRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore account'**
  String get accountRestore;

  /// No description provided for @accountNewCode.
  ///
  /// In en, this message translates to:
  /// **'Request a new code'**
  String get accountNewCode;

  /// No description provided for @accountPendingDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deletion scheduled'**
  String get accountPendingDeletionTitle;

  /// No description provided for @accountPendingDeletionDescription.
  ///
  /// In en, this message translates to:
  /// **'The account and synchronized data will be deleted after {date}. Until then, deletion can be cancelled after email verification.'**
  String accountPendingDeletionDescription(String date);

  /// No description provided for @accountCancelDeletion.
  ///
  /// In en, this message translates to:
  /// **'Cancel deletion'**
  String get accountCancelDeletion;

  /// No description provided for @accountDeletionScheduledNotice.
  ///
  /// In en, this message translates to:
  /// **'Account deletion is scheduled. You can cancel it before the stated date.'**
  String get accountDeletionScheduledNotice;

  /// No description provided for @accountDeletionCancelledNotice.
  ///
  /// In en, this message translates to:
  /// **'Account deletion was cancelled.'**
  String get accountDeletionCancelledNotice;

  /// No description provided for @accountCodeSendError.
  ///
  /// In en, this message translates to:
  /// **'Could not send the code. Try again.'**
  String get accountCodeSendError;

  /// No description provided for @accountCodeVerifyError.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the code.'**
  String get accountCodeVerifyError;

  /// No description provided for @accountCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'The confirmation has expired. Request a new code.'**
  String get accountCodeExpired;

  /// No description provided for @accountActionError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the account action.'**
  String get accountActionError;

  /// No description provided for @downloadOfflineSurahsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Surahs: {count}, about {size}. Start downloading?'**
  String downloadOfflineSurahsConfirmation(int count, String size);

  /// No description provided for @audioOfflineSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs on this device: {count}'**
  String audioOfflineSurahs(int count);

  /// No description provided for @audioOfflineNewSurahs.
  ///
  /// In en, this message translates to:
  /// **'New surahs: {count}'**
  String audioOfflineNewSurahs(int count);

  /// No description provided for @apiErrorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'The code is invalid or the session changed. Request a new code.'**
  String get apiErrorEmailInvalid;

  /// No description provided for @apiErrorEmailExpired.
  ///
  /// In en, this message translates to:
  /// **'The code expired. Request a new code.'**
  String get apiErrorEmailExpired;

  /// No description provided for @apiErrorEmailDelivery.
  ///
  /// In en, this message translates to:
  /// **'Could not send the code. Try again later.'**
  String get apiErrorEmailDelivery;

  /// No description provided for @apiErrorGoogleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with Google. Try again or use an email code.'**
  String get apiErrorGoogleFailed;

  /// No description provided for @apiErrorGoogleEmailUnverified.
  ///
  /// In en, this message translates to:
  /// **'This Google account\'s email is not verified. Sign in with an email code.'**
  String get apiErrorGoogleEmailUnverified;

  /// No description provided for @apiErrorGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is unavailable right now. Sign in with an email code.'**
  String get apiErrorGoogleUnavailable;

  /// No description provided for @apiErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get apiErrorRateLimited;

  /// No description provided for @apiErrorInstallationMissing.
  ///
  /// In en, this message translates to:
  /// **'The device session was lost. Request a new code.'**
  String get apiErrorInstallationMissing;

  /// No description provided for @apiErrorLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This sign-in cannot be completed in the current session.'**
  String get apiErrorLinkUnavailable;

  /// No description provided for @apiErrorIdentityLinked.
  ///
  /// In en, this message translates to:
  /// **'This email is already linked to another account.'**
  String get apiErrorIdentityLinked;

  /// No description provided for @apiErrorReauthRequired.
  ///
  /// In en, this message translates to:
  /// **'A new email code is required for this action.'**
  String get apiErrorReauthRequired;

  /// No description provided for @apiErrorLifecycleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This account action is currently unavailable.'**
  String get apiErrorLifecycleUnavailable;

  /// No description provided for @apiErrorCurrentDevice.
  ///
  /// In en, this message translates to:
  /// **'Use regular sign-out for the current device.'**
  String get apiErrorCurrentDevice;

  /// No description provided for @apiErrorDeviceNotFound.
  ///
  /// In en, this message translates to:
  /// **'The device is already disconnected or unavailable.'**
  String get apiErrorDeviceNotFound;

  /// No description provided for @apiErrorCursorExpired.
  ///
  /// In en, this message translates to:
  /// **'Sync history expired. A full reconciliation is running.'**
  String get apiErrorCursorExpired;

  /// No description provided for @apiErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Try again later.'**
  String get apiErrorUnknown;

  /// No description provided for @tajweedLegendAyah.
  ///
  /// In en, this message translates to:
  /// **'Tajweed rules in this ayah'**
  String get tajweedLegendAyah;

  /// No description provided for @tajweedWordTitle.
  ///
  /// In en, this message translates to:
  /// **'Tajweed in this word'**
  String get tajweedWordTitle;

  /// No description provided for @tajweedRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Tajweed rule'**
  String get tajweedRuleTitle;

  /// No description provided for @tajweedWhyHere.
  ///
  /// In en, this message translates to:
  /// **'Why here'**
  String get tajweedWhyHere;

  /// No description provided for @tajweedWhenApplies.
  ///
  /// In en, this message translates to:
  /// **'When it applies'**
  String get tajweedWhenApplies;

  /// No description provided for @tajweedWordRules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} rule in this word} other{{count} rules in this word}}'**
  String tajweedWordRules(int count);

  /// No description provided for @tajweedNamesLabel.
  ///
  /// In en, this message translates to:
  /// **'Rule names'**
  String get tajweedNamesLabel;

  /// No description provided for @tajweedNamesSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get tajweedNamesSimple;

  /// No description provided for @tajweedNamesTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get tajweedNamesTerms;

  /// No description provided for @tajweedHowDetail.
  ///
  /// In en, this message translates to:
  /// **'How to read — in detail'**
  String get tajweedHowDetail;

  /// No description provided for @tajweedCounts.
  ///
  /// In en, this message translates to:
  /// **'Counts: {counts}'**
  String tajweedCounts(String counts);

  /// No description provided for @tajweedHowToRead.
  ///
  /// In en, this message translates to:
  /// **'How to read'**
  String get tajweedHowToRead;

  /// No description provided for @tajweedOccurrencesAyah.
  ///
  /// In en, this message translates to:
  /// **'Where in this ayah'**
  String get tajweedOccurrencesAyah;

  /// No description provided for @tajweedListen.
  ///
  /// In en, this message translates to:
  /// **'Listen to this word'**
  String get tajweedListen;

  /// No description provided for @tajweedStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get tajweedStop;

  /// No description provided for @tajweedSlow.
  ///
  /// In en, this message translates to:
  /// **'0.75×'**
  String get tajweedSlow;

  /// No description provided for @tajweedSlowLabel.
  ///
  /// In en, this message translates to:
  /// **'Slower, 0.75×'**
  String get tajweedSlowLabel;

  /// No description provided for @tajweedClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get tajweedClose;

  /// No description provided for @tajweedReviewNote.
  ///
  /// In en, this message translates to:
  /// **'These explanations are being reviewed by a tajweed teacher.'**
  String get tajweedReviewNote;

  /// No description provided for @tajweedAudioError.
  ///
  /// In en, this message translates to:
  /// **'Could not play this word.'**
  String get tajweedAudioError;

  /// No description provided for @tajweedAudioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No reciter has timings for these words, so they cannot play alone. You can listen to the whole ayah.'**
  String get tajweedAudioUnavailable;

  /// No description provided for @tajweedBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Tajweed breakdown'**
  String get tajweedBreakdown;

  /// No description provided for @tajweedPlayAyah.
  ///
  /// In en, this message translates to:
  /// **'Listen to the whole ayah'**
  String get tajweedPlayAyah;

  /// No description provided for @tajweedStepOf.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String tajweedStepOf(int current, int total);

  /// No description provided for @tajweedStepNumber.
  ///
  /// In en, this message translates to:
  /// **'Step {number}'**
  String tajweedStepNumber(int number);

  /// No description provided for @tajweedPrevious.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tajweedPrevious;

  /// No description provided for @tajweedNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tajweedNext;

  /// No description provided for @tajweedToSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get tajweedToSummary;

  /// No description provided for @tajweedDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tajweedDone;

  /// No description provided for @tajweedSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get tajweedSummary;

  /// No description provided for @tajweedSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Rules met in this ayah'**
  String get tajweedSummaryTitle;

  /// No description provided for @tajweedRestart.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get tajweedRestart;

  /// No description provided for @tajweedBackToSummary.
  ///
  /// In en, this message translates to:
  /// **'Back to summary'**
  String get tajweedBackToSummary;

  /// No description provided for @tajweedNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get tajweedNextStep;

  /// No description provided for @tajweedPreviousStep.
  ///
  /// In en, this message translates to:
  /// **'Previous step'**
  String get tajweedPreviousStep;

  /// No description provided for @tajweedCourseTitle.
  ///
  /// In en, this message translates to:
  /// **'Tajweed'**
  String get tajweedCourseTitle;

  /// No description provided for @tajweedCourseHint.
  ///
  /// In en, this message translates to:
  /// **'Reading rules step by step'**
  String get tajweedCourseHint;

  /// No description provided for @tajweedCourseProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} lessons'**
  String tajweedCourseProgress(int completed, int total);

  /// No description provided for @tajweedCourseStart.
  ///
  /// In en, this message translates to:
  /// **'Start the course'**
  String get tajweedCourseStart;

  /// No description provided for @tajweedCourseContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get tajweedCourseContinue;

  /// No description provided for @tajweedCourseAllCompleted.
  ///
  /// In en, this message translates to:
  /// **'All lessons completed'**
  String get tajweedCourseAllCompleted;

  /// No description provided for @tajweedCourseStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tajweedCourseStatusCompleted;

  /// No description provided for @tajweedCourseStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get tajweedCourseStatusInProgress;

  /// No description provided for @tajweedCourseStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String tajweedCourseStepOf(int current, int total);

  /// No description provided for @tajweedCourseRule.
  ///
  /// In en, this message translates to:
  /// **'The rule'**
  String get tajweedCourseRule;

  /// No description provided for @tajweedCourseStepExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get tajweedCourseStepExplanation;

  /// No description provided for @tajweedCourseStepTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get tajweedCourseStepTable;

  /// No description provided for @tajweedCourseStepPractise.
  ///
  /// In en, this message translates to:
  /// **'How to practise'**
  String get tajweedCourseStepPractise;

  /// No description provided for @tajweedCourseLetters.
  ///
  /// In en, this message translates to:
  /// **'Letters of the rule'**
  String get tajweedCourseLetters;

  /// No description provided for @tajweedCourseExampleOf.
  ///
  /// In en, this message translates to:
  /// **'Example {current} of {total}'**
  String tajweedCourseExampleOf(int current, int total);

  /// No description provided for @tajweedCourseAyahReference.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah}, ayah {ayah}'**
  String tajweedCourseAyahReference(int surah, int ayah);

  /// No description provided for @tajweedCourseMoreExamples.
  ///
  /// In en, this message translates to:
  /// **'More examples'**
  String get tajweedCourseMoreExamples;

  /// No description provided for @tajweedCourseExamplesLoading.
  ///
  /// In en, this message translates to:
  /// **'Finding examples in the Quran…'**
  String get tajweedCourseExamplesLoading;

  /// No description provided for @tajweedCourseExamplesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the examples.'**
  String get tajweedCourseExamplesError;

  /// No description provided for @tajweedCourseRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tajweedCourseRetry;

  /// No description provided for @tajweedCourseFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the rule in the ayah'**
  String get tajweedCourseFindTitle;

  /// No description provided for @tajweedCourseFindPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap the word that has {rule}.'**
  String tajweedCourseFindPrompt(String rule);

  /// No description provided for @tajweedCourseFindCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct! This is {rule}.'**
  String tajweedCourseFindCorrect(String rule);

  /// No description provided for @tajweedCourseFindWrong.
  ///
  /// In en, this message translates to:
  /// **'This word does not have it — try another one.'**
  String get tajweedCourseFindWrong;

  /// No description provided for @tajweedCourseShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show the answer'**
  String get tajweedCourseShowAnswer;

  /// No description provided for @tajweedCourseAnswerShown.
  ///
  /// In en, this message translates to:
  /// **'Here is {rule}.'**
  String tajweedCourseAnswerShown(String rule);

  /// No description provided for @tajweedCourseAnotherAyah.
  ///
  /// In en, this message translates to:
  /// **'Another ayah'**
  String get tajweedCourseAnotherAyah;

  /// No description provided for @tajweedCourseFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the lesson'**
  String get tajweedCourseFinish;

  /// No description provided for @tajweedCourseLessonCompleted.
  ///
  /// In en, this message translates to:
  /// **'Lesson completed'**
  String get tajweedCourseLessonCompleted;

  /// No description provided for @tajweedCourseNextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson: {title}'**
  String tajweedCourseNextLesson(String title);

  /// No description provided for @tajweedCourseAllLessons.
  ///
  /// In en, this message translates to:
  /// **'All lessons'**
  String get tajweedCourseAllLessons;

  /// No description provided for @tajweedCourseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The course is not available yet.'**
  String get tajweedCourseUnavailable;

  /// No description provided for @tajweedCourseChapterCount.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total}'**
  String tajweedCourseChapterCount(int completed, int total);

  /// No description provided for @tajweedCourseChapterProgress.
  ///
  /// In en, this message translates to:
  /// **'Lessons completed: {completed} of {total}'**
  String tajweedCourseChapterProgress(int completed, int total);

  /// No description provided for @tajweedCourseChapterOf.
  ///
  /// In en, this message translates to:
  /// **'{chapter}: {completed} of {total}'**
  String tajweedCourseChapterOf(String chapter, int completed, int total);

  /// No description provided for @tajweedCourseLessonOpen.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get tajweedCourseLessonOpen;

  /// No description provided for @tajweedCourseWhatToDo.
  ///
  /// In en, this message translates to:
  /// **'What to do'**
  String get tajweedCourseWhatToDo;

  /// No description provided for @tajweedCourseWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get tajweedCourseWhen;

  /// No description provided for @tajweedCourseLooks.
  ///
  /// In en, this message translates to:
  /// **'What it looks like'**
  String get tajweedCourseLooks;

  /// No description provided for @tajweedCourseHear.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get tajweedCourseHear;

  /// No description provided for @tajweedCourseDetails.
  ///
  /// In en, this message translates to:
  /// **'Detailed explanation'**
  String get tajweedCourseDetails;

  /// No description provided for @tajweedCourseListenFor.
  ///
  /// In en, this message translates to:
  /// **'Listen for'**
  String get tajweedCourseListenFor;

  /// No description provided for @tajweedCourseLearned.
  ///
  /// In en, this message translates to:
  /// **'You have learned the rule'**
  String get tajweedCourseLearned;

  /// No description provided for @tajweedPracticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tajweed practice'**
  String get tajweedPracticeTitle;

  /// No description provided for @tajweedPracticeShort.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get tajweedPracticeShort;

  /// No description provided for @tajweedPracticeDescription.
  ///
  /// In en, this message translates to:
  /// **'Tasks on the lessons you have passed: find a rule in an ayah, name it, recognise it by ear.'**
  String get tajweedPracticeDescription;

  /// No description provided for @tajweedPracticeCta.
  ///
  /// In en, this message translates to:
  /// **'Practise the rules you have passed on ayahs from the whole Quran.'**
  String get tajweedPracticeCta;

  /// No description provided for @tajweedPracticeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the practice'**
  String get tajweedPracticeOpen;

  /// No description provided for @tajweedPracticeStart.
  ///
  /// In en, this message translates to:
  /// **'Start practising'**
  String get tajweedPracticeStart;

  /// No description provided for @tajweedPracticeNoLessons.
  ///
  /// In en, this message translates to:
  /// **'Pass at least one lesson of the course first: the practice is built from the rules you have passed.'**
  String get tajweedPracticeNoLessons;

  /// No description provided for @tajweedPracticeToCourse.
  ///
  /// In en, this message translates to:
  /// **'To the course'**
  String get tajweedPracticeToCourse;

  /// No description provided for @tajweedPracticeScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get tajweedPracticeScore;

  /// No description provided for @tajweedPracticeStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get tajweedPracticeStreak;

  /// No description provided for @tajweedPracticeStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days in a row'**
  String tajweedPracticeStreakDays(int count);

  /// No description provided for @tajweedPracticeReviewCount.
  ///
  /// In en, this message translates to:
  /// **'To review: {count}'**
  String tajweedPracticeReviewCount(int count);

  /// No description provided for @tajweedPracticeLearned.
  ///
  /// In en, this message translates to:
  /// **'Rules you have passed'**
  String get tajweedPracticeLearned;

  /// No description provided for @tajweedPracticeTaskOf.
  ///
  /// In en, this message translates to:
  /// **'Task {current} of {total}'**
  String tajweedPracticeTaskOf(int current, int total);

  /// No description provided for @tajweedPracticeReviewBadge.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get tajweedPracticeReviewBadge;

  /// No description provided for @tajweedPracticeFindPrompt.
  ///
  /// In en, this message translates to:
  /// **'Find in the ayah: {rule}'**
  String tajweedPracticeFindPrompt(String rule);

  /// No description provided for @tajweedPracticeIdentifyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which rule is in the marked place?'**
  String get tajweedPracticeIdentifyPrompt;

  /// No description provided for @tajweedPracticeListenPrompt.
  ///
  /// In en, this message translates to:
  /// **'Listen and name the rule'**
  String get tajweedPracticeListenPrompt;

  /// No description provided for @tajweedPracticeOptions.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get tajweedPracticeOptions;

  /// No description provided for @tajweedPracticeCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get tajweedPracticeCorrect;

  /// No description provided for @tajweedPracticeWrong.
  ///
  /// In en, this message translates to:
  /// **'Not quite. This is {rule}.'**
  String tajweedPracticeWrong(String rule);

  /// No description provided for @tajweedPracticeLoading.
  ///
  /// In en, this message translates to:
  /// **'Building the tasks…'**
  String get tajweedPracticeLoading;

  /// No description provided for @tajweedPracticeError.
  ///
  /// In en, this message translates to:
  /// **'Could not build the tasks.'**
  String get tajweedPracticeError;

  /// No description provided for @tajweedPracticeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tajweedPracticeNext;

  /// No description provided for @tajweedPracticePrevious.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tajweedPracticePrevious;

  /// No description provided for @tajweedPracticeFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tajweedPracticeFinish;

  /// No description provided for @tajweedPracticeSummary.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} correct'**
  String tajweedPracticeSummary(int correct, int total);

  /// No description provided for @tajweedPracticeAgain.
  ///
  /// In en, this message translates to:
  /// **'Practise again'**
  String get tajweedPracticeAgain;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @coursesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Topics with study notes'**
  String get coursesSubtitle;

  /// No description provided for @coursesOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet — showing saved courses'**
  String get coursesOfflineBanner;

  /// No description provided for @coursesEmpty.
  ///
  /// In en, this message translates to:
  /// **'New courses will appear here.'**
  String get coursesEmpty;

  /// No description provided for @coursesOfflineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved courses yet. Open a course online and it stays on your phone.'**
  String get coursesOfflineEmpty;

  /// No description provided for @coursesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the courses'**
  String get coursesLoadFailed;

  /// No description provided for @coursesContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get coursesContinue;

  /// No description provided for @coursesStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get coursesStart;

  /// No description provided for @coursesLessonCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} topic} other{{count} topics}}'**
  String coursesLessonCount(num count);

  /// No description provided for @coursesHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String coursesHours(int hours);

  /// No description provided for @coursesHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String coursesHoursMinutes(int hours, int minutes);

  /// No description provided for @coursesStatusStarted.
  ///
  /// In en, this message translates to:
  /// **'Started · {done}/{total}'**
  String coursesStatusStarted(int done, int total);

  /// No description provided for @coursesStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get coursesStatusCompleted;

  /// No description provided for @coursesNamesHint.
  ///
  /// In en, this message translates to:
  /// **'Names: {count} · meaning, explanation and an ayah'**
  String coursesNamesHint(int count);

  /// No description provided for @coursesNamesLearned.
  ///
  /// In en, this message translates to:
  /// **'Learned {done} of {total}'**
  String coursesNamesLearned(int done, int total);

  /// No description provided for @coursesProgress.
  ///
  /// In en, this message translates to:
  /// **'Topics studied: {done} of {total}'**
  String coursesProgress(int done, int total);

  /// No description provided for @coursesTopicOf.
  ///
  /// In en, this message translates to:
  /// **'Topic {number} of {total}'**
  String coursesTopicOf(int number, int total);

  /// No description provided for @coursesContinueTopic.
  ///
  /// In en, this message translates to:
  /// **'Continue the topic'**
  String get coursesContinueTopic;

  /// No description provided for @coursesLessonOf.
  ///
  /// In en, this message translates to:
  /// **'{course} · topic {number} of {total}'**
  String coursesLessonOf(String course, int number, int total);

  /// No description provided for @coursesSource.
  ///
  /// In en, this message translates to:
  /// **'Author and sources'**
  String get coursesSource;

  /// No description provided for @coursesLessons.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get coursesLessons;

  /// No description provided for @coursesNotes.
  ///
  /// In en, this message translates to:
  /// **'Study notes'**
  String get coursesNotes;

  /// No description provided for @coursesSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get coursesSources;

  /// No description provided for @coursesImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get coursesImportant;

  /// No description provided for @coursesMarkWarning.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get coursesMarkWarning;

  /// No description provided for @coursesMarkHelp.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get coursesMarkHelp;

  /// No description provided for @coursesMarkClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get coursesMarkClose;

  /// Label of a lesson quote that is a verse of the Quran.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get coursesEvidenceAyah;

  /// Label of a lesson quote that is a hadith.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get coursesEvidenceHadith;

  /// No description provided for @coursesLinkOpensBrowser.
  ///
  /// In en, this message translates to:
  /// **'opens in the browser'**
  String get coursesLinkOpensBrowser;

  /// No description provided for @coursesMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as studied'**
  String get coursesMarkDone;

  /// No description provided for @coursesLessonDone.
  ///
  /// In en, this message translates to:
  /// **'Topic studied'**
  String get coursesLessonDone;

  /// No description provided for @coursesUnmark.
  ///
  /// In en, this message translates to:
  /// **'Unmark'**
  String get coursesUnmark;

  /// No description provided for @coursesPrevious.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get coursesPrevious;

  /// No description provided for @coursesNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get coursesNext;

  /// No description provided for @coursesPreviousTopic.
  ///
  /// In en, this message translates to:
  /// **'Previous: {title}'**
  String coursesPreviousTopic(String title);

  /// No description provided for @coursesNextTopic.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String coursesNextTopic(String title);

  /// No description provided for @coursesAllLessons.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get coursesAllLessons;

  /// No description provided for @coursesCompleted.
  ///
  /// In en, this message translates to:
  /// **'Course completed'**
  String get coursesCompleted;

  /// No description provided for @coursesUpdateApp.
  ///
  /// In en, this message translates to:
  /// **'Update the app'**
  String get coursesUpdateApp;

  /// No description provided for @coursesUpdateAppMessage.
  ///
  /// In en, this message translates to:
  /// **'This course needs a newer version of IQRO.'**
  String get coursesUpdateAppMessage;

  /// No description provided for @coursesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This course is not available'**
  String get coursesUnavailable;

  /// No description provided for @coursesLessonNotFound.
  ///
  /// In en, this message translates to:
  /// **'This topic is not in the course'**
  String get coursesLessonNotFound;

  /// No description provided for @coursesVideoMeta.
  ///
  /// In en, this message translates to:
  /// **'{duration} · {size} MB'**
  String coursesVideoMeta(String duration, int size);

  /// No description provided for @coursesVideoWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch the video «{title}», {meta}'**
  String coursesVideoWatch(String title, String meta);

  /// No description provided for @coursesVideoResumeFrom.
  ///
  /// In en, this message translates to:
  /// **'Continue from {time}'**
  String coursesVideoResumeFrom(String time);

  /// No description provided for @coursesVideoFrom.
  ///
  /// In en, this message translates to:
  /// **'Video from {time}'**
  String coursesVideoFrom(String time);

  /// No description provided for @coursesVideoLanguage.
  ///
  /// In en, this message translates to:
  /// **'{language, select, ru{Video in Russian} en{Video in English} ar{Video in Arabic} tr{Video in Turkish} other{Video in another language}}'**
  String coursesVideoLanguage(String language);

  /// No description provided for @coursesVideoFailed.
  ///
  /// In en, this message translates to:
  /// **'The video did not load'**
  String get coursesVideoFailed;

  /// No description provided for @coursesVideoBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get coursesVideoBack10;

  /// No description provided for @coursesVideoForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get coursesVideoForward10;

  /// No description provided for @coursesVideoPosition.
  ///
  /// In en, this message translates to:
  /// **'Video position'**
  String get coursesVideoPosition;

  /// No description provided for @coursesVideoFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get coursesVideoFullscreen;

  /// No description provided for @coursesVideoExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get coursesVideoExitFullscreen;

  /// No description provided for @lessonMediaSlides.
  ///
  /// In en, this message translates to:
  /// **'Slides'**
  String get lessonMediaSlides;

  /// No description provided for @lessonMediaSlideOf.
  ///
  /// In en, this message translates to:
  /// **'Slide {current} of {total}'**
  String lessonMediaSlideOf(int current, int total);

  /// No description provided for @lessonMediaSlideCounter.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String lessonMediaSlideCounter(int current, int total);

  /// No description provided for @lessonMediaPreviousSlide.
  ///
  /// In en, this message translates to:
  /// **'Previous slide'**
  String get lessonMediaPreviousSlide;

  /// No description provided for @lessonMediaNextSlide.
  ///
  /// In en, this message translates to:
  /// **'Next slide'**
  String get lessonMediaNextSlide;

  /// No description provided for @coursesShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get coursesShare;

  /// No description provided for @coursesVoteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Was this lesson helpful?'**
  String get coursesVoteQuestion;

  /// No description provided for @coursesVoteHelpful.
  ///
  /// In en, this message translates to:
  /// **'Helpful'**
  String get coursesVoteHelpful;

  /// No description provided for @coursesVoteNotHelpful.
  ///
  /// In en, this message translates to:
  /// **'Not really'**
  String get coursesVoteNotHelpful;

  /// No description provided for @coursesVoteThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for the feedback'**
  String get coursesVoteThanks;

  /// No description provided for @coursesRatingQuestion.
  ///
  /// In en, this message translates to:
  /// **'How helpful was the course?'**
  String get coursesRatingQuestion;

  /// No description provided for @coursesRatingStars.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 5'**
  String coursesRatingStars(int stars);

  /// No description provided for @coursesRatingComment.
  ///
  /// In en, this message translates to:
  /// **'Comment (optional)'**
  String get coursesRatingComment;

  /// No description provided for @coursesSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get coursesSend;

  /// No description provided for @coursesRatingThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your rating: {stars} of 5'**
  String coursesRatingThanks(int stars);

  /// No description provided for @coursesRatingChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get coursesRatingChange;

  /// No description provided for @coursesSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send. Please try again.'**
  String get coursesSendFailed;

  /// No description provided for @coursesSendTooOften.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get coursesSendTooOften;

  /// No description provided for @coursesReportError.
  ///
  /// In en, this message translates to:
  /// **'Report an error'**
  String get coursesReportError;

  /// No description provided for @coursesReportType.
  ///
  /// In en, this message translates to:
  /// **'Type of issue'**
  String get coursesReportType;

  /// No description provided for @coursesReportReligious.
  ///
  /// In en, this message translates to:
  /// **'Error in religious content'**
  String get coursesReportReligious;

  /// No description provided for @coursesReportTypo.
  ///
  /// In en, this message translates to:
  /// **'Typo or translation'**
  String get coursesReportTypo;

  /// No description provided for @coursesReportTechnical.
  ///
  /// In en, this message translates to:
  /// **'The video or page does not work'**
  String get coursesReportTechnical;

  /// No description provided for @coursesReportOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get coursesReportOther;

  /// No description provided for @coursesReportMessage.
  ///
  /// In en, this message translates to:
  /// **'Description of the issue'**
  String get coursesReportMessage;

  /// No description provided for @coursesReportMessageRequired.
  ///
  /// In en, this message translates to:
  /// **'Describe the issue'**
  String get coursesReportMessageRequired;

  /// No description provided for @coursesReportEmail.
  ///
  /// In en, this message translates to:
  /// **'Email for a reply (optional)'**
  String get coursesReportEmail;

  /// No description provided for @coursesReportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Request number {id}'**
  String coursesReportThanks(String id);

  /// No description provided for @coursesReportOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the request'**
  String get coursesReportOpen;

  /// No description provided for @queueAfterSurah.
  ///
  /// In en, this message translates to:
  /// **'After the surah'**
  String get queueAfterSurah;

  /// No description provided for @queueModeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get queueModeStop;

  /// No description provided for @queueModeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get queueModeNext;

  /// No description provided for @queueModeLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get queueModeLoop;

  /// No description provided for @queueTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueTitle;

  /// No description provided for @queueUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get queueUpNext;

  /// No description provided for @queueWholeQuranFromStart.
  ///
  /// In en, this message translates to:
  /// **'Whole Quran from the start'**
  String get queueWholeQuranFromStart;

  /// No description provided for @listenWholeQuran.
  ///
  /// In en, this message translates to:
  /// **'Listen to the whole Quran'**
  String get listenWholeQuran;

  /// No description provided for @recitationVariant.
  ///
  /// In en, this message translates to:
  /// **'Recitation'**
  String get recitationVariant;

  /// No description provided for @chooseRecitationVariant.
  ///
  /// In en, this message translates to:
  /// **'What to listen to'**
  String get chooseRecitationVariant;

  /// No description provided for @queueHeldSurahs.
  ///
  /// In en, this message translates to:
  /// **'{count} of 114 surahs available'**
  String queueHeldSurahs(int count);

  /// No description provided for @queueMissingSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs {from}–{to} not uploaded'**
  String queueMissingSurahs(int from, int to);

  /// No description provided for @queueMissingSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah {number} not uploaded'**
  String queueMissingSurah(int number);

  /// No description provided for @recitationAllSurahs.
  ///
  /// In en, this message translates to:
  /// **'All 114 surahs'**
  String get recitationAllSurahs;

  /// No description provided for @recitationSomeSurahs.
  ///
  /// In en, this message translates to:
  /// **'{count} of 114 surahs'**
  String recitationSomeSurahs(int count);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to IQRO'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Quran, du‘a, prayer and learning in one app. Choose a language: the app switches right away.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s language is preselected. You can change it any time in Settings.'**
  String get onboardingLanguageHint;

  /// No description provided for @onboardingRtl.
  ///
  /// In en, this message translates to:
  /// **'right to left'**
  String get onboardingRtl;

  /// No description provided for @onboardingSkipTour.
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get onboardingSkipTour;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepOf(int current, int total);

  /// No description provided for @onboardingSlideOf.
  ///
  /// In en, this message translates to:
  /// **'Slide {current} of {total}'**
  String onboardingSlideOf(int current, int total);

  /// No description provided for @onboardingTourQuranTitle.
  ///
  /// In en, this message translates to:
  /// **'Quran and Mushaf'**
  String get onboardingTourQuranTitle;

  /// No description provided for @onboardingTourQuran1.
  ///
  /// In en, this message translates to:
  /// **'The Quran text with translations and tafsirs in four languages.'**
  String get onboardingTourQuran1;

  /// No description provided for @onboardingTourQuran2.
  ///
  /// In en, this message translates to:
  /// **'The Mushaf page by page, like a printed copy.'**
  String get onboardingTourQuran2;

  /// No description provided for @onboardingTourQuran3.
  ///
  /// In en, this message translates to:
  /// **'Colour-coded tajweed, bookmarks and notes on ayahs.'**
  String get onboardingTourQuran3;

  /// No description provided for @onboardingTourAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio and reciters'**
  String get onboardingTourAudioTitle;

  /// No description provided for @onboardingTourAudio1.
  ///
  /// In en, this message translates to:
  /// **'Well-known reciters and a player that highlights the current ayah.'**
  String get onboardingTourAudio1;

  /// No description provided for @onboardingTourAudio2.
  ///
  /// In en, this message translates to:
  /// **'A listening queue and controls on the lock screen.'**
  String get onboardingTourAudio2;

  /// No description provided for @onboardingTourAudio3.
  ///
  /// In en, this message translates to:
  /// **'Download surahs to listen without internet.'**
  String get onboardingTourAudio3;

  /// No description provided for @onboardingTourStudyTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn step by step'**
  String get onboardingTourStudyTitle;

  /// No description provided for @onboardingTourStudy1.
  ///
  /// In en, this message translates to:
  /// **'A reading plan: a daily goal and reading after prayer.'**
  String get onboardingTourStudy1;

  /// No description provided for @onboardingTourStudy2.
  ///
  /// In en, this message translates to:
  /// **'Memorize surahs with scheduled review.'**
  String get onboardingTourStudy2;

  /// No description provided for @onboardingTourStudy3.
  ///
  /// In en, this message translates to:
  /// **'Courses on prayer and tajweed: video, practice and quizzes.'**
  String get onboardingTourStudy3;

  /// No description provided for @onboardingTourDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get onboardingTourDailyTitle;

  /// No description provided for @onboardingTourDaily1.
  ///
  /// In en, this message translates to:
  /// **'Prayer times, qibla direction and the Hijri calendar.'**
  String get onboardingTourDaily1;

  /// No description provided for @onboardingTourDaily2.
  ///
  /// In en, this message translates to:
  /// **'Du‘a and adhkar for many occasions.'**
  String get onboardingTourDaily2;

  /// No description provided for @onboardingTourDaily3.
  ///
  /// In en, this message translates to:
  /// **'Works offline: what you download stays with you.'**
  String get onboardingTourDaily3;

  /// No description provided for @onboardingGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Your goal'**
  String get onboardingGoalTitle;

  /// No description provided for @onboardingGoalBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll tailor the home screen and daily plan. You can change it later in Plan.'**
  String get onboardingGoalBody;

  /// No description provided for @onboardingDailyNorm.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get onboardingDailyNorm;

  /// No description provided for @onboardingPerDay.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String onboardingPerDay(String amount);

  /// No description provided for @onboardingLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get onboardingLess;

  /// No description provided for @onboardingMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get onboardingMore;

  /// No description provided for @onboardingPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get onboardingPrayerTitle;

  /// No description provided for @onboardingPrayerBody.
  ///
  /// In en, this message translates to:
  /// **'To calculate prayer times and the qibla we need your city. The IQRO server gets the coordinates only for the calculation and does not store them.'**
  String get onboardingPrayerBody;

  /// No description provided for @onboardingUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Detect my location'**
  String get onboardingUseLocation;

  /// No description provided for @onboardingUseLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Approximate, to the neighbourhood'**
  String get onboardingUseLocationHint;

  /// No description provided for @onboardingChooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a city from the list'**
  String get onboardingChooseCity;

  /// No description provided for @onboardingChooseCityHint.
  ///
  /// In en, this message translates to:
  /// **'No location access needed'**
  String get onboardingChooseCityHint;

  /// No description provided for @onboardingLocationSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {place}'**
  String onboardingLocationSelected(String place);

  /// No description provided for @onboardingPrayerOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. You can set up prayer times later on the Prayer screen.'**
  String get onboardingPrayerOffline;

  /// No description provided for @onboardingLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get onboardingLater;

  /// No description provided for @onboardingRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get onboardingRemindersTitle;

  /// No description provided for @onboardingRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when each prayer time begins. Without permission everything still works, just without reminders.'**
  String get onboardingRemindersBody;

  /// No description provided for @onboardingFivePrayers.
  ///
  /// In en, this message translates to:
  /// **'Five daily prayers'**
  String get onboardingFivePrayers;

  /// No description provided for @onboardingPreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Prayer time has begun'**
  String get onboardingPreviewBody;

  /// No description provided for @onboardingNotificationsOn.
  ///
  /// In en, this message translates to:
  /// **'Notifications are allowed'**
  String get onboardingNotificationsOn;

  /// No description provided for @onboardingNotificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. You can turn them on in your phone\'s settings.'**
  String get onboardingNotificationsBlocked;

  /// No description provided for @onboardingExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Right on time'**
  String get onboardingExactTitle;

  /// No description provided for @onboardingExactBody.
  ///
  /// In en, this message translates to:
  /// **'Android may delay notifications by a few minutes to save battery. To get prayer reminders exactly on time, allow IQRO “Alarms & reminders”.'**
  String get onboardingExactBody;

  /// No description provided for @onboardingExactStep1.
  ///
  /// In en, this message translates to:
  /// **'Tap “Open settings”'**
  String get onboardingExactStep1;

  /// No description provided for @onboardingExactStep2.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Allow setting alarms and reminders”'**
  String get onboardingExactStep2;

  /// No description provided for @onboardingExactStep3.
  ///
  /// In en, this message translates to:
  /// **'Come back to IQRO'**
  String get onboardingExactStep3;

  /// No description provided for @onboardingOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get onboardingOpenSettings;

  /// No description provided for @onboardingKeepApproximate.
  ///
  /// In en, this message translates to:
  /// **'Keep approximate time'**
  String get onboardingKeepApproximate;

  /// No description provided for @onboardingSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan sound'**
  String get onboardingSoundTitle;

  /// No description provided for @onboardingSoundBody.
  ///
  /// In en, this message translates to:
  /// **'Notification sound is off. Without it there will be no adhan.'**
  String get onboardingSoundBody;

  /// No description provided for @onboardingSoundSwitch.
  ///
  /// In en, this message translates to:
  /// **'Notification sound'**
  String get onboardingSoundSwitch;

  /// No description provided for @onboardingSoundOn.
  ///
  /// In en, this message translates to:
  /// **'Sound is on, you will hear the adhan.'**
  String get onboardingSoundOn;

  /// No description provided for @onboardingAnalyticsCounts.
  ///
  /// In en, this message translates to:
  /// **'Counted: surah opens, audio plays, completed lessons, shares and sign-ins'**
  String get onboardingAnalyticsCounts;

  /// No description provided for @onboardingAnalyticsNever.
  ///
  /// In en, this message translates to:
  /// **'Never sent: your location, notes, name or email'**
  String get onboardingAnalyticsNever;

  /// No description provided for @onboardingDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get onboardingDoneTitle;

  /// No description provided for @onboardingDoneBody.
  ///
  /// In en, this message translates to:
  /// **'May Allah make your reading easy and blessed.'**
  String get onboardingDoneBody;

  /// No description provided for @onboardingSummaryPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get onboardingSummaryPlan;

  /// No description provided for @onboardingRemindersOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onboardingRemindersOn;

  /// No description provided for @onboardingAnalyticsOn.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get onboardingAnalyticsOn;

  /// No description provided for @onboardingAnalyticsOff.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get onboardingAnalyticsOff;

  /// No description provided for @onboardingDoneHint.
  ///
  /// In en, this message translates to:
  /// **'You can change all of this in Settings, and replay this introduction there too.'**
  String get onboardingDoneHint;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get onboardingStart;

  /// No description provided for @onboardingReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay the introduction'**
  String get onboardingReplay;

  /// No description provided for @onboardingReplayHint.
  ///
  /// In en, this message translates to:
  /// **'Features, language and permissions'**
  String get onboardingReplayHint;

  /// No description provided for @memorizationListLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get memorizationListLearn;

  /// No description provided for @memorizationListLearnTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn {range}'**
  String memorizationListLearnTitle(String range);

  /// No description provided for @memorizationListAddedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added to your memorization queue.'**
  String get memorizationListAddedToQueue;

  /// No description provided for @memorizationListOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get memorizationListOpen;

  /// No description provided for @memorizationListAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'Already in your list: {range}.'**
  String memorizationListAlreadyIn(String range);

  /// No description provided for @memorizationListAlreadyInShort.
  ///
  /// In en, this message translates to:
  /// **'Already in your list.'**
  String get memorizationListAlreadyInShort;

  /// No description provided for @memorizationListContinuesCurrent.
  ///
  /// In en, this message translates to:
  /// **'This ayah comes right after your current range.'**
  String get memorizationListContinuesCurrent;

  /// No description provided for @memorizationListExtendTo.
  ///
  /// In en, this message translates to:
  /// **'Extend to {range}'**
  String memorizationListExtendTo(String range);

  /// No description provided for @memorizationListQueueSeparately.
  ///
  /// In en, this message translates to:
  /// **'Queue separately'**
  String get memorizationListQueueSeparately;

  /// No description provided for @memorizationListCurrentIs.
  ///
  /// In en, this message translates to:
  /// **'You are learning {range} now.'**
  String memorizationListCurrentIs(String range);

  /// No description provided for @memorizationListAddToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get memorizationListAddToQueue;

  /// No description provided for @memorizationListLearnNow.
  ///
  /// In en, this message translates to:
  /// **'Learn now'**
  String get memorizationListLearnNow;

  /// No description provided for @memorizationListCurrent.
  ///
  /// In en, this message translates to:
  /// **'Learning now'**
  String get memorizationListCurrent;

  /// No description provided for @memorizationListNoCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current range memorized'**
  String get memorizationListNoCurrent;

  /// No description provided for @memorizationListMemorizedCount.
  ///
  /// In en, this message translates to:
  /// **'Ayahs memorized: {count}'**
  String memorizationListMemorizedCount(int count);

  /// No description provided for @memorizationListMarkMemorized.
  ///
  /// In en, this message translates to:
  /// **'Memorized'**
  String get memorizationListMarkMemorized;

  /// No description provided for @memorizationListNextPrompt.
  ///
  /// In en, this message translates to:
  /// **'Next: {range} — start?'**
  String memorizationListNextPrompt(String range);

  /// No description provided for @memorizationListBegin.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get memorizationListBegin;

  /// No description provided for @memorizationListQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue · {count}'**
  String memorizationListQueue(int count);

  /// No description provided for @memorizationListRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {range} from the queue'**
  String memorizationListRemove(String range);

  /// No description provided for @memorizationListItemRange.
  ///
  /// In en, this message translates to:
  /// **'{surah}, {range}'**
  String memorizationListItemRange(String surah, String range);

  /// No description provided for @appUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'A new version of IQRO is available'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateText.
  ///
  /// In en, this message translates to:
  /// **'The update downloads in the background, and you can keep using the app.'**
  String get appUpdateText;

  /// No description provided for @appUpdateRequiredText.
  ///
  /// In en, this message translates to:
  /// **'This is an important update: please install it so the app keeps working correctly.'**
  String get appUpdateRequiredText;

  /// No description provided for @appUpdateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get appUpdateLater;

  /// No description provided for @appUpdateInstall.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get appUpdateInstall;

  /// No description provided for @appUpdateReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Update downloaded'**
  String get appUpdateReadyTitle;

  /// No description provided for @appUpdateReadyText.
  ///
  /// In en, this message translates to:
  /// **'Restart to update. The app will close for a few seconds.'**
  String get appUpdateReadyText;

  /// No description provided for @appUpdateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get appUpdateRestart;

  /// No description provided for @appUpdateStoreText.
  ///
  /// In en, this message translates to:
  /// **'The IQRO page opens in Google Play; tap “Update” there.'**
  String get appUpdateStoreText;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @appUpdateOpenStore.
  ///
  /// In en, this message translates to:
  /// **'Open Google Play'**
  String get appUpdateOpenStore;

  /// No description provided for @appUpdateAppStoreText.
  ///
  /// In en, this message translates to:
  /// **'The IQRO page opens in the App Store; tap “Update” there.'**
  String get appUpdateAppStoreText;

  /// No description provided for @appUpdateOpenAppStore.
  ///
  /// In en, this message translates to:
  /// **'Update in the App Store'**
  String get appUpdateOpenAppStore;

  /// No description provided for @appUpdateDownloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update'**
  String get appUpdateDownloadingTitle;

  /// No description provided for @appUpdateDownloadingText.
  ///
  /// In en, this message translates to:
  /// **'Keep using the app as usual. When the download finishes, “Restart” appears here.'**
  String get appUpdateDownloadingText;

  /// No description provided for @appUpdateInstalled.
  ///
  /// In en, this message translates to:
  /// **'You have {version}'**
  String appUpdateInstalled(String version);

  /// No description provided for @listenWord.
  ///
  /// In en, this message translates to:
  /// **'Listen to the word'**
  String get listenWord;

  /// No description provided for @listenSelection.
  ///
  /// In en, this message translates to:
  /// **'Listen to the selection'**
  String get listenSelection;

  /// No description provided for @wordRangeWord.
  ///
  /// In en, this message translates to:
  /// **'Word'**
  String get wordRangeWord;

  /// No description provided for @ayahMenu.
  ///
  /// In en, this message translates to:
  /// **'Ayah menu'**
  String get ayahMenu;

  /// No description provided for @tajweedSelectFrom.
  ///
  /// In en, this message translates to:
  /// **'Select from here'**
  String get tajweedSelectFrom;

  /// No description provided for @wordAt.
  ///
  /// In en, this message translates to:
  /// **'{ayah}, word {position}'**
  String wordAt(String ayah, int position);

  /// No description provided for @wordNumberOf.
  ///
  /// In en, this message translates to:
  /// **'Word {number} of {count}'**
  String wordNumberOf(int number, int count);

  /// No description provided for @repeatRound.
  ///
  /// In en, this message translates to:
  /// **'repeat {round} of {total}'**
  String repeatRound(int round, int total);

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatOnce;

  /// No description provided for @repeatThreeTimes.
  ///
  /// In en, this message translates to:
  /// **'3 times'**
  String get repeatThreeTimes;

  /// No description provided for @repeatForever.
  ///
  /// In en, this message translates to:
  /// **'Endless'**
  String get repeatForever;

  /// No description provided for @wordRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles to change the selection'**
  String get wordRangeHint;

  /// No description provided for @wordRangeError.
  ///
  /// In en, this message translates to:
  /// **'Could not play the selection.'**
  String get wordRangeError;

  /// No description provided for @wordTimingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There is no word-by-word timing here for this reciter, so this ayah plays only as a whole. Not every reciter has it, and some not in every ayah.'**
  String get wordTimingsUnavailable;

  /// No description provided for @wordRangeTeachingVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice: {reciter}, teaching recitation. The chosen reciter has no word-by-word timing.'**
  String wordRangeTeachingVoice(String reciter);

  /// No description provided for @wordRangeOtherVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice: {reciter} · {style}. The chosen reciter has no word-by-word timing here.'**
  String wordRangeOtherVoice(String reciter, String style);

  /// No description provided for @shareCardSend.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareCardSend;

  /// No description provided for @shareCardStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareCardStory;

  /// No description provided for @shareCardPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get shareCardPost;

  /// No description provided for @shareCardColourEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get shareCardColourEmerald;

  /// No description provided for @shareCardColourTurquoise.
  ///
  /// In en, this message translates to:
  /// **'Turquoise'**
  String get shareCardColourTurquoise;

  /// No description provided for @shareCardColourMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight blue'**
  String get shareCardColourMidnight;

  /// No description provided for @shareCardPart.
  ///
  /// In en, this message translates to:
  /// **'Picture {number} of {total}'**
  String shareCardPart(int number, int total);

  /// No description provided for @shareCardTooLong.
  ///
  /// In en, this message translates to:
  /// **'This text is too long for a picture. You can send it as text with a link.'**
  String get shareCardTooLong;

  /// No description provided for @shareCardSendText.
  ///
  /// In en, this message translates to:
  /// **'Send as text'**
  String get shareCardSendText;

  /// No description provided for @shareCardPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the picture…'**
  String get shareCardPreparing;

  /// No description provided for @shareCardFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be made. The text and the link can still be sent.'**
  String get shareCardFailed;

  /// No description provided for @shareSelection.
  ///
  /// In en, this message translates to:
  /// **'Share the selection'**
  String get shareSelection;

  /// No description provided for @shareCardFromAyah.
  ///
  /// In en, this message translates to:
  /// **'from ayah {reference}'**
  String shareCardFromAyah(String reference);

  /// No description provided for @shareCardFromAyahs.
  ///
  /// In en, this message translates to:
  /// **'from ayahs {reference}'**
  String shareCardFromAyahs(String reference);

  /// No description provided for @recitationCheck.
  ///
  /// In en, this message translates to:
  /// **'Recitation check'**
  String get recitationCheck;

  /// No description provided for @recitationStop.
  ///
  /// In en, this message translates to:
  /// **'Turn the microphone off'**
  String get recitationStop;

  /// No description provided for @recitationHint.
  ///
  /// In en, this message translates to:
  /// **'Tap and read aloud'**
  String get recitationHint;

  /// No description provided for @recitationNoticeHow.
  ///
  /// In en, this message translates to:
  /// **'Turn the microphone on and read aloud: the word you are reading is highlighted. If you skip a word or say another one, the highlight turns red and the phone vibrates; read the word rightly and the reading goes on.'**
  String get recitationNoticeHow;

  /// No description provided for @recitationNoticeVoice.
  ///
  /// In en, this message translates to:
  /// **'Your voice is recognised by Apple\'s speech recognition: on the device itself where it can, otherwise over the internet. IQRO does not keep the recording and does not send it to its own server. Next the system will ask for two permissions: speech recognition and the microphone.'**
  String get recitationNoticeVoice;

  /// No description provided for @recitationNoticeLimits.
  ///
  /// In en, this message translates to:
  /// **'The check covers the words, not tajweed or vowel marks.'**
  String get recitationNoticeLimits;

  /// No description provided for @recitationNoticeVoiceOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Your voice is heard by a program on the phone itself: the sound is sent nowhere and no internet is needed. IQRO does not keep the recording. If it cannot start on this phone, Google\'s speech recognition service listens instead, and the sound then goes to it.'**
  String get recitationNoticeVoiceOnDevice;

  /// No description provided for @recitationNoticeVoiceOnDeviceApple.
  ///
  /// In en, this message translates to:
  /// **'Your voice is heard by a program on the phone itself: the sound is sent nowhere and no internet is needed. IQRO does not keep the recording. Next the system will ask for the microphone permission. If the program cannot start on this phone, Apple\'s speech recognition listens instead: the system will also ask for the speech recognition permission, and the sound then goes to it, on the device itself where it can, otherwise over the internet.'**
  String get recitationNoticeVoiceOnDeviceApple;

  /// No description provided for @recitationNoticeLimitsOnDevice.
  ///
  /// In en, this message translates to:
  /// **'The check covers the words, letters and short vowels. Of tajweed, plain mistakes in ghunnah, ikhfa and iqlab, qalqalah, izhar, shaddah and madd; other rules are not checked yet. The program can be wrong and does not replace a teacher.'**
  String get recitationNoticeLimitsOnDevice;

  /// No description provided for @recitationNoticeStart.
  ///
  /// In en, this message translates to:
  /// **'Turn the microphone on'**
  String get recitationNoticeStart;

  /// No description provided for @recitationListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get recitationListening;

  /// No description provided for @recitationNotHearing.
  ///
  /// In en, this message translates to:
  /// **'I can\'t hear you. Read aloud and check the internet'**
  String get recitationNotHearing;

  /// No description provided for @recitationNotHearingOnDevice.
  ///
  /// In en, this message translates to:
  /// **'I can\'t hear you. Read aloud, closer to the phone'**
  String get recitationNotHearingOnDevice;

  /// No description provided for @recitationNotRecognised.
  ///
  /// In en, this message translates to:
  /// **'I can hear you, but the word was not recognised. Read it again'**
  String get recitationNotRecognised;

  /// No description provided for @recitationHintSkipped.
  ///
  /// In en, this message translates to:
  /// **'A word was left out. Read it'**
  String get recitationHintSkipped;

  /// No description provided for @recitationHintLetter.
  ///
  /// In en, this message translates to:
  /// **'Heard “{heard}” instead of “{expected}”'**
  String recitationHintLetter(String heard, String expected);

  /// No description provided for @recitationHintVowel.
  ///
  /// In en, this message translates to:
  /// **'Another vowel: heard {heard}, written {expected}'**
  String recitationHintVowel(String heard, String expected);

  /// No description provided for @recitationVowelFatha.
  ///
  /// In en, this message translates to:
  /// **'fatha'**
  String get recitationVowelFatha;

  /// No description provided for @recitationVowelKasra.
  ///
  /// In en, this message translates to:
  /// **'kasra'**
  String get recitationVowelKasra;

  /// No description provided for @recitationVowelDamma.
  ///
  /// In en, this message translates to:
  /// **'damma'**
  String get recitationVowelDamma;

  /// No description provided for @recitationHintGhunnah.
  ///
  /// In en, this message translates to:
  /// **'The ghunnah is too short: hold the nasal sound'**
  String get recitationHintGhunnah;

  /// No description provided for @recitationHintMadd.
  ///
  /// In en, this message translates to:
  /// **'The madd is too short: hold the vowel longer'**
  String get recitationHintMadd;

  /// No description provided for @recitationHintUnknown.
  ///
  /// In en, this message translates to:
  /// **'The word was not recognised. Read it again'**
  String get recitationHintUnknown;

  /// No description provided for @recitationHintIkhfa.
  ///
  /// In en, this message translates to:
  /// **'Ikhfa: the “n” is not said clearly here — hide it in the nose'**
  String get recitationHintIkhfa;

  /// No description provided for @recitationHintIqlab.
  ///
  /// In en, this message translates to:
  /// **'Iqlab: the “n” before “b” is read as a nasal “m”'**
  String get recitationHintIqlab;

  /// No description provided for @recitationHintQalqalah.
  ///
  /// In en, this message translates to:
  /// **'The qalqalah is missing: let the letter bounce'**
  String get recitationHintQalqalah;

  /// No description provided for @recitationHintShaddah.
  ///
  /// In en, this message translates to:
  /// **'Shaddah: the letter is not doubled'**
  String get recitationHintShaddah;

  /// No description provided for @recitationHintShaddahLetter.
  ///
  /// In en, this message translates to:
  /// **'The letter “{letter}” is doubled here (shaddah): hold it'**
  String recitationHintShaddahLetter(String letter);

  /// No description provided for @recitationHintMaddNatural.
  ///
  /// In en, this message translates to:
  /// **'A long vowel was read short: hold it for two counts'**
  String get recitationHintMaddNatural;

  /// No description provided for @recitationHintIzhar.
  ///
  /// In en, this message translates to:
  /// **'Izhar: the “n” is said short, not held'**
  String get recitationHintIzhar;

  /// No description provided for @recitationHintOmitted.
  ///
  /// In en, this message translates to:
  /// **'A sound or syllable of the word is left out'**
  String get recitationHintOmitted;

  /// No description provided for @recitationHintAdded.
  ///
  /// In en, this message translates to:
  /// **'There is an extra sound in the word'**
  String get recitationHintAdded;

  /// No description provided for @recitationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition is unavailable: the phone has no recognition service or the microphone is not allowed.'**
  String get recitationUnavailable;

  /// No description provided for @recitationDenied.
  ///
  /// In en, this message translates to:
  /// **'The microphone or speech recognition is not allowed in iPhone Settings.'**
  String get recitationDenied;

  /// No description provided for @recitationDictationOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on Dictation: Settings → General → Keyboard.'**
  String get recitationDictationOff;

  /// No description provided for @recitationMicBusy.
  ///
  /// In en, this message translates to:
  /// **'The microphone is busy in another app or unavailable.'**
  String get recitationMicBusy;

  /// No description provided for @recitationNoArabic.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition on this phone does not support Arabic.'**
  String get recitationNoArabic;

  /// No description provided for @recitationNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the speech recognition service. Check the internet.'**
  String get recitationNoNetwork;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything IQRO reminds you of, in one place'**
  String get notificationsSubtitle;

  /// No description provided for @notificationsMoreHint.
  ///
  /// In en, this message translates to:
  /// **'Prayer, adhan, Friday, review'**
  String get notificationsMoreHint;

  /// No description provided for @afterPrayerReadingSection.
  ///
  /// In en, this message translates to:
  /// **'Reading after prayer'**
  String get afterPrayerReadingSection;

  /// No description provided for @afterPrayerReadingSwitch.
  ///
  /// In en, this message translates to:
  /// **'Remind me of the plan'**
  String get afterPrayerReadingSwitch;

  /// No description provided for @afterPrayerReadingHint.
  ///
  /// In en, this message translates to:
  /// **'The prayer notification says how many pages to read after it. The same switch as on the site.'**
  String get afterPrayerReadingHint;

  /// No description provided for @afterPrayerReadingPagesOnly.
  ///
  /// In en, this message translates to:
  /// **'Works when the daily goal is in pages.'**
  String get afterPrayerReadingPagesOnly;

  /// No description provided for @fridaySection.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get fridaySection;

  /// No description provided for @occasionFridayKahf.
  ///
  /// In en, this message translates to:
  /// **'Surah al-Kahf'**
  String get occasionFridayKahf;

  /// No description provided for @occasionFridayKahfHint.
  ///
  /// In en, this message translates to:
  /// **'On Friday, an hour after sunrise'**
  String get occasionFridayKahfHint;

  /// No description provided for @occasionFridayLastHour.
  ///
  /// In en, this message translates to:
  /// **'The last hour before Maghrib'**
  String get occasionFridayLastHour;

  /// No description provided for @occasionFridayLastHourHint.
  ///
  /// In en, this message translates to:
  /// **'A time when du‘a is answered · an hour before Maghrib'**
  String get occasionFridayLastHourHint;

  /// No description provided for @salawatSection.
  ///
  /// In en, this message translates to:
  /// **'Salawat upon the Prophet ﷺ'**
  String get salawatSection;

  /// No description provided for @occasionFridaySalawat.
  ///
  /// In en, this message translates to:
  /// **'Every hour on Friday'**
  String get occasionFridaySalawat;

  /// No description provided for @occasionFridaySalawatHint.
  ///
  /// In en, this message translates to:
  /// **'From Fajr to Maghrib: a short salawat and a vibration'**
  String get occasionFridaySalawatHint;

  /// No description provided for @occasionNextAt.
  ///
  /// In en, this message translates to:
  /// **'Next: {time}'**
  String occasionNextAt(String time);

  /// No description provided for @occasionNextNone.
  ///
  /// In en, this message translates to:
  /// **'The next one is not planned yet'**
  String get occasionNextNone;

  /// No description provided for @phoneNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Phone notification settings'**
  String get phoneNotificationSettings;

  /// No description provided for @phoneNotificationSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Sound, banners, Do Not Disturb'**
  String get phoneNotificationSettingsHint;

  /// No description provided for @moreContactSection.
  ///
  /// In en, this message translates to:
  /// **'Get in touch'**
  String get moreContactSection;

  /// No description provided for @moreAppSection.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get moreAppSection;

  /// No description provided for @contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactUs;

  /// No description provided for @contactUsHint.
  ///
  /// In en, this message translates to:
  /// **'A question, a mistake or a wish'**
  String get contactUsHint;

  /// No description provided for @contactSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Write to us by email. Once you sign in, you can write right in the app.'**
  String get contactSheetBody;

  /// No description provided for @contactByEmail.
  ///
  /// In en, this message translates to:
  /// **'Write an email'**
  String get contactByEmail;

  /// No description provided for @contactSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to write in the app'**
  String get contactSignIn;

  /// No description provided for @followUs.
  ///
  /// In en, this message translates to:
  /// **'Follow us'**
  String get followUs;

  /// No description provided for @followUsHint.
  ///
  /// In en, this message translates to:
  /// **'Telegram, Instagram, YouTube and more'**
  String get followUsHint;

  /// No description provided for @socialSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'IQRO on social media'**
  String get socialSheetTitle;

  /// No description provided for @socialSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Follow us to hear IQRO news first.'**
  String get socialSheetBody;

  /// No description provided for @socialUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The list could not be loaded. Check the internet.'**
  String get socialUnavailable;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate IQRO'**
  String get rateApp;

  /// No description provided for @rateAppHintAndroid.
  ///
  /// In en, this message translates to:
  /// **'A review on Google Play'**
  String get rateAppHintAndroid;

  /// No description provided for @rateAppHintIos.
  ///
  /// In en, this message translates to:
  /// **'A review on the App Store'**
  String get rateAppHintIos;

  /// No description provided for @quranSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search the Quran'**
  String get quranSearchTitle;

  /// No description provided for @quranSearchHint.
  ///
  /// In en, this message translates to:
  /// **'A word from an ayah or its translation'**
  String get quranSearchHint;

  /// No description provided for @quranSearchIntro.
  ///
  /// In en, this message translates to:
  /// **'Type a word in Arabic or in the language of your translation to see the ayahs that have it. A number like “2:255” or the name of a surah opens the place at once.'**
  String get quranSearchIntro;

  /// No description provided for @quranSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Check the spelling or try another word.'**
  String get quranSearchEmpty;

  /// No description provided for @quranSearchCount.
  ///
  /// In en, this message translates to:
  /// **'Ayahs found: {count}'**
  String quranSearchCount(int count);

  /// No description provided for @quranSearchMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get quranSearchMore;

  /// No description provided for @quranSearchOffline.
  ///
  /// In en, this message translates to:
  /// **'Search needs the internet. Check the connection and try again.'**
  String get quranSearchOffline;

  /// No description provided for @quiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get quiz;

  /// No description provided for @quizHint.
  ///
  /// In en, this message translates to:
  /// **'Test yourself on course topics'**
  String get quizHint;

  /// No description provided for @quizOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get quizOther;

  /// No description provided for @quizQuestionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} question} other{{count} questions}}'**
  String quizQuestionCount(num count);

  /// No description provided for @quizBest.
  ///
  /// In en, this message translates to:
  /// **'Best result: {correct} of {total}'**
  String quizBest(int correct, int total);

  /// No description provided for @quizMistakes.
  ///
  /// In en, this message translates to:
  /// **'Mistakes: {count}'**
  String quizMistakes(int count);

  /// No description provided for @quizStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get quizStart;

  /// No description provided for @quizRepeatMistakes.
  ///
  /// In en, this message translates to:
  /// **'Repeat mistakes ({count})'**
  String quizRepeatMistakes(int count);

  /// No description provided for @quizQuestionOf.
  ///
  /// In en, this message translates to:
  /// **'Question {number} of {total}'**
  String quizQuestionOf(int number, int total);

  /// No description provided for @quizCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get quizCorrect;

  /// No description provided for @quizWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get quizWrong;

  /// No description provided for @quizYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'your answer'**
  String get quizYourAnswer;

  /// No description provided for @quizRightAnswer.
  ///
  /// In en, this message translates to:
  /// **'correct answer'**
  String get quizRightAnswer;

  /// No description provided for @quizSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String quizSource(String source);

  /// No description provided for @quizLessonLink.
  ///
  /// In en, this message translates to:
  /// **'More in the topic “{title}” →'**
  String quizLessonLink(String title);

  /// No description provided for @quizNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get quizNext;

  /// No description provided for @quizShowResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get quizShowResult;

  /// No description provided for @quizScore.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total}'**
  String quizScore(int correct, int total);

  /// No description provided for @quizMistakesTitle.
  ///
  /// In en, this message translates to:
  /// **'Mistakes'**
  String get quizMistakesTitle;

  /// No description provided for @quizAllCorrect.
  ///
  /// In en, this message translates to:
  /// **'All answers are correct'**
  String get quizAllCorrect;

  /// No description provided for @quizRetake.
  ///
  /// In en, this message translates to:
  /// **'Take again'**
  String get quizRetake;

  /// No description provided for @quizAllQuizzes.
  ///
  /// In en, this message translates to:
  /// **'All quizzes'**
  String get quizAllQuizzes;

  /// No description provided for @quizBackToCourse.
  ///
  /// In en, this message translates to:
  /// **'Back to the course'**
  String get quizBackToCourse;

  /// No description provided for @quizCourse.
  ///
  /// In en, this message translates to:
  /// **'Course “{title}”'**
  String quizCourse(String title);

  /// No description provided for @quizCheckYourself.
  ///
  /// In en, this message translates to:
  /// **'Test yourself'**
  String get quizCheckYourself;

  /// No description provided for @quizOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet — saved quizzes are shown'**
  String get quizOfflineBanner;

  /// No description provided for @quizEmpty.
  ///
  /// In en, this message translates to:
  /// **'New quizzes will appear here.'**
  String get quizEmpty;

  /// No description provided for @quizOfflineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved quizzes yet. Open this section online and the quizzes will stay on the phone.'**
  String get quizOfflineEmpty;

  /// No description provided for @quizLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load quizzes'**
  String get quizLoadFailed;

  /// No description provided for @quizUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This quiz is not available'**
  String get quizUnavailable;

  /// No description provided for @quizUpdateAppMessage.
  ///
  /// In en, this message translates to:
  /// **'This quiz needs a newer version of IQRO.'**
  String get quizUpdateAppMessage;

  /// No description provided for @coursesChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number} · {title}'**
  String coursesChapter(int number, String title);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'ru', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
