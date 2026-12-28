// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String homePrayerIn(String time) {
    return 'بعد $time';
  }

  @override
  String get homeSavedHint => 'الآيات والأدعية المحفوظة';

  @override
  String get homeDownloads => 'التنزيلات';

  @override
  String get homeSections => 'الأقسام';

  @override
  String get homeAllSections => 'كل الأقسام';

  @override
  String get homeReadingPractice => 'تدريب التلاوة';

  @override
  String get bookmarks => 'العلامات المرجعية';

  @override
  String get emptyBookmarks =>
      'لا توجد علامات مرجعية بعد. احفظ آية باستخدام رمز العلامة المرجعية في المصحف.';

  @override
  String get bookmarksLoadError => 'تعذر تحميل العلامات المرجعية';

  @override
  String get notes => 'ملاحظات';

  @override
  String get emptyNotes => 'لا توجد ملاحظات بعد. أضف ملاحظة إلى آية في المصحف.';

  @override
  String get addNote => 'إضافة ملاحظة';

  @override
  String get editNote => 'تعديل الملاحظة';

  @override
  String get noteHint => 'اكتب ملاحظة حول هذه الآية';

  @override
  String get noteLabel => 'ملاحظتك';

  @override
  String noteWordCount(int count) {
    return 'عدد الكلمات: $count';
  }

  @override
  String get removeNote => 'حذف الملاحظة';

  @override
  String get noteSaved => 'تم حفظ الملاحظة';

  @override
  String get noteRemoved => 'تم حذف الملاحظة';

  @override
  String get highlightAyah => 'تمييز';

  @override
  String get chooseHighlightColor => 'اختر لون التمييز';

  @override
  String get highlightColorEmerald => 'زمردي';

  @override
  String get highlightColorYellow => 'أصفر';

  @override
  String get highlightColorPink => 'وردي';

  @override
  String get highlightColorLime => 'ليموني';

  @override
  String get highlightColorBlue => 'أزرق';

  @override
  String get highlightColorLavender => 'لافندر';

  @override
  String get removeHighlight => 'إزالة التمييز';

  @override
  String get removeHighlightWithNote => 'ستُحذف ملاحظة هذه الآية أيضًا.';

  @override
  String get highlightRemoved => 'أُزيل التمييز';

  @override
  String get repeatSelectedAyah => 'تكرار الآية المحددة';

  @override
  String get copyAyah => 'نسخ الآية';

  @override
  String get shareAyah => 'مشاركة الآية';

  @override
  String get copied => 'تم نسخ الآية';

  @override
  String get copyAyahFailed => 'تعذّر نسخ الآية';

  @override
  String get mushafFitWidth => 'ملاءمة العرض';

  @override
  String get mushafFitPage => 'الصفحة كاملة';

  @override
  String get checkMushafUpdates => 'التحقق من التحديثات';

  @override
  String get mushafUpToDate => 'المصحف المحمّل محدّث';

  @override
  String get updateMushaf => 'تحديث المصحف';

  @override
  String updateMushafConfirmation(String size) {
    return 'تنزيل الصفحات المحدّثة ($size). سيبقى المصحف الحالي متاحًا حتى اكتمال تنزيل الحزمة الجديدة والتحقق منها.';
  }

  @override
  String get hijriCalendar => 'التقويم الهجري';

  @override
  String get hijriMethod => 'أم القرى · دون إنترنت';

  @override
  String get hijriDisclaimer =>
      'قد تختلف التواريخ الحسابية عن رؤية الهلال المحلية. تحقّق من بداية رمضان والعيدين لدى الجهات المعتمدة في بلدك. يبدأ اليوم الهجري عند غروب شمس اليوم المدني السابق.';

  @override
  String get hijriAdjustment => 'تصحيح التاريخ';

  @override
  String get hijriAdjustmentHint =>
      'اضبط التاريخ وفق التقويم المعتمد محلياً. يسري التصحيح على التقويم كله.';

  @override
  String get hijriSources => 'المراجع والمصادر';

  @override
  String get hijriNoEvents => 'لا توجد علامات خاصة لهذا اليوم.';

  @override
  String get hijriUnavailable =>
      'التاريخ خارج نطاق التقويم المدعوم (١٩٣٧–٢٠٧٧).';

  @override
  String get hijriToday => 'اليوم هجرياً';

  @override
  String get hijriCivilDate => 'التاريخ المدني';

  @override
  String get hijriSunsetDate => 'التاريخ وفق المغرب المحلي';

  @override
  String get hijriCivilHint =>
      'عند غياب وقت المغرب لليوم يُعرض تاريخ اليوم المدني.';

  @override
  String get hijriYearSuffix => 'هـ';

  @override
  String get hijriEventHint =>
      'هذه علامات مرجعية وليست فتوى شخصية. لا تُعرض أيام العيد كأيام صيام تطوع، وللحجاج أحكام خاصة بيوم عرفة.';

  @override
  String get appLicenses => 'تراخيص المكونات';

  @override
  String hijriMonthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'محرم',
      'm2': 'صفر',
      'm3': 'ربيع الأول',
      'm4': 'ربيع الآخر',
      'm5': 'جمادى الأولى',
      'm6': 'جمادى الآخرة',
      'm7': 'رجب',
      'm8': 'شعبان',
      'm9': 'رمضان',
      'm10': 'شوال',
      'm11': 'ذو القعدة',
      'm12': 'ذو الحجة',
      'other': 'هجري',
    });
    return '$_temp0';
  }

  @override
  String hijriEventName(String event) {
    String _temp0 = intl.Intl.selectLogic(event, {
      'ramadan': 'رمضان',
      'eidFitr': 'عيد الفطر',
      'arafah': 'يوم عرفة',
      'eidAdha': 'عيد الأضحى',
      'tashriq': 'أيام التشريق',
      'ashura': 'عاشوراء',
      'whiteDays': 'الأيام البيض · ١٣–١٥',
      'lastTenNights': 'العشر الأواخر من رمضان',
      'other': 'تاريخ مميز',
    });
    return '$_temp0';
  }

  @override
  String get appName => 'إقرأ';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navQuran => 'القرآن';

  @override
  String get navPlan => 'الخطة';

  @override
  String get navAudio => 'الصوت';

  @override
  String get navMore => 'المزيد';

  @override
  String get back => 'رجوع';

  @override
  String get open => 'فتح';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get close => 'إغلاق';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get newsTitle => 'ما الجديد';

  @override
  String get newsDescription => 'قرّاء جدد وميزات ومحتوى على الموقع والتطبيق.';

  @override
  String get newsEmpty => 'لا توجد أخبار بعد.';

  @override
  String get newsLoadMore => 'عرض المزيد';

  @override
  String get newsLoadError => 'تعذّر تحميل الأخبار. حاول لاحقًا.';

  @override
  String get newsAll => 'الكل';

  @override
  String get newsFilterLabel => 'نوع الخبر';

  @override
  String get newsFilterReciter => 'القرّاء';

  @override
  String get newsFilterFeature => 'الميزات';

  @override
  String get newsFilterContent => 'المحتوى';

  @override
  String get newsFilterAppRelease => 'التطبيق';

  @override
  String get newsFilterGeneral => 'عام';

  @override
  String get newsKindReciter => 'قارئ جديد';

  @override
  String get newsKindFeature => 'ما الجديد';

  @override
  String get newsKindAppRelease => 'إصدار جديد';

  @override
  String get newsKindContent => 'محتوى جديد';

  @override
  String get newsKindGeneral => 'إعلان';

  @override
  String get newsUnread => 'غير مقروء';

  @override
  String get newsHowTo => 'طريقة الاستخدام';

  @override
  String get newsMore => 'التفاصيل';

  @override
  String get newsPrevious => 'السابق';

  @override
  String get newsNext => 'التالي';

  @override
  String newsCounter(int current, int total) {
    return '$current من $total';
  }

  @override
  String newsBubble(int count) {
    return 'جديد: $count. افتح';
  }

  @override
  String get continueLabel => 'متابعة';

  @override
  String get done => 'تم';

  @override
  String get namesOfAllah => 'أسماء الله الحسنى';

  @override
  String get namesSoonTitle => 'القسم قيد الإعداد';

  @override
  String get namesSoonText =>
      'تُراجَع قائمة الأسماء على الكتب، وستظهر هنا قريبًا.';

  @override
  String get namesSound => 'الصوت';

  @override
  String get namesLabelsGroup => 'الكتابة والصوت';

  @override
  String get namesLabelsLocale => 'عربي';

  @override
  String get namesSeen => 'تمّ المرور';

  @override
  String namesSeenCount(int seen, int total) {
    return '$seen من $total';
  }

  @override
  String get namesWheelLabel => 'عجلة الأسماء: السهمان الأيمن والأيسر';

  @override
  String get namesNext => 'الاسم التالي';

  @override
  String get namesOpenCard => 'افتح البطاقة';

  @override
  String get namesHint =>
      'أدر العجلة بإصبعك. اللمس في الوسط ينتقل إلى الاسم التالي. المس الاسم تحت العجلة لفتح بطاقته.';

  @override
  String namesCardNumber(int number, int total) {
    return 'الاسم $number من $total';
  }

  @override
  String get namesListen => 'استمع';

  @override
  String get namesStop => 'إيقاف';

  @override
  String get namesLearned => 'تمّ الحفظ';

  @override
  String get namesMarkLearned => 'علِّمه محفوظًا';

  @override
  String get namesNoRecording =>
      'التسجيل غير متاح الآن. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get namesTafsir => 'الشرح';

  @override
  String namesSource(String source) {
    return 'المصدر: $source';
  }

  @override
  String get namesInQuran => 'في القرآن';

  @override
  String namesListSource(String source) {
    return 'قائمة الأسماء: $source';
  }

  @override
  String get namesPrevious => 'السابق';

  @override
  String get namesFollowing => 'التالي';

  @override
  String get soon => 'قريبًا';

  @override
  String get search => 'بحث';

  @override
  String get settings => 'الإعدادات';

  @override
  String get welcomeTitle => 'ورد يومي بهدوء';

  @override
  String get welcomeBody =>
      'اقرأ واستمع وحافظ على إيقاعك في تطبيق واحد خاص ومركّز.';

  @override
  String get chooseLanguage => 'اختر اللغة';

  @override
  String get chooseGoal => 'ما الذي تريد التركيز عليه؟';

  @override
  String get goalReading => 'القراءة اليومية';

  @override
  String get goalMemorization => 'الحفظ';

  @override
  String get goalPrayer => 'مواقيت الصلاة';

  @override
  String get goalDua => 'الدعاء';

  @override
  String get dailyNorm => 'اختر وردًا يوميًا مناسبًا';

  @override
  String get minutes => 'دقائق';

  @override
  String get pages => 'صفحات';

  @override
  String get ayahs => 'آيات';

  @override
  String get startAsGuest => 'ابدأ بخصوصية';

  @override
  String get guestNote =>
      'يبدأ حفظ تقدمك على هذا الجهاز، ويمكنك ربط حساب لاحقًا.';

  @override
  String get greeting => 'السلام عليكم';

  @override
  String get continueReading => 'متابعة القراءة';

  @override
  String get read => 'اقرأ';

  @override
  String get nextPrayer => 'الصلاة التالية';

  @override
  String get yourRhythm => 'إيقاعك';

  @override
  String get today => 'اليوم';

  @override
  String get openPlan => 'فتح الخطة';

  @override
  String get calmPace => 'وتيرة هادئة';

  @override
  String get afterPrayer => 'بعد الصلاة';

  @override
  String get memorization => 'الحفظ';

  @override
  String get recentReciter => 'القارئ الأخير';

  @override
  String get duaOfDay => 'دعاء اليوم';

  @override
  String get readingAsGuest => 'تقرأ كضيف';

  @override
  String get guestSyncHint => 'سجّل الدخول للمتابعة على جهاز آخر';

  @override
  String get quranSubtitle => 'مصحف المدينة · حفص';

  @override
  String get alFatiha => 'الفاتحة';

  @override
  String get textMode => 'التفسير';

  @override
  String get mushafMode => 'المصحف';

  @override
  String get mushafNightOn => 'الوضع الليلي';

  @override
  String get mushafNightOff => 'الصفحة الفاتحة';

  @override
  String get readerPlainText => 'النص العربي';

  @override
  String get readerSwipeHint => 'اسحب يمينًا للنص العربي ويسارًا للمصحف';

  @override
  String readerPlainTextPlace(String ayah, String page) {
    return 'الآية $ayah · ص $page';
  }

  @override
  String get selectedMushaf => 'المصحف المختار';

  @override
  String get chooseMushaf => 'اختر المصحف';

  @override
  String get mushafCatalogEmpty => 'لم يتم تحميل المصاحف بعد';

  @override
  String get mushafPreviewDescription => 'حفص · تنسيق IQRO · نسخة تجريبية';

  @override
  String get mushafPublishedDescription => 'حفص · القراءة مع الإنترنت وبدونه';

  @override
  String get mushafPickerHint => 'اضغط على الصفحة لمعاينتها عن قرب';

  @override
  String get mushafMakePrimary => 'اجعله المصحف الأساسي';

  @override
  String get mushafIsPrimary => 'المصحف الأساسي';

  @override
  String get mushafTextDescription => 'نص واضح متكيف مع الشاشة';

  @override
  String get mushafWebOnly => 'هذا الخط متاح حاليًا في نسخة الويب فقط';

  @override
  String get mushafUnavailable => 'هذا الخيار غير متاح مؤقتًا من المصدر';

  @override
  String get mushafCachedDescription =>
      'يُحمّل عند الفتح أول مرة · ثم يتاح دون اتصال';

  @override
  String get mushafLoading => 'جارٍ تحميل الصفحة والخط الرسمي…';

  @override
  String get mushafFontError =>
      'تعذر فتح الخط الرسمي. حاول مرة أخرى عند الاتصال بالإنترنت.';

  @override
  String get mushafOfflineMissing =>
      'لم تُحفظ هذه الصفحة على الجهاز بعد. اتصل بالإنترنت وحاول مرة أخرى.';

  @override
  String get continueSaved => 'متابعة من الموضع المحفوظ';

  @override
  String get surahs => 'السور';

  @override
  String get juz => 'الجزء';

  @override
  String get hizb => 'الحزب';

  @override
  String get rubElHizb => 'ربع الحزب';

  @override
  String rubMarkJuz(String number) {
    return 'الجزء $number';
  }

  @override
  String rubMarkHizb(String number) {
    return 'الحزب $number';
  }

  @override
  String rubMarkQuarter(String number) {
    return 'ربع الحزب $number';
  }

  @override
  String rubMarkHalf(String number) {
    return 'نصف الحزب $number';
  }

  @override
  String rubMarkThreeQuarters(String number) {
    return 'ثلاثة أرباع الحزب $number';
  }

  @override
  String get page => 'الصفحة';

  @override
  String get surah => 'السورة';

  @override
  String get ayah => 'الآية';

  @override
  String get quickJump => 'انتقال سريع';

  @override
  String get navigation => 'التنقل';

  @override
  String get meccan => 'مكية';

  @override
  String get medinan => 'مدنية';

  @override
  String get noQuranData => 'فهرس القرآن غير متاح';

  @override
  String get quranTextNotDownloaded => 'لم يُنزَّل نص القرآن بعد';

  @override
  String get quranTextDownloadsItself =>
      'اتصل بالإنترنت وسيُنزَّل النص تلقائيًا، ثم تُفتح كل سورة دون اتصال.';

  @override
  String get offlineUsingCache => 'غير متصل — نعرض المحتوى المحفوظ';

  @override
  String get readerSettings => 'إعدادات القراءة';

  @override
  String get textAppearance => 'تنسيق النص';

  @override
  String get arabicTextSize => 'حجم النص العربي';

  @override
  String get lineSpacing => 'تباعد الأسطر';

  @override
  String get ayahSpacing => 'المسافة بين الآيات';

  @override
  String get focusMode => 'وضع التركيز';

  @override
  String get focusModeDescription => 'إخفاء الشريط العلوي والتلميحات الإضافية';

  @override
  String get exitFocusMode => 'الخروج من وضع التركيز';

  @override
  String get translation => 'الترجمة';

  @override
  String get tafsir => 'التفسير';

  @override
  String get loadOnDemand => 'التحميل عند الطلب';

  @override
  String get translationUnavailable =>
      'لا توجد ترجمة معتمدة متصلة لهذه اللغة بعد.';

  @override
  String get tafsirUnavailable => 'يتاح التفسير بعد اختيار نسخة معتمدة.';

  @override
  String get tafsirShowAll => 'قراءة الكل';

  @override
  String get tafsirCollapse => 'طيّ';

  @override
  String tafsirRangeTitle(int from, int to) {
    return 'تفسير الآيات $from–$to';
  }

  @override
  String tafsirSharedNote(int from, int to, int ayah) {
    return 'تفسير الآيات $from–$to — انظر الآية $ayah';
  }

  @override
  String get bookmarkAdded => 'أُضيف إلى المفضلة';

  @override
  String get bookmarkRemoved => 'تمت إزالة العلامة';

  @override
  String get listen => 'استمع';

  @override
  String get tapForControls => 'اضغط لإظهار المشغّل والأدوات';

  @override
  String get zoom => 'التكبير';

  @override
  String get listenPage => 'استمع إلى الصفحة الحالية';

  @override
  String get audioTitle => 'استمع إلى القرآن';

  @override
  String get chooseReciter => 'اختر القارئ';

  @override
  String get allReciters => 'جميع القراء';

  @override
  String get recitationStyle => 'نمط التلاوة';

  @override
  String get chooseRecitationStyle => 'اختر نمط التلاوة';

  @override
  String get styleMurattal => 'مرتل';

  @override
  String get styleMujawwad => 'مجود';

  @override
  String get styleMuallim => 'معلّم';

  @override
  String get styleKidsRepeat => 'للأطفال مع التكرار';

  @override
  String get refreshReciters => 'تحديث قائمة القراء';

  @override
  String get recitersUpdated => 'تم تحديث قائمة القراء';

  @override
  String get recitersRefreshFailed =>
      'تعذر تحديث القائمة. يتم عرض البيانات المحفوظة.';

  @override
  String get noAudio => 'لا يوجد تسجيل صوتي متاح';

  @override
  String get searchReciters => 'ابحث عن قارئ';

  @override
  String get reciterNotFound => 'لم يُعثر على قارئ';

  @override
  String get fullReciterHint => 'متاح أيضًا في المصحف والحفظ';

  @override
  String showAllReciters(int count) {
    return 'عرض الكل: $count';
  }

  @override
  String get nowPlaying => 'يُشغّل الآن';

  @override
  String get mushafReciter => 'قارئ المصحف';

  @override
  String get play => 'تشغيل';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get previousSurah => 'السورة السابقة';

  @override
  String get nextSurah => 'السورة التالية';

  @override
  String get previousAyah => 'الآية السابقة';

  @override
  String get nextAyah => 'الآية التالية';

  @override
  String get nextSurahHint => 'اسحب للأعلى أو اضغط';

  @override
  String nextSurahRelease(String number) {
    return 'اترك لفتح السورة $number';
  }

  @override
  String get quranEnd => 'خاتمة القرآن';

  @override
  String quranEndNote(String surah) {
    return 'هذه آخر سورة — $surah. لا سورة بعدها.';
  }

  @override
  String get toSurahList => 'إلى قائمة السور';

  @override
  String get mediaBack10 => 'رجوع 10 ثوانٍ';

  @override
  String get mediaForward10 => 'تقديم 10 ثوانٍ';

  @override
  String mediaSpeed(String speed) {
    return 'السرعة $speed×';
  }

  @override
  String get speed => 'السرعة';

  @override
  String get audioQuality => 'جودة الصوت';

  @override
  String get playerBackground => 'خلفية المشغل';

  @override
  String get qualityAutomatic => 'تلقائي';

  @override
  String get qualityEconomy => 'توفير البيانات';

  @override
  String get qualityStandard => 'قياسية';

  @override
  String get qualityHigh => 'عالية';

  @override
  String audioBitrate(int bitrate) {
    return '$bitrate كيلوبت/ث';
  }

  @override
  String get range => 'النطاق';

  @override
  String get sleepTimer => 'مؤقت النوم';

  @override
  String get repeat => 'التكرار';

  @override
  String get repeatOff => 'التكرار متوقف';

  @override
  String get repeatOn => 'التكرار مفعّل';

  @override
  String get off => 'متوقف';

  @override
  String get backgroundPlayback => 'التشغيل في الخلفية وأدوات شاشة القفل';

  @override
  String get dailyPlan => 'خطة اليوم';

  @override
  String get dailyGoal => 'الهدف اليومي';

  @override
  String get completed => 'تم';

  @override
  String get remaining => 'المتبقي';

  @override
  String get history => 'السجل';

  @override
  String get manualEntry => 'إضافة قراءة';

  @override
  String get addPages => 'إضافة صفحات';

  @override
  String get afterPrayerPlan => 'خطة ما بعد الصلاة';

  @override
  String get prayer => 'مواقيت الصلاة';

  @override
  String get calculationMethod => 'طريقة الحساب';

  @override
  String prayerMethodSuggestion(String recommended, String current) {
    return 'الطريقة المعتادة لهذا المكان هي «$recommended». المختارة الآن «$current».';
  }

  @override
  String get prayerMethodSuggestionAccept => 'تحويل';

  @override
  String get prayerMethodSuggestionKeep => 'إبقاء اختياري';

  @override
  String get prayerMethodAuto =>
      'اختيرت الطريقة بحسب بلد مكانك. يمكنك اختيار غيرها وسيُحفظ اختيارك.';

  @override
  String prayerMethodRecommended(String name) {
    return '$name · موصى بها هنا';
  }

  @override
  String get prayerCalculationSettings => 'إعدادات حساب الصلاة';

  @override
  String get prayerSettingsDefault => 'العصر القياسي · بلا تعديلات يدوية';

  @override
  String get prayerAdjustedTimes => 'أوقات معدّلة';

  @override
  String get savedOnDevice => 'تم الحفظ على هذا الجهاز';

  @override
  String get prayerSettingsSyncPending =>
      'تعمل الإعدادات دون اتصال وستتم مزامنتها مع حسابك عند عودة الشبكة.';

  @override
  String get asrCalculation => 'حساب العصر';

  @override
  String get asrStandard => 'قياسي';

  @override
  String get asrHanafi => 'حنفي';

  @override
  String get asrStandardHint =>
      'معامل الظل 1، ويُستخدم في المذاهب الشافعي والمالكي والحنبلي.';

  @override
  String get asrHanafiHint => 'معامل الظل 2، ويُستخدم في المذهب الحنفي.';

  @override
  String get manualPrayerAdjustments => 'تعديلات الوقت اليدوية';

  @override
  String get manualPrayerAdjustmentsHint =>
      'أضف أو اطرح الدقائق فقط لمطابقة تقويم محلي موثوق.';

  @override
  String get advancedCalculationRules => 'القواعد المتقدمة';

  @override
  String get highLatitudeRule => 'قاعدة خطوط العرض العليا';

  @override
  String get polarResolution => 'معالجة الدائرة القطبية';

  @override
  String get middleOfNight => 'منتصف الليل';

  @override
  String get seventhOfNight => 'سُبع الليل';

  @override
  String get twilightAngle => 'زاوية الشفق';

  @override
  String get noPolarSubstitution => 'دون استبدال';

  @override
  String get nearestLatitude => 'أقرب خط عرض';

  @override
  String get nearestDay => 'أقرب يوم';

  @override
  String get sunrise => 'الشروق';

  @override
  String get decrease => 'إنقاص';

  @override
  String get increase => 'زيادة';

  @override
  String get currentLocation => 'الموقع الحالي';

  @override
  String get locationNotSelected => 'لم يتم اختيار الموقع';

  @override
  String get cityFallbackHint => 'استخدم موقع الجهاز أو اختر مدينة';

  @override
  String get chooseCity => 'اختيار مدينة';

  @override
  String get chooseCityInstead => 'اختيار مدينة بدلًا من ذلك';

  @override
  String get cityFallbackDescription =>
      'المدينة خيار احتياطي خاص محفوظ على الجهاز عند تعذر الموقع الدقيق.';

  @override
  String get searchCity => 'البحث عن مدينة';

  @override
  String get cityNotFound => 'لم يتم العثور على مدينة مطابقة';

  @override
  String get qibla => 'القبلة';

  @override
  String get qiblaDirection => 'اتجاه القبلة';

  @override
  String get fromGeographicNorth => 'من الشمال الجغرافي';

  @override
  String get qiblaNorthHint =>
      'هذا اتجاه جغرافي وليس بوصلة مباشرة. حاذِ أعلى الهاتف مع الشمال أولًا ثم اتبع السهم.';

  @override
  String get qiblaNorth => 'ش';

  @override
  String get qiblaLiveHint =>
      'بوصلة الجهاز مفعّلة: أمسك الهاتف أفقيًا — يشير السهم إلى القبلة بالنسبة إلى أعلاه.';

  @override
  String get qiblaFacing => 'أنت متجه إلى القبلة';

  @override
  String get qiblaCalibrationNeeded => 'البوصلة تحتاج إلى معايرة';

  @override
  String get qiblaCalibrationHint =>
      'حرّك الهاتف في الهواء على شكل رقم ثمانية عدة مرات، بعيدًا عن المعادن والمغناطيس، بما في ذلك الأغطية المغناطيسية.';

  @override
  String get qiblaCompassUnavailable => 'البوصلة غير متاحة على هذا الجهاز.';

  @override
  String get prayerCalendar => 'تقويم الصلاة الشهري';

  @override
  String get prayerCalendarHint => 'جميع أوقات الشهر المحدد متاحة دون اتصال';

  @override
  String get prayerCalendarUnavailable => 'تعذّر حساب هذا الشهر';

  @override
  String get prayerCalendarNeedsLocation => 'اختر الموقع من شاشة الصلاة أولًا';

  @override
  String get previousMonth => 'الشهر السابق';

  @override
  String get nextMonth => 'الشهر التالي';

  @override
  String get prayerWidget => 'ويدجت أوقات الصلاة';

  @override
  String get prayerWidgetHint =>
      'الصلاة الحالية والوقت المتبقي حتى التالية ومواقيت اليوم على الشاشة الرئيسية، حتى بدون إنترنت';

  @override
  String get homeWidgets => 'أدوات الشاشة الرئيسية';

  @override
  String get planWidget => 'أداة خطة القراءة';

  @override
  String get planWidgetHint => 'الهدف اليومي والنخلة والقراءة بعد الصلاة';

  @override
  String get planWidgetEmpty => 'افتح الخطة في IQRO ليظهر هنا هدف اليوم';

  @override
  String get addPrayerWidget => 'إضافة الويدجت';

  @override
  String get homeWidgetAlreadyAdded =>
      'تمت إضافة الأداة بالفعل. تم تحديث بياناتها.';

  @override
  String get prayerWidgetPinRequested =>
      'اختر موضع ويدجت IQRO على الشاشة الرئيسية';

  @override
  String get prayerWidgetManualAndroid =>
      'اضغط مطولاً على مساحة فارغة في الشاشة الرئيسية، ثم افتح الويدجت واختر IQRO.';

  @override
  String get prayerWidgetManualIos =>
      'المس مطولاً مكاناً فارغاً في الشاشة الرئيسية، ثم اضغط «تعديل» ← «إضافة أداة» (في iOS 17 وما قبله اضغط +). ابحث عن IQRO وأضف الويدجت.';

  @override
  String get prayerWidgetNeedsLocation =>
      'اختر الموقع واحسب أوقات الصلاة أولاً';

  @override
  String get prayerLocationPrivacy =>
      'تُرسَل الإحداثيات إلى خادم IQRO لحساب أوقات الصلاة فقط: لا يحفظها الخادم، ولا تدخل في إحصاءات الاستخدام.';

  @override
  String get useMyLocation => 'استخدم موقعي';

  @override
  String get locationDenied =>
      'الوصول إلى الموقع متوقف. يمكنك تفعيله من إعدادات الجهاز.';

  @override
  String get locationServicesDisabled => 'خدمة الموقع متوقفة';

  @override
  String get locationServicesDisabledBody =>
      'فعّل خدمات الموقع ثم ارجع إلى IQRO ليُستأنف حساب أوقات الصلاة تلقائيًا.';

  @override
  String get locationPermissionRequired => 'يلزم السماح بالوصول إلى الموقع';

  @override
  String get locationPermissionRequiredBody =>
      'اسمح بالوصول مرة واحدة لحساب أوقات الصلاة. لا يحفظ خادم IQRO الإحداثيات.';

  @override
  String get locationUnavailable => 'تعذر تحديد الموقع';

  @override
  String get prayerCalculationFailed =>
      'تعذر حساب أوقات الصلاة. تحقق من طريقة الحساب وحاول مرة أخرى.';

  @override
  String get prayerUnavailable => 'لم تُحسب مواقيت الصلاة بعد';

  @override
  String get fajr => 'الفجر';

  @override
  String get dhuhr => 'الظهر';

  @override
  String get asr => 'العصر';

  @override
  String get maghrib => 'المغرب';

  @override
  String get isha => 'العشاء';

  @override
  String get memorizationTitle => 'تدريب الحفظ';

  @override
  String get memorizationCreatePlan => 'إنشاء خطة للحفظ';

  @override
  String get memorizationEditPlan => 'تعديل الخطة';

  @override
  String get memorizationPlanDescription =>
      'اختر السورة ونطاق الآيات والهدف اليومي ومدة التوقف والتلاوة. تتم مزامنة الخطة مع حسابك.';

  @override
  String get memorizationDailyRepetitions => 'التكرارات اليومية';

  @override
  String get memorizationPauseSeconds => 'التوقف بين التكرارات بالثواني';

  @override
  String get memorizationReciter => 'القارئ للتدريب';

  @override
  String get memorizationWithoutAudio => 'بدون صوت';

  @override
  String get memorizationSavePlan => 'حفظ الخطة';

  @override
  String get memorizationPlanSaved => 'تم حفظ خطة الحفظ';

  @override
  String get memorizationRangeInvalid => 'تحقق من بداية نطاق الآيات ونهايته';

  @override
  String get memorizationTodayCompleted => 'اكتمل هدف اليوم';

  @override
  String get memorizationRemaining => 'التكرارات المتبقية';

  @override
  String get repetitionTarget => 'التكرارات';

  @override
  String get again => 'مرة أخرى';

  @override
  String get hard => 'صعب';

  @override
  String get good => 'جيد';

  @override
  String get resetToday => 'إعادة ضبط اليوم';

  @override
  String get resetConfirm => 'هل تريد مسح نتيجة تكرارات اليوم فقط؟';

  @override
  String get dua => 'الدعاء';

  @override
  String get duaSubtitle => 'أدعية وأذكار من مصادر قابلة للتتبع';

  @override
  String get duaFavoritesSubtitle => 'الأدعية المحفوظة';

  @override
  String get duaDisplayOptions => 'ما يُعرض';

  @override
  String get duaShowTransliteration => 'النطق';

  @override
  String get duaShowTranslation => 'المعنى';

  @override
  String duaReferenceHisn(int number) {
    return 'حصن المسلم، رقم $number';
  }

  @override
  String duaReferenceQuran(String reference) {
    return 'القرآن، $reference';
  }

  @override
  String duaReferenceEntry(String source, int number) {
    return '$source، رقم $number';
  }

  @override
  String duaChapterNumber(int number) {
    return 'الباب $number';
  }

  @override
  String duaCounterRemaining(int count) {
    return 'المتبقي: $count';
  }

  @override
  String get duaAudioFailed => 'تعذر تشغيل الصوت';

  @override
  String duaCount(int count) {
    return 'عدد الأدعية: $count';
  }

  @override
  String get noDuaCategories => 'لا توجد فئات أدعية متاحة بعد';

  @override
  String get noDuaFound => 'لم يتم العثور على دعاء مطابق';

  @override
  String get duaSearchMinCharacters => 'أدخل حرفين على الأقل للبحث';

  @override
  String get duaUnavailable => 'هذا الدعاء غير متاح';

  @override
  String get cachedDuaWarning =>
      'يتم عرض نسخة محفوظة. سيتاح الصوت بعد التحقق من الإصدار الحالي.';

  @override
  String get duaAudio => 'صوت الدعاء';

  @override
  String get duaAudioStreaming => 'يلزم الاتصال بالإنترنت للاستماع';

  @override
  String get duaPractice => 'تدريب التكرار';

  @override
  String get duaPracticeHint =>
      'اضغط بعد كل قراءة. يبقى هذا العداد في هذه الشاشة فقط.';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get sourceAndVerification => 'المصدر والتحقق';

  @override
  String get sourceDeclared => 'المصدر مذكور';

  @override
  String get sourceUnavailable => 'تفاصيل المصدر غير متاحة';

  @override
  String get editoriallyVerified => 'تم التحقق تحريرياً';

  @override
  String get copyText => 'نسخ النص';

  @override
  String get textCopied => 'تم نسخ النص';

  @override
  String get shareDua => 'مشاركة الدعاء';

  @override
  String get shareReadInIqro => 'اقرأ في IQRO';

  @override
  String get duaReader => 'القارئ';

  @override
  String get practiceStage => 'المرحلة';

  @override
  String get markRepetition => 'تسجيل تكرار';

  @override
  String get author => 'المؤلف';

  @override
  String get translator => 'المترجم';

  @override
  String get reviewer => 'المراجع';

  @override
  String get sourceVersion => 'إصدار المصدر';

  @override
  String get sourceReference => 'المرجع';

  @override
  String get grade => 'الدرجة';

  @override
  String get rights => 'شروط الاستخدام';

  @override
  String get favorites => 'المفضلة';

  @override
  String get all => 'الكل';

  @override
  String get emptyFavorites => 'احفظ آية أو دعاء لتجده هنا.';

  @override
  String get account => 'الحساب';

  @override
  String get personalProfile => 'الملف الشخصي';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get invalidEmail => 'تحقق من البريد الإلكتروني.';

  @override
  String get verificationCode => 'رمز التحقق';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get googleContinue => 'المتابعة باستخدام Google';

  @override
  String get googleOrEmail => 'أو برمز يُرسل إلى بريدك';

  @override
  String googleSignedInAs(String email) {
    return 'سجّلت الدخول باسم $email';
  }

  @override
  String get verify => 'تحقق';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get accountSwitch => 'تبديل الحساب';

  @override
  String get accountSwitchHint =>
      'سجّل الخروج واختر حساب Google آخر أو بريدًا آخر';

  @override
  String get accountSwitchHintEmail => 'سجّل الخروج وادخل ببريد آخر';

  @override
  String get devices => 'الأجهزة';

  @override
  String get currentDevice => 'هذا الجهاز';

  @override
  String get noDevices => 'لم يتم العثور على أجهزة.';

  @override
  String get feedbackTitle => 'الملاحظات والتدقيق الديني';

  @override
  String get feedbackAccountHint =>
      'أبلغ عن مشكلة في النص أو الصوت أو أوقات الصلاة أو التطبيق.';

  @override
  String get feedbackSignInRequired => 'سجّل الدخول لإرسال طلب';

  @override
  String get ayahTimingsMissing => 'دون توقيت الآيات';

  @override
  String get surahPlaysWhole =>
      'لا توجد توقيتات للآيات لهذا القارئ في هذه السورة، لذا تُشغَّل السورة كاملة.';

  @override
  String get memorizationSurahUntimed =>
      'لا توجد توقيتات للآيات لهذا القارئ في هذه السورة. اختر قارئًا آخر للحفظ.';

  @override
  String get feedbackDescription =>
      'أبلغ هيئة التحرير الدينية عن أي خطأ في النص أو التوقيت أو حساب الصلاة.';

  @override
  String get feedbackCreate => 'إنشاء طلب';

  @override
  String get feedbackCategory => 'فئة الطلب';

  @override
  String get feedbackSubject => 'الموضوع';

  @override
  String get feedbackSubjectPlaceholder => 'وصف موجز';

  @override
  String get feedbackMessage => 'الرسالة';

  @override
  String get feedbackMessagePlaceholder => 'وصف تفصيلي للسؤال أو الملاحظة…';

  @override
  String get feedbackSend => 'إرسال الطلب';

  @override
  String get feedbackNone => 'لا توجد طلبات نشطة.';

  @override
  String feedbackTicket(String id) {
    return 'الطلب $id';
  }

  @override
  String feedbackTeam(String team) {
    return 'الفريق: $team';
  }

  @override
  String get feedbackNoMessages => 'لا توجد رسائل بعد.';

  @override
  String get feedbackAddMessage => 'إضافة رسالة';

  @override
  String get feedbackReplyPlaceholder => 'ردك إلى التحرير أو الدعم';

  @override
  String get feedbackSendMessage => 'إرسال الرسالة';

  @override
  String get feedbackReopen => 'إعادة الفتح';

  @override
  String get feedbackCloseTicket => 'إغلاق الطلب';

  @override
  String get feedbackCloseConfirmation =>
      'هل تريد إغلاق هذا الطلب؟ يمكنك إعادة فتحه لاحقًا.';

  @override
  String get feedbackNoFurtherActions => 'لا يمكن إرسال رسائل أخرى لهذا الطلب.';

  @override
  String get feedbackRequiredFields => 'أدخل الموضوع والرسالة.';

  @override
  String get feedbackRateLimited => 'طلبات كثيرة جدًا. حاول لاحقًا.';

  @override
  String get feedbackActionError => 'تعذر تنفيذ إجراء الطلب. حاول لاحقًا.';

  @override
  String get feedbackCategoryReligious => 'المحتوى الديني';

  @override
  String get feedbackCategoryLayout => 'صفحة المصحف أو التخطيط';

  @override
  String get feedbackCategoryAudio => 'الصوت أو التوقيت أو القارئ';

  @override
  String get feedbackCategoryAdvertisement => 'إعلان';

  @override
  String get feedbackCategoryTechnical => 'مشكلة تقنية';

  @override
  String get feedbackCategoryAccount => 'الحساب أو المزامنة';

  @override
  String get feedbackCategoryDonation => 'تبرع أو رابط خارجي';

  @override
  String get feedbackCategoryAccessibility => 'إمكانية الوصول أو الترجمة';

  @override
  String get feedbackCategoryGeneral => 'اقتراح عام';

  @override
  String get feedbackCategoryOther => 'أخرى';

  @override
  String get feedbackStatusNew => 'جديد';

  @override
  String get feedbackStatusTriaged => 'قيد الفرز';

  @override
  String get feedbackStatusProgress => 'قيد التنفيذ';

  @override
  String get feedbackStatusWaiting => 'بانتظار ردك';

  @override
  String get feedbackStatusResolved => 'تم الحل';

  @override
  String get feedbackStatusRejected => 'مرفوض';

  @override
  String get feedbackStatusDuplicate => 'مكرر';

  @override
  String get feedbackStatusClosed => 'مغلق';

  @override
  String get feedbackSupport => 'الدعم';

  @override
  String get feedbackYou => 'أنت';

  @override
  String get feedbackSystem => 'النظام';

  @override
  String get signOutConfirmation => 'هل تريد تسجيل الخروج من هذا الجهاز؟';

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String get syncHint =>
      'أرسل التغييرات المحلية واستقبل تحديثات أجهزتك الأخرى.';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get systemTheme => 'النظام';

  @override
  String get lightTheme => 'فاتح';

  @override
  String get darkTheme => 'داكن';

  @override
  String get shareApp => 'شارك إقرأ';

  @override
  String get shareTitle => 'ادعُ من تحب إلى إقرأ';

  @override
  String get shareBody =>
      'إقرأ — مدرّب لتلاوة القرآن: اقرأ بصوتك والتطبيق يتحقق من تلاوتك. ومعه التلاوات الصوتية ومواقيت الصلاة والأدعية والدورات.';

  @override
  String get shareButton => 'مشاركة التطبيق';

  @override
  String get copyLink => 'نسخ الرابط';

  @override
  String get linkCopied => 'تم نسخ الرابط';

  @override
  String get referralSummary => 'دعواتك';

  @override
  String get invited => 'المدعوون';

  @override
  String get qualified => 'المؤهلون';

  @override
  String get rewardBalance => 'رصيد المكافآت';

  @override
  String get referralRequiresAccount =>
      'يتاح رابط الدعوة الشخصي بعد تأكيد البريد الإلكتروني.';

  @override
  String get remoteCopy => 'تدير إقرأ نص الحملة';

  @override
  String get bundledCopy => 'يُستخدم نص المشاركة المضمّن';

  @override
  String get networkError => 'تعذر الاتصال بإقرأ';

  @override
  String get sessionExpired => 'انتهت الجلسة، وعملك دون اتصال محفوظ.';

  @override
  String get syncConflict => 'يوجد تقدم أحدث على جهازك الآخر.';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get offline => 'غير متصل';

  @override
  String get offlineMushaf => 'المصحف دون إنترنت';

  @override
  String get offlineMushafDescription =>
      'نزّل جميع الصفحات وخريطة الآيات. تُفحص الملفات قبل تفعيلها.';

  @override
  String get downloadForOffline => 'تنزيل';

  @override
  String get mushafDownloading => 'جارٍ تنزيل المصحف';

  @override
  String get mushafAvailableOffline => 'متاح دون إنترنت';

  @override
  String get mushafDownloadFailed =>
      'توقف التنزيل. يمكنك المتابعة من الموضع المحفوظ.';

  @override
  String get resumeDownload => 'متابعة';

  @override
  String get offlineAudio => 'الصوت دون إنترنت';

  @override
  String get offlineAudioDescription =>
      'نزّل السور الـ114 لهذه التلاوة. يُفحص كل ملف قبل تفعيله.';

  @override
  String get audioDownloading => 'جارٍ تنزيل الصوت';

  @override
  String get audioAvailableOffline => 'الصوت متاح دون إنترنت';

  @override
  String get audioDownloadFailed =>
      'توقف تنزيل الصوت. يمكنك المتابعة من الموضع المحفوظ.';

  @override
  String get audioOfflineUnavailable =>
      'هذه التلاوة غير مرخّصة للتنزيل دون إنترنت.';

  @override
  String get offlineStorage => 'التخزين دون إنترنت';

  @override
  String get offlineStorageSettingsSubtitle =>
      'صفحات المصحف والصوت وصور دورة الصلاة المنزّلة';

  @override
  String offlineStorageUsed(String size) {
    return 'المستخدم دون إنترنت: $size';
  }

  @override
  String get offlineStorageDescription =>
      'تظهر هنا الملفات التي نزّلها التطبيق فقط. لا يُحذف أي شيء تلقائياً.';

  @override
  String offlineStorageQuota(String size) {
    return 'حد التطبيق: $size';
  }

  @override
  String get offlineStorageQuotaExceeded =>
      'لا تتسع الحزمة ضمن حد التخزين دون إنترنت. احذف حزمة غير ضرورية أولاً.';

  @override
  String downloadOfflineConfirmation(String size) {
    return 'ستشغل الحزمة الكاملة نحو $size. هل تريد بدء التنزيل؟';
  }

  @override
  String get downloadedContent => 'المحتوى المنزّل';

  @override
  String get noOfflinePackages => 'لم يتم تنزيل حزم للعمل دون إنترنت بعد.';

  @override
  String get noOfflinePackagesHint =>
      'نزّل تلاوة قارئ من تبويب «الصوت» أو صفحات المصحف من تبويب «القرآن» لاستخدامها دون إنترنت. صور دورة تعلّم الصلاة تُنزَّل من داخل الدورة. كل ما تنزّله يظهر هنا.';

  @override
  String get offlineStorageGetAudio => 'تنزيل الصوت';

  @override
  String get offlineStorageGetMushaf => 'تنزيل المصحف';

  @override
  String get storageReadFailed => 'تعذرت قراءة التخزين دون إنترنت';

  @override
  String get tryAgain => 'يرجى المحاولة مرة أخرى.';

  @override
  String get refresh => 'تحديث';

  @override
  String get deleteOfflinePackage => 'حذف حزمة دون إنترنت';

  @override
  String deleteOfflinePackageConfirmation(String name, String size) {
    return 'حذف «$name» ($size) من هذا الجهاز؟ ستحتاج إلى تنزيلها مجدداً للاستخدام دون إنترنت.';
  }

  @override
  String deletePlayingAudioConfirmation(String name, String size) {
    return 'يتم تشغيل «$name» الآن. هل تريد إيقاف المشغّل وحذف الحزمة ($size) من هذا الجهاز؟';
  }

  @override
  String get offlinePackageDeleted => 'تم حذف الحزمة';

  @override
  String get offlinePackageDeleteFailed => 'تعذر حذف الحزمة';

  @override
  String packageTotalSize(String size) {
    return 'الحجم الكامل $size';
  }

  @override
  String get completeMushafPages => 'صفحات المصحف كاملة';

  @override
  String get offlinePreviousVersion => 'إصدار سابق';

  @override
  String get completeRecitation => 'تلاوة القرآن كاملة';

  @override
  String get downloadInProgress => 'التنزيل جارٍ';

  @override
  String get downloadFailed => 'توقف التنزيل';

  @override
  String get notReady => 'غير جاهز';

  @override
  String get availableOffline => 'متاح دون إنترنت';

  @override
  String get moreTools => 'التدريب والأدوات';

  @override
  String get books => 'الكتب';

  @override
  String get quizzes => 'الاختبارات';

  @override
  String get support => 'الدعم';

  @override
  String get privacy => 'الخصوصية';

  @override
  String get analyticsTitle => 'إحصاءات الاستخدام';

  @override
  String get analyticsCardText =>
      'بموافقتك نحصي استخدام التطبيق عبر Google Analytics لنعرف الأقسام المفيدة. ومن دون موافقتك يعمل التطبيق كما هو.';

  @override
  String get analyticsPolicy => 'سياسة الخصوصية';

  @override
  String get analyticsAccept => 'قبول';

  @override
  String get analyticsDecline => 'رفض';

  @override
  String get analyticsStateGranted =>
      'سمحت بالإحصاءات: Google Analytics مفعّل على هذا الجهاز.';

  @override
  String get analyticsStateDenied =>
      'رفضت الإحصاءات: Google Analytics معطّل على هذا الجهاز.';

  @override
  String get analyticsStateUnset =>
      'لم تختر بعد. وحتى تختار يبقى Google Analytics معطّلًا.';

  @override
  String get analyticsReminderText =>
      'أنت تستخدم IQRO منذ شهر. اسمح بإحصاءات الاستخدام عبر Google Analytics، فهذا يساعدنا على تحسين التطبيق. ومن دونها يعمل التطبيق كما هو.';

  @override
  String get analyticsReminderAccept => 'السماح';

  @override
  String get analyticsReminderDecline => 'لا، شكرًا';

  @override
  String get reminders => 'التذكيرات';

  @override
  String get remindersSubtitle => 'الصلاة والأذان';

  @override
  String get notificationAccess => 'السماح بالإشعارات';

  @override
  String get notificationAccessBody =>
      'سيذكّرك IQRO في الوقت المحدد حتى عند إغلاق التطبيق.';

  @override
  String get notificationsForReminders => 'الإشعارات للتذكيرات';

  @override
  String get notificationsOff => 'الإشعارات متوقفة';

  @override
  String get allowNotifications => 'السماح بالإشعارات';

  @override
  String get notificationDenied => 'الإشعارات متوقفة في إعدادات الجهاز.';

  @override
  String get approximateDelivery =>
      'قد يرسل النظام التذكير بتأخير بسيط لتوفير البطارية.';

  @override
  String get prayerReminders => 'تذكيرات الصلاة';

  @override
  String get adhan => 'الأذان';

  @override
  String get adhanMakkah => 'مكة';

  @override
  String get adhanMadinah => 'المدينة';

  @override
  String get adhanSystemSound => 'عادي';

  @override
  String get adhanHint => 'أذان قصير عند وقت الصلاة. يجب تشغيل صوت الهاتف.';

  @override
  String get prayerReminderSetup =>
      'اختر أولاً طريقة الحساب وحدد الموقع في قسم مواقيت الصلاة.';

  @override
  String get quranReviewReminders => 'مراجعة القرآن';

  @override
  String get addReminder => 'إضافة تذكير';

  @override
  String get noReminders => 'لا توجد تذكيرات للمراجعة بعد.';

  @override
  String get reviewReminder => 'مراجعة الآيات';

  @override
  String get reminderTime => 'الوقت';

  @override
  String get reminderDays => 'الأيام';

  @override
  String get everyDay => 'كل يوم';

  @override
  String get signal => 'التنبيه';

  @override
  String get sound => 'بصوت';

  @override
  String get vibration => 'اهتزاز';

  @override
  String get silent => 'صامت';

  @override
  String get timezone => 'المنطقة الزمنية';

  @override
  String get deviceTimezone => 'منطقة الجهاز';

  @override
  String get fixedTimezone => 'ثابتة';

  @override
  String get timezoneName => 'منطقة IANA الزمنية';

  @override
  String get startAyah => 'الآية الأولى';

  @override
  String get endAyah => 'الآية الأخيرة';

  @override
  String get delete => 'حذف';

  @override
  String get deleteReminderConfirm => 'هل تريد حذف هذا التذكير؟';

  @override
  String get reminderSaved => 'تم حفظ التذكير';

  @override
  String get mondayShort => 'ن';

  @override
  String get tuesdayShort => 'ث';

  @override
  String get wednesdayShort => 'ر';

  @override
  String get thursdayShort => 'خ';

  @override
  String get fridayShort => 'ج';

  @override
  String get saturdayShort => 'س';

  @override
  String get sundayShort => 'ح';

  @override
  String get readerHaptics => 'الاهتزاز عند تقليب الصفحات';

  @override
  String get readerHapticsHint =>
      'اهتزاز قصير عند تغيير صفحة المصحف. يجب أيضاً تفعيل اهتزاز اللمس في إعدادات أندرويد.';

  @override
  String get readerHapticsHintIos => 'اهتزاز قصير عند تغيير صفحة المصحف.';

  @override
  String get mushafPageCaching =>
      'تُحمّل الصفحات أثناء القراءة. تُحفظ الصفحات المفتوحة وخطوطها على الجهاز لتبقى متاحة دون اتصال.';

  @override
  String get planCreditedToday => 'المحتسب اليوم';

  @override
  String get planGoalLabel => 'الهدف اليومي';

  @override
  String get planEditGoal => 'تعديل الهدف';

  @override
  String get planGoalReached => 'تم بلوغ الهدف اليومي';

  @override
  String planRemainingAmount(String amount) {
    return 'المتبقي لبلوغ الهدف: $amount';
  }

  @override
  String planGoalAmount(String amount) {
    return 'الهدف: $amount';
  }

  @override
  String planCreditedAmount(String amount) {
    return 'المحتسب: $amount';
  }

  @override
  String get planManualEntry => 'إضافة قراءة يدوياً';

  @override
  String get planManualHelp =>
      'أضف قراءة لم تُحتسب من قبل. يزيد ذلك تقدم اليوم ولا يغيّر هدفك.';

  @override
  String get planHowCounted => 'كيف يُحتسب التقدم';

  @override
  String get planPagesHelp =>
      'يُحتسب الانتقال إلى الصفحة التالية في القارئ تلقائياً، وتُضاف الإدخالات اليدوية أيضاً. تقليب الصفحات لا يؤكد قراءتها.';

  @override
  String get planMinutesHelp =>
      'يُحتسب الوقت النشط في القارئ تلقائياً، وتُضاف الدقائق المسجلة يدوياً أيضاً.';

  @override
  String get planAyahsHelp =>
      'يُحتسب التقدم المتتابع بين الآيات في القارئ تلقائياً، وتُضاف الآيات المسجلة يدوياً أيضاً.';

  @override
  String get planDailyHelp =>
      'يُحتسب التقدم لكل يوم على حدة. تغيير الهدف لا يصفر التقدم، وتبقى الأيام السابقة في السجل.';

  @override
  String get planResetHelp =>
      'يمكن تقليل الصفحات المسجلة بعد الصلاة بزر −. لا يمكن تصفير تقدم اليوم بالكامل من هذه الشاشة.';

  @override
  String get planPrayerTitle => 'القراءة بعد الصلاة';

  @override
  String get planPrayerSummary =>
      'وِردك اليومي مقسّم على الصلوات الخمس، ويبدأ من جديد تلقائياً كل يوم — يكفي أن تسجّل ما قرأت.';

  @override
  String get planEditPrayer => 'تعديل تسجيلات اليوم';

  @override
  String get planPrayerInstructions =>
      'وِردك اليومي مقسّم على الصلوات الخمس وينتقل تلقائياً إلى كل يوم جديد — لا حاجة لإدخاله مرة أخرى. بعد القراءة اضغط «تمّ». يمكنك تعديل المقدار بالزرين + و −. وتستمر القراءة من حيث توقفت.';

  @override
  String planPrayerPortion(String amount) {
    return 'الورد: $amount';
  }

  @override
  String get planPrayerMark => 'تمّ';

  @override
  String planRemovePage(String prayer) {
    return 'إزالة صفحة واحدة: $prayer';
  }

  @override
  String planAddPage(String prayer) {
    return 'إضافة صفحة واحدة: $prayer';
  }

  @override
  String get planUnavailable =>
      'تعذر تحديث الخطة. يُعرض التقدم المحفوظ، ويمكن التعديل بعد نجاح التحديث.';

  @override
  String get planGoalHint =>
      'اختر هدفك اليومي بالدقائق أو الصفحات أو الآيات. هذا يحدد الهدف ولا يسجل قراءة مكتملة.';

  @override
  String planBestStreak(String streak) {
    return 'أفضل سلسلة: $streak';
  }

  @override
  String planActiveTime(String amount) {
    return 'القراءة النشطة: $amount';
  }

  @override
  String planPages(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString صفحة',
      many: '$countString صفحة',
      few: '$countString صفحات',
      two: '$countString صفحتان',
      one: '$countString صفحة',
      zero: '$countString صفحة',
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
      other: '$countString دقيقة',
      many: '$countString دقيقة',
      few: '$countString دقائق',
      two: '$countString دقيقتان',
      one: '$countString دقيقة',
      zero: '$countString دقيقة',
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
      other: '$countString آية',
      many: '$countString آية',
      few: '$countString آيات',
      two: '$countString آيتان',
      one: '$countString آية',
      zero: '$countString آية',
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
      other: '$countString يوم متتالٍ',
      many: '$countString يوماً متتالياً',
      few: '$countString أيام متتالية',
      two: '$countString يومان متتاليان',
      one: '$countString يوم متتالٍ',
      zero: '$countString يوم متتالٍ',
    );
    return '$_temp0';
  }

  @override
  String get palmTitle => 'نخلتك';

  @override
  String get palmStageSeed => 'نواة التمر';

  @override
  String get palmStageSprout => 'برعم';

  @override
  String get palmStageSeedling => 'فسيلة';

  @override
  String get palmStageYoungPalm => 'نخلة فتية';

  @override
  String get palmStagePalm => 'نخلة';

  @override
  String get palmStageFruitingPalm => 'نخلة مثمرة';

  @override
  String get palmMoodPlanting => 'ازرع النواة: اقرأ أول صفحة';

  @override
  String get palmMoodFlourishing => 'أتممت هدف اليوم — النخلة تمتدّ نحو الشمس';

  @override
  String get palmMoodGrowing => 'قراءة اليوم تسقي نخلتك';

  @override
  String get palmMoodWaiting => 'نخلتك تنتظر قراءة اليوم';

  @override
  String get palmMoodResting => 'نخلتك تستريح في الظل، وصفحة واحدة تُسعدها';

  @override
  String palmNextStage(String stage) {
    return 'التالي: $stage';
  }

  @override
  String get palmFullyGrown => 'اكتمل نموّها — بارك الله في ثمرها';

  @override
  String get palmHowItGrows =>
      'يوم القراءة +1، وإتمام الهدف +2. الأيام الفائتة لا تضرّ النخلة، إنها تستريح فقط.';

  @override
  String get planSummaryTitle => 'ملخص التقدم';

  @override
  String planSummaryRange(num days) {
    return 'آخر $days يوماً';
  }

  @override
  String get planReadingDays => 'أيام القراءة';

  @override
  String get planCompletedDays => 'الأهداف المكتملة';

  @override
  String get planPartialDays => 'الأيام الجزئية';

  @override
  String get planCalendarTitle => 'تقويم التقدم';

  @override
  String get planCalendarHint =>
      'اختر يوماً لرؤية الهدف والقراءة وعلامات ما بعد الصلاة.';

  @override
  String get planCalendarEmpty => 'لا توجد بيانات لهذه الفترة.';

  @override
  String get planSelectedDay => 'اليوم المحدد';

  @override
  String get planRelatedTools => 'أقسام مرتبطة';

  @override
  String get planHistoryEmpty => 'لا توجد سجلات قراءة لهذه الفترة.';

  @override
  String planPrayerCount(num count) {
    return 'علامات ما بعد الصلاة: $count';
  }

  @override
  String planAutomaticSessions(num count) {
    return 'جلسات تلقائية: $count';
  }

  @override
  String get planManualRecord => 'أضيفت يدوياً';

  @override
  String get planEditEntry => 'تعديل السجل';

  @override
  String get planDeleteEntry => 'حذف السجل';

  @override
  String get planDeleteEntryTitle => 'حذف السجل؟';

  @override
  String get planDeleteEntryConfirm =>
      'سيُحذف هذا السجل اليدوي ويُعاد حساب التقدم.';

  @override
  String get planReadingAmount => 'الكمية';

  @override
  String get planReadingDate => 'تاريخ القراءة';

  @override
  String get planStateNoGoal => 'بلا هدف';

  @override
  String get planStatePending => 'اليوم';

  @override
  String get planStateMissed => 'فائت';

  @override
  String get planStatePartial => 'جزئي';

  @override
  String get planStateCompleted => 'مكتمل';

  @override
  String planDays(num count) {
    return '$count أيام';
  }

  @override
  String get salahTitle => 'تعلّم الصلاة';

  @override
  String get salahHint => 'خطوة بخطوة: الوضوء والصلوات الخمس';

  @override
  String salahLessonsProgress(int done, int total) {
    return '$done من $total دروس';
  }

  @override
  String get salahContinue => 'متابعة';

  @override
  String get salahStart => 'ابدأ';

  @override
  String salahStepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String salahRakatOf(int current, int total) {
    return 'الركعة $current من $total';
  }

  @override
  String get salahBack => 'السابق';

  @override
  String get salahNext => 'التالي';

  @override
  String get salahFinish => 'إنهاء';

  @override
  String get salahNextStep => 'الخطوة التالية';

  @override
  String get salahPreviousStep => 'الخطوة السابقة';

  @override
  String get salahModeLearn => 'تعلّم';

  @override
  String get salahModePractice => 'تدريب';

  @override
  String get salahDisplayOptions => 'ما يُعرض';

  @override
  String get salahShowArabic => 'النص العربي';

  @override
  String get salahShowTransliteration => 'النطق';

  @override
  String get salahShowTranslation => 'المعنى';

  @override
  String get salahStepAudio => 'شرح الخطوة صوتيًا';

  @override
  String get salahNotes => 'ملاحظات على الخطوة';

  @override
  String get salahNoteHelp => 'توضيح';

  @override
  String get salahNoteWarning => 'تنبيه مهم';

  @override
  String get salahNoteClose => 'إغلاق الملاحظة';

  @override
  String salahMinutes(int count) {
    return '$count د';
  }

  @override
  String get salahLessonCompleted => 'اكتمل الدرس';

  @override
  String get salahStatusCompleted => 'مكتمل';

  @override
  String get salahStatusInProgress => 'بدأته';

  @override
  String get salahUnavailable => 'الدورة غير متاحة بعد';

  @override
  String get salahLessonNotFound => 'هذا الدرس غير موجود في الدورة';

  @override
  String get salahRulingShart => 'شرط';

  @override
  String get salahRulingRukn => 'ركن';

  @override
  String get salahRulingWajib => 'واجب';

  @override
  String get salahRulingSunnah => 'سنة';

  @override
  String get salah3dSchematic => 'رسم توضيحي تخطيطي ثلاثي الأبعاد';

  @override
  String get salah3dPlay => 'تشغيل الحركة';

  @override
  String get salah3dPause => 'إيقاف الحركة مؤقتًا';

  @override
  String salah3dSpeed(String speed) {
    return 'سرعة الحركة: $speed';
  }

  @override
  String get salah3dReplay => 'إعادة الحركة';

  @override
  String get salah3dTurnLeft => 'تدوير إلى اليسار';

  @override
  String get salah3dTurnRight => 'تدوير إلى اليمين';

  @override
  String get salah3dResetView => 'إعادة زاوية العرض';

  @override
  String get salahOfflineTitle => 'الصور دون إنترنت';

  @override
  String get salahOfflineImages => 'رسوم الدورة التوضيحية';

  @override
  String get salahOfflineSaved => 'محفوظة على هذا الجهاز';

  @override
  String get salahOfflineUpdateAvailable => 'يتوفر إصدار جديد';

  @override
  String get salahOfflineUpdate => 'تحديث';

  @override
  String get accountSignOutEverywhere => 'تسجيل الخروج من جميع الأجهزة';

  @override
  String get accountSignOutEverywhereTitle => 'إنهاء جميع الجلسات؟';

  @override
  String get accountSignOutEverywhereDescription =>
      'ستُلغى الجلسة الحالية وتسجيلات الدخول على الأجهزة الأخرى. ستحتاج إلى رمز بريد جديد للمتابعة.';

  @override
  String get accountSignOutEverywhereConfirm => 'تأكيد الخروج من الجميع';

  @override
  String get accountSignOutEverywhereError =>
      'تعذر إنهاء جميع الجلسات. حاول مجددًا.';

  @override
  String get accountDangerZone => 'منطقة خطرة';

  @override
  String get accountDeletionTitle => 'حذف الحساب';

  @override
  String get accountDeletionDescription =>
      'بعد إعادة تأكيد البريد تبدأ مهلة إلغاء مدتها 7 أيام. لا يحدث الحذف النهائي قبل انتهائها.';

  @override
  String get accountDelete => 'حذف الحساب';

  @override
  String get accountDeletionRequestTitle => 'جدولة حذف الحساب؟';

  @override
  String get accountDeletionRequestDescription =>
      'يُحظر الوصول العادي فورًا. بعد 7 أيام تُحذف البيانات المتزامنة ويُجهّل الحساب.';

  @override
  String get accountDeletionCancelTitle => 'إلغاء الحذف؟';

  @override
  String get accountDeletionCancelDescription =>
      'لاستعادة الحساب، أثبت ملكية البريد برمز جديد لمرة واحدة.';

  @override
  String accountSendCodeTo(String email) {
    return 'إرسال الرمز إلى $email';
  }

  @override
  String get accountConfirmDeletion => 'تأكيد الحذف';

  @override
  String get accountRestore => 'استعادة الحساب';

  @override
  String get accountNewCode => 'طلب رمز جديد';

  @override
  String get accountPendingDeletionTitle => 'تمت جدولة حذف الحساب';

  @override
  String accountPendingDeletionDescription(String date) {
    return 'سيُحذف الحساب والبيانات المتزامنة بعد $date. وحتى ذلك الوقت يمكن إلغاء الحذف بعد تأكيد البريد.';
  }

  @override
  String get accountCancelDeletion => 'إلغاء الحذف';

  @override
  String get accountDeletionScheduledNotice =>
      'تمت جدولة حذف الحساب. يمكنك إلغاؤه قبل التاريخ المحدد.';

  @override
  String get accountDeletionCancelledNotice => 'تم إلغاء حذف الحساب.';

  @override
  String get accountCodeSendError => 'تعذر إرسال الرمز. حاول مجددًا.';

  @override
  String get accountCodeVerifyError => 'تعذر تأكيد الرمز.';

  @override
  String get accountCodeExpired => 'انتهت صلاحية التأكيد. اطلب رمزًا جديدًا.';

  @override
  String get accountActionError => 'تعذر إكمال إجراء الحساب.';

  @override
  String downloadOfflineSurahsConfirmation(int count, String size) {
    return 'عدد السور: $count، نحو $size. هل تريد بدء التنزيل؟';
  }

  @override
  String audioOfflineSurahs(int count) {
    return 'السور على هذا الجهاز: $count';
  }

  @override
  String audioOfflineNewSurahs(int count) {
    return 'سور جديدة: $count';
  }

  @override
  String get apiErrorEmailInvalid =>
      'الرمز غير صحيح أو تغيرت الجلسة. اطلب رمزًا جديدًا.';

  @override
  String get apiErrorEmailExpired => 'انتهت صلاحية الرمز. اطلب رمزًا جديدًا.';

  @override
  String get apiErrorEmailDelivery => 'تعذر إرسال الرمز. حاول لاحقًا.';

  @override
  String get apiErrorGoogleFailed =>
      'تعذّر تسجيل الدخول عبر Google. حاول مرة أخرى أو ادخل برمز البريد الإلكتروني.';

  @override
  String get apiErrorGoogleEmailUnverified =>
      'البريد الإلكتروني لحساب Google هذا غير موثّق. ادخل برمز البريد الإلكتروني.';

  @override
  String get apiErrorGoogleUnavailable =>
      'تسجيل الدخول عبر Google غير متاح الآن. ادخل برمز البريد الإلكتروني.';

  @override
  String get apiErrorRateLimited => 'محاولات كثيرة جدًا. حاول لاحقًا.';

  @override
  String get apiErrorInstallationMissing =>
      'فُقدت جلسة الجهاز. اطلب رمزًا جديدًا.';

  @override
  String get apiErrorLinkUnavailable =>
      'لا يمكن إكمال هذا الدخول في الجلسة الحالية.';

  @override
  String get apiErrorIdentityLinked => 'هذا البريد مرتبط بحساب آخر.';

  @override
  String get apiErrorReauthRequired => 'يلزم رمز بريد جديد لهذا الإجراء.';

  @override
  String get apiErrorLifecycleUnavailable =>
      'إجراء الحساب هذا غير متاح حاليًا.';

  @override
  String get apiErrorCurrentDevice =>
      'استخدم تسجيل الخروج العادي للجهاز الحالي.';

  @override
  String get apiErrorDeviceNotFound => 'الجهاز مفصول بالفعل أو غير متاح.';

  @override
  String get apiErrorCursorExpired =>
      'انتهت صلاحية سجل المزامنة. تجري مزامنة كاملة.';

  @override
  String get apiErrorUnknown => 'حاول مرة أخرى لاحقًا.';

  @override
  String get tajweedLegendAyah => 'أحكام التجويد في هذه الآية';

  @override
  String get tajweedWordTitle => 'التجويد في هذه الكلمة';

  @override
  String get tajweedRuleTitle => 'حكم التجويد';

  @override
  String get tajweedWhyHere => 'لماذا هنا';

  @override
  String get tajweedWhenApplies => 'متى يُطبَّق';

  @override
  String tajweedWordRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في هذه الكلمة $count حكم',
      many: 'في هذه الكلمة $count حكمًا',
      few: 'في هذه الكلمة $count أحكام',
      two: 'في هذه الكلمة حكمان',
      one: 'في هذه الكلمة حكم واحد',
    );
    return '$_temp0';
  }

  @override
  String get tajweedNamesLabel => 'أسماء الأحكام';

  @override
  String get tajweedNamesSimple => 'مبسّطة';

  @override
  String get tajweedNamesTerms => 'المصطلحات';

  @override
  String get tajweedHowDetail => 'كيفية القراءة بالتفصيل';

  @override
  String tajweedCounts(String counts) {
    return 'عدد الحركات: $counts';
  }

  @override
  String get tajweedHowToRead => 'كيف تقرأ';

  @override
  String get tajweedOccurrencesAyah => 'مواضعه في هذه الآية';

  @override
  String get tajweedListen => 'استمع إلى الكلمة';

  @override
  String get tajweedStop => 'إيقاف';

  @override
  String get tajweedSlow => '0.75×';

  @override
  String get tajweedSlowLabel => 'أبطأ، 0.75×';

  @override
  String get tajweedClose => 'إغلاق';

  @override
  String get tajweedReviewNote => 'تخضع هذه الشروح لمراجعة معلّم تجويد.';

  @override
  String get tajweedAudioError => 'تعذّر تشغيل الكلمة.';

  @override
  String get tajweedAudioUnavailable =>
      'لا توجد لدى أي قارئ توقيتات هذه الكلمات، فلا يمكن تشغيلها وحدها. يمكنك الاستماع إلى الآية كاملة.';

  @override
  String get tajweedBreakdown => 'شرح التجويد';

  @override
  String get tajweedPlayAyah => 'استمع إلى الآية كاملة';

  @override
  String tajweedStepOf(int current, int total) {
    return '$current من $total';
  }

  @override
  String tajweedStepNumber(int number) {
    return 'الخطوة $number';
  }

  @override
  String get tajweedPrevious => 'السابق';

  @override
  String get tajweedNext => 'التالي';

  @override
  String get tajweedToSummary => 'الخلاصة';

  @override
  String get tajweedDone => 'تم';

  @override
  String get tajweedSummary => 'الخلاصة';

  @override
  String get tajweedSummaryTitle => 'الأحكام الواردة في هذه الآية';

  @override
  String get tajweedRestart => 'ابدأ من جديد';

  @override
  String get tajweedBackToSummary => 'العودة إلى الخلاصة';

  @override
  String get tajweedNextStep => 'الخطوة التالية';

  @override
  String get tajweedPreviousStep => 'الخطوة السابقة';

  @override
  String get tajweedCourseTitle => 'التجويد';

  @override
  String get tajweedCourseHint => 'أحكام التلاوة خطوة بخطوة';

  @override
  String tajweedCourseProgress(int completed, int total) {
    return '$completed من $total دروس';
  }

  @override
  String get tajweedCourseStart => 'ابدأ الدورة';

  @override
  String get tajweedCourseContinue => 'تابِع';

  @override
  String get tajweedCourseAllCompleted => 'أتممت جميع الدروس';

  @override
  String get tajweedCourseStatusCompleted => 'مكتمل';

  @override
  String get tajweedCourseStatusInProgress => 'بدأته';

  @override
  String tajweedCourseStepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get tajweedCourseRule => 'الحكم';

  @override
  String get tajweedCourseStepExplanation => 'الشرح';

  @override
  String get tajweedCourseStepTable => 'الجدول';

  @override
  String get tajweedCourseStepPractise => 'كيف تتدرّب';

  @override
  String get tajweedCourseLetters => 'حروف الحكم';

  @override
  String tajweedCourseExampleOf(int current, int total) {
    return 'مثال $current من $total';
  }

  @override
  String tajweedCourseAyahReference(int surah, int ayah) {
    return 'سورة $surah، الآية $ayah';
  }

  @override
  String get tajweedCourseMoreExamples => 'أمثلة أخرى';

  @override
  String get tajweedCourseExamplesLoading => 'نختار أمثلة من القرآن…';

  @override
  String get tajweedCourseExamplesError => 'تعذّر تحميل الأمثلة.';

  @override
  String get tajweedCourseRetry => 'أعد المحاولة';

  @override
  String get tajweedCourseFindTitle => 'ابحث عن الحكم في الآية';

  @override
  String tajweedCourseFindPrompt(String rule) {
    return 'انقر على الكلمة التي فيها $rule.';
  }

  @override
  String tajweedCourseFindCorrect(String rule) {
    return 'صحيح! هنا $rule.';
  }

  @override
  String get tajweedCourseFindWrong => 'ليس في هذه الكلمة — جرّب كلمة أخرى.';

  @override
  String get tajweedCourseShowAnswer => 'أظهر الإجابة';

  @override
  String tajweedCourseAnswerShown(String rule) {
    return 'هنا $rule.';
  }

  @override
  String get tajweedCourseAnotherAyah => 'آية أخرى';

  @override
  String get tajweedCourseFinish => 'إنهاء الدرس';

  @override
  String get tajweedCourseLessonCompleted => 'اكتمل الدرس';

  @override
  String tajweedCourseNextLesson(String title) {
    return 'الدرس التالي: $title';
  }

  @override
  String get tajweedCourseAllLessons => 'كل الدروس';

  @override
  String get tajweedCourseUnavailable => 'الدورة غير متاحة بعد.';

  @override
  String tajweedCourseChapterCount(int completed, int total) {
    return '$completed/$total';
  }

  @override
  String tajweedCourseChapterProgress(int completed, int total) {
    return 'الدروس المكتملة: $completed من $total';
  }

  @override
  String tajweedCourseChapterOf(String chapter, int completed, int total) {
    return '$chapter: $completed من $total';
  }

  @override
  String get tajweedCourseLessonOpen => 'ابدأ';

  @override
  String get tajweedCourseWhatToDo => 'ماذا تفعل';

  @override
  String get tajweedCourseWhen => 'متى';

  @override
  String get tajweedCourseLooks => 'كيف يبدو';

  @override
  String get tajweedCourseHear => 'استمع';

  @override
  String get tajweedCourseDetails => 'شرح مفصّل';

  @override
  String get tajweedCourseListenFor => 'انتبه إلى';

  @override
  String get tajweedCourseLearned => 'تعلّمت القاعدة';

  @override
  String get tajweedPracticeTitle => 'تدريبات التجويد';

  @override
  String get tajweedPracticeShort => 'تدريب';

  @override
  String get tajweedPracticeDescription =>
      'تمارين على الدروس التي أتممتها: ابحث عن الحكم في الآية، وسمِّه، وتعرّف عليه بالسماع.';

  @override
  String get tajweedPracticeCta =>
      'ثبّت الأحكام التي أتممتها على آيات من القرآن كله.';

  @override
  String get tajweedPracticeOpen => 'افتح التدريب';

  @override
  String get tajweedPracticeStart => 'ابدأ التدريب';

  @override
  String get tajweedPracticeNoLessons =>
      'أتمم درسًا واحدًا على الأقل: يُبنى التدريب على الأحكام التي أتممتها.';

  @override
  String get tajweedPracticeToCourse => 'إلى الدورة';

  @override
  String get tajweedPracticeScore => 'النقاط';

  @override
  String get tajweedPracticeStreak => 'السلسلة';

  @override
  String tajweedPracticeStreakDays(int count) {
    return '$count أيام متتالية';
  }

  @override
  String tajweedPracticeReviewCount(int count) {
    return 'للمراجعة: $count';
  }

  @override
  String get tajweedPracticeLearned => 'الأحكام التي أتممتها';

  @override
  String tajweedPracticeTaskOf(int current, int total) {
    return 'المهمة $current من $total';
  }

  @override
  String get tajweedPracticeReviewBadge => 'مراجعة';

  @override
  String tajweedPracticeFindPrompt(String rule) {
    return 'ابحث في الآية عن: $rule';
  }

  @override
  String get tajweedPracticeIdentifyPrompt => 'ما الحكم في الموضع المحدَّد؟';

  @override
  String get tajweedPracticeListenPrompt => 'استمع وحدّد الحكم';

  @override
  String get tajweedPracticeOptions => 'الإجابات';

  @override
  String get tajweedPracticeCorrect => 'صحيح!';

  @override
  String tajweedPracticeWrong(String rule) {
    return 'ليس كذلك. هنا $rule.';
  }

  @override
  String get tajweedPracticeLoading => 'نُعِدّ المهام…';

  @override
  String get tajweedPracticeError => 'تعذّر إعداد المهام.';

  @override
  String get tajweedPracticeNext => 'التالي';

  @override
  String get tajweedPracticePrevious => 'السابق';

  @override
  String get tajweedPracticeFinish => 'إنهاء';

  @override
  String tajweedPracticeSummary(int correct, int total) {
    return '$correct صحيحة من $total';
  }

  @override
  String get tajweedPracticeAgain => 'مرة أخرى';

  @override
  String get coursesTitle => 'الدورات';

  @override
  String get coursesSubtitle => 'موضوعات مع ملخصات';

  @override
  String get coursesOfflineBanner =>
      'لا يوجد اتصال بالإنترنت — تُعرض الدورات المحفوظة';

  @override
  String get coursesEmpty => 'ستظهر الدورات الجديدة هنا.';

  @override
  String get coursesOfflineEmpty =>
      'لا توجد دورات محفوظة بعد. افتح دورة وأنت متصل بالإنترنت لتبقى على هاتفك.';

  @override
  String get coursesLoadFailed => 'تعذّر تحميل الدورات';

  @override
  String get coursesContinue => 'متابعة';

  @override
  String get coursesStart => 'ابدأ';

  @override
  String coursesLessonCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موضوع',
      many: '$count موضوعًا',
      few: '$count موضوعات',
      two: 'موضوعان',
      one: 'موضوع واحد',
      zero: '$count موضوع',
    );
    return '$_temp0';
  }

  @override
  String coursesHours(int hours) {
    return '$hours س';
  }

  @override
  String coursesHoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String coursesStatusStarted(int done, int total) {
    return 'بدأت · $done/$total';
  }

  @override
  String get coursesStatusCompleted => 'مكتملة';

  @override
  String coursesNamesHint(int count) {
    return 'عدد الأسماء: $count · المعنى والشرح والآية';
  }

  @override
  String coursesNamesLearned(int done, int total) {
    return 'تمّ حفظ $done من $total';
  }

  @override
  String coursesProgress(int done, int total) {
    return 'الموضوعات المدروسة: $done من $total';
  }

  @override
  String coursesTopicOf(int number, int total) {
    return 'الموضوع $number من $total';
  }

  @override
  String get coursesContinueTopic => 'متابعة الموضوع';

  @override
  String coursesLessonOf(String course, int number, int total) {
    return '$course · الموضوع $number من $total';
  }

  @override
  String get coursesSource => 'المؤلف والمصادر';

  @override
  String get coursesLessons => 'الموضوعات';

  @override
  String get coursesNotes => 'الملخص';

  @override
  String get coursesSources => 'المصادر';

  @override
  String get coursesImportant => 'مهم';

  @override
  String get coursesMarkWarning => 'انتباه';

  @override
  String get coursesMarkHelp => 'توضيح';

  @override
  String get coursesMarkClose => 'إغلاق';

  @override
  String get coursesEvidenceAyah => 'آية';

  @override
  String get coursesEvidenceHadith => 'حديث';

  @override
  String get coursesLinkOpensBrowser => 'يفتح في المتصفح';

  @override
  String get coursesMarkDone => 'تمت الدراسة';

  @override
  String get coursesLessonDone => 'تمت دراسة هذا الموضوع';

  @override
  String get coursesUnmark => 'إلغاء العلامة';

  @override
  String get coursesPrevious => 'السابق';

  @override
  String get coursesNext => 'التالي';

  @override
  String coursesPreviousTopic(String title) {
    return 'السابق: $title';
  }

  @override
  String coursesNextTopic(String title) {
    return 'التالي: $title';
  }

  @override
  String get coursesAllLessons => 'كل الموضوعات';

  @override
  String get coursesCompleted => 'اكتملت الدورة';

  @override
  String get coursesUpdateApp => 'حدّث التطبيق';

  @override
  String get coursesUpdateAppMessage =>
      'تحتاج هذه الدورة إلى إصدار أحدث من IQRO.';

  @override
  String get coursesUnavailable => 'هذه الدورة غير متاحة حاليًا';

  @override
  String get coursesLessonNotFound => 'هذا الموضوع غير موجود في الدورة';

  @override
  String coursesVideoMeta(String duration, int size) {
    return '$duration · $size ميغابايت';
  }

  @override
  String coursesVideoWatch(String title, String meta) {
    return 'مشاهدة فيديو «$title»، $meta';
  }

  @override
  String coursesVideoResumeFrom(String time) {
    return 'المتابعة من $time';
  }

  @override
  String coursesVideoFrom(String time) {
    return 'الفيديو من $time';
  }

  @override
  String coursesVideoLanguage(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'ru': 'الفيديو باللغة الروسية',
      'en': 'الفيديو باللغة الإنجليزية',
      'ar': 'الفيديو باللغة العربية',
      'tr': 'الفيديو باللغة التركية',
      'other': 'الفيديو بلغة أخرى',
    });
    return '$_temp0';
  }

  @override
  String get coursesVideoFailed => 'تعذّر تحميل الفيديو';

  @override
  String get coursesVideoBack10 => 'رجوع 10 ثوانٍ';

  @override
  String get coursesVideoForward10 => 'تقديم 10 ثوانٍ';

  @override
  String get coursesVideoPosition => 'موضع الفيديو';

  @override
  String get coursesVideoFullscreen => 'ملء الشاشة';

  @override
  String get coursesVideoExitFullscreen => 'الخروج من ملء الشاشة';

  @override
  String get lessonMediaSlides => 'الشرائح';

  @override
  String lessonMediaSlideOf(int current, int total) {
    return 'الشريحة $current من $total';
  }

  @override
  String lessonMediaSlideCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get lessonMediaPreviousSlide => 'الشريحة السابقة';

  @override
  String get lessonMediaNextSlide => 'الشريحة التالية';

  @override
  String get coursesShare => 'مشاركة';

  @override
  String get coursesVoteQuestion => 'هل كان هذا الدرس مفيدًا؟';

  @override
  String get coursesVoteHelpful => 'مفيد';

  @override
  String get coursesVoteNotHelpful => 'ليس كثيرًا';

  @override
  String get coursesVoteThanks => 'شكرًا على رأيك';

  @override
  String get coursesRatingQuestion => 'ما مدى فائدة الدورة؟';

  @override
  String coursesRatingStars(int stars) {
    return '$stars من 5';
  }

  @override
  String get coursesRatingComment => 'تعليق (اختياري)';

  @override
  String get coursesSend => 'إرسال';

  @override
  String coursesRatingThanks(int stars) {
    return 'شكرًا! تقييمك: $stars من 5';
  }

  @override
  String get coursesRatingChange => 'تغيير';

  @override
  String get coursesSendFailed => 'تعذّر الإرسال. حاول مرة أخرى.';

  @override
  String get coursesSendTooOften => 'محاولات كثيرة. حاول لاحقًا.';

  @override
  String get coursesReportError => 'الإبلاغ عن خطأ';

  @override
  String get coursesReportType => 'نوع الملاحظة';

  @override
  String get coursesReportReligious => 'خطأ في المحتوى الديني';

  @override
  String get coursesReportTypo => 'خطأ إملائي أو ترجمة';

  @override
  String get coursesReportTechnical => 'الفيديو أو الصفحة لا تعمل';

  @override
  String get coursesReportOther => 'أخرى';

  @override
  String get coursesReportMessage => 'وصف الملاحظة';

  @override
  String get coursesReportMessageRequired => 'صِف الملاحظة';

  @override
  String get coursesReportEmail => 'البريد الإلكتروني للرد (اختياري)';

  @override
  String coursesReportThanks(String id) {
    return 'شكرًا! رقم الطلب $id';
  }

  @override
  String get coursesReportOpen => 'فتح الطلب';

  @override
  String get queueAfterSurah => 'بعد السورة';

  @override
  String get queueModeStop => 'إيقاف';

  @override
  String get queueModeNext => 'التالية';

  @override
  String get queueModeLoop => 'تكرار الكل';

  @override
  String get queueTitle => 'قائمة التشغيل';

  @override
  String get queueUpNext => 'التالي';

  @override
  String get queueWholeQuranFromStart => 'القرآن كاملًا من البداية';

  @override
  String get listenWholeQuran => 'استمع إلى القرآن كاملًا';

  @override
  String get recitationVariant => 'نوع التلاوة';

  @override
  String get chooseRecitationVariant => 'ماذا تستمع';

  @override
  String queueHeldSurahs(int count) {
    return 'متاح $count من 114 سورة';
  }

  @override
  String queueMissingSurahs(int from, int to) {
    return 'السور $from–$to غير مرفوعة';
  }

  @override
  String queueMissingSurah(int number) {
    return 'السورة $number غير مرفوعة';
  }

  @override
  String get recitationAllSurahs => 'كل السور الـ114';

  @override
  String recitationSomeSurahs(int count) {
    return '$count من 114 سورة';
  }

  @override
  String get onboardingWelcomeTitle => 'مرحبًا بك في إقرأ';

  @override
  String get onboardingWelcomeBody =>
      'القرآن والأدعية والصلاة والتعلّم في تطبيق واحد. اختر اللغة وستتغيّر الواجهة فورًا.';

  @override
  String get onboardingLanguageHint =>
      'اخترنا لغة هاتفك مسبقًا. يمكنك تغييرها في أي وقت من الإعدادات.';

  @override
  String get onboardingRtl => 'من اليمين إلى اليسار';

  @override
  String get onboardingSkipTour => 'تخطَّ الجولة';

  @override
  String get onboardingNext => 'التالي';

  @override
  String onboardingStepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String onboardingSlideOf(int current, int total) {
    return 'الشريحة $current من $total';
  }

  @override
  String get onboardingTourQuranTitle => 'القرآن والمصحف';

  @override
  String get onboardingTourQuran1 =>
      'نص القرآن مع الترجمات والتفاسير بأربع لغات.';

  @override
  String get onboardingTourQuran2 => 'المصحف صفحةً صفحة كالنسخة المطبوعة.';

  @override
  String get onboardingTourQuran3 => 'تجويد ملوّن وعلامات وملاحظات على الآيات.';

  @override
  String get onboardingTourAudioTitle => 'التلاوات والقرّاء';

  @override
  String get onboardingTourAudio1 =>
      'قرّاء مشهورون ومشغّل يُبرز الآية الحالية.';

  @override
  String get onboardingTourAudio2 => 'قائمة استماع والتحكم من شاشة القفل.';

  @override
  String get onboardingTourAudio3 => 'نزّل السور لتستمع بلا إنترنت.';

  @override
  String get onboardingTourStudyTitle => 'التعلّم خطوة بخطوة';

  @override
  String get onboardingTourStudy1 => 'خطة القراءة: ورد يومي وقراءة بعد الصلاة.';

  @override
  String get onboardingTourStudy2 => 'حفظ السور مع مراجعة مجدولة.';

  @override
  String get onboardingTourStudy3 =>
      'دورات في الصلاة والتجويد: فيديو وتمارين واختبارات.';

  @override
  String get onboardingTourDailyTitle => 'لكل يوم';

  @override
  String get onboardingTourDaily1 =>
      'مواقيت الصلاة واتجاه القبلة والتقويم الهجري.';

  @override
  String get onboardingTourDaily2 => 'أدعية وأذكار لمختلف المناسبات.';

  @override
  String get onboardingTourDaily3 => 'يعمل بلا إنترنت: ما تنزّله يبقى معك.';

  @override
  String get onboardingGoalTitle => 'هدفك';

  @override
  String get onboardingGoalBody =>
      'سنهيّئ الشاشة الرئيسية والخطة اليومية. يمكنك تغيير ذلك لاحقًا من «الخطة».';

  @override
  String get onboardingDailyNorm => 'الورد اليومي';

  @override
  String onboardingPerDay(String amount) {
    return '$amount يوميًا';
  }

  @override
  String get onboardingLess => 'أقل';

  @override
  String get onboardingMore => 'أكثر';

  @override
  String get onboardingPrayerTitle => 'مواقيت الصلاة';

  @override
  String get onboardingPrayerBody =>
      'لحساب مواقيت الصلاة والقبلة نحتاج إلى مدينتك. يتلقى خادم IQRO الإحداثيات للحساب فقط ولا يحفظها.';

  @override
  String get onboardingUseLocation => 'تحديد موقعي';

  @override
  String get onboardingUseLocationHint => 'تقريبي، على مستوى الحي';

  @override
  String get onboardingChooseCity => 'اختيار مدينة من القائمة';

  @override
  String get onboardingChooseCityHint => 'دون الوصول إلى الموقع';

  @override
  String onboardingLocationSelected(String place) {
    return 'المختار: $place';
  }

  @override
  String get onboardingPrayerOffline =>
      'لا اتصال بالخادم. يمكنك ضبط مواقيت الصلاة لاحقًا من شاشة «الصلاة».';

  @override
  String get onboardingLater => 'لاحقًا';

  @override
  String get onboardingRemindersTitle => 'التذكيرات';

  @override
  String get onboardingRemindersBody =>
      'سنرسل إشعارًا عند دخول وقت كل صلاة. بدون الإذن يعمل كل شيء، لكن بلا تذكيرات.';

  @override
  String get onboardingFivePrayers => 'الصلوات الخمس';

  @override
  String get onboardingPreviewBody => 'حان وقت الصلاة';

  @override
  String get onboardingNotificationsOn => 'الإشعارات مسموح بها';

  @override
  String get onboardingNotificationsBlocked =>
      'الإشعارات متوقفة. يمكنك تفعيلها من إعدادات الهاتف.';

  @override
  String get onboardingExactTitle => 'في الوقت تمامًا';

  @override
  String get onboardingExactBody =>
      'قد يؤخّر أندرويد الإشعارات بضع دقائق لتوفير البطارية. لكي يصل تذكير الصلاة في وقته تمامًا، اسمح لتطبيق إقرأ بـ«المنبّهات والتذكيرات».';

  @override
  String get onboardingExactStep1 => 'اضغط «فتح الإعدادات»';

  @override
  String get onboardingExactStep2 => 'فعّل «السماح بضبط المنبّهات والتذكيرات»';

  @override
  String get onboardingExactStep3 => 'عُد إلى إقرأ';

  @override
  String get onboardingOpenSettings => 'فتح الإعدادات';

  @override
  String get onboardingKeepApproximate => 'الإبقاء على الوقت التقريبي';

  @override
  String get onboardingSoundTitle => 'صوت الأذان';

  @override
  String get onboardingSoundBody =>
      'صوت الإشعارات مغلق. إن لم تشغّله فلن يُسمع الأذان.';

  @override
  String get onboardingSoundSwitch => 'صوت الإشعارات';

  @override
  String get onboardingSoundOn => 'الصوت مفعّل، وسيُسمع الأذان.';

  @override
  String get onboardingAnalyticsCounts =>
      'نحتسب: فتح السور وتشغيل التلاوات والدروس المكتملة والمشاركة وتسجيل الدخول';

  @override
  String get onboardingAnalyticsNever =>
      'لا نرسل: موقعك أو ملاحظاتك أو اسمك أو بريدك';

  @override
  String get onboardingDoneTitle => 'كل شيء جاهز';

  @override
  String get onboardingDoneBody => 'نسأل الله أن يجعل قراءتك ميسّرة ومباركة.';

  @override
  String get onboardingSummaryPlan => 'الخطة';

  @override
  String get onboardingRemindersOn => 'مفعّلة';

  @override
  String get onboardingAnalyticsOn => 'مسموح بها';

  @override
  String get onboardingAnalyticsOff => 'غير مسموح بها';

  @override
  String get onboardingDoneHint =>
      'يمكنك تغيير كل ذلك من الإعدادات، ومن هناك يمكنك إعادة هذه الجولة أيضًا.';

  @override
  String get onboardingStart => 'ابدأ';

  @override
  String get onboardingReplay => 'إعادة جولة التعريف';

  @override
  String get onboardingReplayHint => 'الميزات واللغة والأذونات';

  @override
  String get memorizationListLearn => 'احفظ';

  @override
  String memorizationListLearnTitle(String range) {
    return 'حفظ $range';
  }

  @override
  String get memorizationListAddedToQueue => 'أُضيفت إلى قائمة انتظار الحفظ.';

  @override
  String get memorizationListOpen => 'فتح';

  @override
  String memorizationListAlreadyIn(String range) {
    return 'موجودة في قائمتك: $range.';
  }

  @override
  String get memorizationListAlreadyInShort => 'موجودة في قائمتك.';

  @override
  String get memorizationListContinuesCurrent =>
      'هذه الآية تلي مقطعك الحالي مباشرة.';

  @override
  String memorizationListExtendTo(String range) {
    return 'وسّع إلى $range';
  }

  @override
  String get memorizationListQueueSeparately => 'أضف إلى الانتظار منفصلة';

  @override
  String memorizationListCurrentIs(String range) {
    return 'تحفظ الآن $range.';
  }

  @override
  String get memorizationListAddToQueue => 'أضف إلى الانتظار';

  @override
  String get memorizationListLearnNow => 'احفظ الآن';

  @override
  String get memorizationListCurrent => 'أحفظ الآن';

  @override
  String get memorizationListNoCurrent => 'تم حفظ المقطع الحالي';

  @override
  String memorizationListMemorizedCount(int count) {
    return 'الآيات المحفوظة: $count';
  }

  @override
  String get memorizationListMarkMemorized => 'تم الحفظ';

  @override
  String memorizationListNextPrompt(String range) {
    return 'التالي: $range — نبدأ؟';
  }

  @override
  String get memorizationListBegin => 'ابدأ';

  @override
  String memorizationListQueue(int count) {
    return 'الانتظار · $count';
  }

  @override
  String memorizationListRemove(String range) {
    return 'أزل $range من الانتظار';
  }

  @override
  String memorizationListItemRange(String surah, String range) {
    return '$surah، $range';
  }

  @override
  String get appUpdateTitle => 'يتوفر إصدار جديد من IQRO';

  @override
  String get appUpdateText =>
      'سيُنزَّل التحديث في الخلفية، ويمكنك متابعة استخدام التطبيق.';

  @override
  String get appUpdateRequiredText =>
      'هذا تحديث مهم: يُرجى تثبيته ليعمل التطبيق بشكل صحيح.';

  @override
  String get appUpdateLater => 'لاحقًا';

  @override
  String get appUpdateInstall => 'تحديث';

  @override
  String get appUpdateReadyTitle => 'تم تنزيل التحديث';

  @override
  String get appUpdateReadyText =>
      'أعِد التشغيل للتحديث. سيُغلق التطبيق لبضع ثوانٍ.';

  @override
  String get appUpdateRestart => 'إعادة التشغيل';

  @override
  String get appUpdateStoreText =>
      'ستُفتح صفحة IQRO في Google Play، اضغط هناك على «تحديث».';

  @override
  String appVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get appUpdateOpenStore => 'فتح Google Play';

  @override
  String get appUpdateAppStoreText =>
      'ستُفتح صفحة IQRO في App Store، اضغط هناك على «تحديث».';

  @override
  String get appUpdateOpenAppStore => 'التحديث من App Store';

  @override
  String get appUpdateDownloadingTitle => 'جارٍ تنزيل التحديث';

  @override
  String get appUpdateDownloadingText =>
      'تابع استخدام التطبيق كالمعتاد. عند انتهاء التنزيل يظهر هنا زر «إعادة التشغيل».';

  @override
  String appUpdateInstalled(String version) {
    return 'لديك $version';
  }

  @override
  String get listenWord => 'استمع إلى الكلمة';

  @override
  String get listenSelection => 'استمع إلى المحدد';

  @override
  String get wordRangeWord => 'الكلمة';

  @override
  String get ayahMenu => 'قائمة الآية';

  @override
  String get tajweedSelectFrom => 'التحديد من هنا';

  @override
  String wordAt(String ayah, int position) {
    return '$ayah، الكلمة $position';
  }

  @override
  String wordNumberOf(int number, int count) {
    return 'الكلمة $number من $count';
  }

  @override
  String repeatRound(int round, int total) {
    return 'التكرار $round من $total';
  }

  @override
  String get clearSelection => 'إلغاء التحديد';

  @override
  String get repeatOnce => 'مرة';

  @override
  String get repeatThreeTimes => '3 مرات';

  @override
  String get repeatForever => 'بلا توقف';

  @override
  String get wordRangeHint => 'اسحب المقبضين لتغيير التحديد';

  @override
  String get wordRangeError => 'تعذّر تشغيل المحدد.';

  @override
  String get wordTimingsUnavailable =>
      'لا يوجد هنا توقيت للكلمات لهذا القارئ، فلا تُسمع هذه الآية إلا كاملة. هذا التوقيت ليس متاحًا لكل القرّاء، ولا في كل الآيات عند بعضهم.';

  @override
  String wordRangeTeachingVoice(String reciter) {
    return 'الصوت: $reciter، قراءة تعليمية. لا يوجد توقيت للكلمات لدى القارئ المختار.';
  }

  @override
  String wordRangeOtherVoice(String reciter, String style) {
    return 'الصوت: $reciter · $style. لا يوجد هنا توقيت للكلمات لدى القارئ المختار.';
  }

  @override
  String get shareCardSend => 'مشاركة';

  @override
  String get shareCardStory => 'قصة';

  @override
  String get shareCardPost => 'منشور';

  @override
  String get shareCardColourEmerald => 'زمردي';

  @override
  String get shareCardColourTurquoise => 'فيروزي';

  @override
  String get shareCardColourMidnight => 'أزرق داكن';

  @override
  String shareCardPart(int number, int total) {
    return 'الصورة $number من $total';
  }

  @override
  String get shareCardTooLong =>
      'النص طويل جدًا للصورة. يمكنك إرساله نصًا مع الرابط.';

  @override
  String get shareCardSendText => 'إرسال كنص';

  @override
  String get shareCardPreparing => 'جارٍ تجهيز الصورة…';

  @override
  String get shareCardFailed => 'تعذّر إنشاء الصورة. يمكنك إرسال النص والرابط.';

  @override
  String get shareSelection => 'مشاركة المحدد';

  @override
  String shareCardFromAyah(String reference) {
    return 'من الآية $reference';
  }

  @override
  String shareCardFromAyahs(String reference) {
    return 'من الآيات $reference';
  }

  @override
  String get recitationCheck => 'التحقق من التلاوة';

  @override
  String get recitationStop => 'إيقاف الميكروفون';

  @override
  String get recitationHint => 'اضغط واقرأ بصوت مسموع';

  @override
  String get recitationNoticeHow =>
      'شغّل الميكروفون واقرأ بصوت مسموع: الكلمة التي تقرؤها تُظلَّل. إذا تركت كلمة أو قلت غيرها صار التظليل أحمر واهتز الهاتف؛ اقرأ الكلمة صحيحة فتستمر القراءة.';

  @override
  String get recitationNoticeVoice =>
      'يتعرّف على صوتك خدمة التعرّف على الكلام من Apple: على الجهاز نفسه حين يمكن، وإلا فعبر الإنترنت. IQRO لا يحفظ التسجيل ولا يرسله إلى خادمه. بعد ذلك سيطلب النظام إذنين: التعرّف على الكلام والميكروفون.';

  @override
  String get recitationNoticeLimits =>
      'يُتحقق من الكلمات فقط، لا من التجويد ولا من الحركات.';

  @override
  String get recitationNoticeVoiceOnDevice =>
      'يستمع إلى صوتك برنامج في الهاتف نفسه: لا يُرسل الصوت إلى أي مكان ولا حاجة إلى الإنترنت. IQRO لا يحفظ التسجيل. وإن تعذّر تشغيله في هذا الهاتف استمعت خدمة التعرّف على الكلام من Google، وحينها يُرسل الصوت إليها.';

  @override
  String get recitationNoticeVoiceOnDeviceApple =>
      'يستمع إلى صوتك برنامج في الهاتف نفسه: لا يُرسل الصوت إلى أي مكان ولا حاجة إلى الإنترنت. IQRO لا يحفظ التسجيل. بعد ذلك سيطلب النظام إذن الميكروفون. وإن تعذّر تشغيل البرنامج في هذا الهاتف استمعت خدمة التعرّف على الكلام من Apple: سيطلب النظام أيضًا إذن التعرّف على الكلام، وحينها يُرسل الصوت إليها، على الجهاز نفسه إن أمكن، وإلا عبر الإنترنت.';

  @override
  String get recitationNoticeLimitsOnDevice =>
      'يُتحقق من الكلمات والحروف والحركات. ومن التجويد: الأخطاء الواضحة في الغنّة والإخفاء والإقلاب والقلقلة والإظهار والشدّة والمدّ؛ وبقية الأحكام لا تُفحَص بعد. قد يخطئ البرنامج، وهو لا يغني عن المعلّم.';

  @override
  String get recitationNoticeStart => 'تشغيل الميكروفون';

  @override
  String get recitationListening => 'أستمع…';

  @override
  String get recitationNotHearing =>
      'لا أسمعك. اقرأ بصوت مسموع وتحقق من الإنترنت';

  @override
  String get recitationNotHearingOnDevice =>
      'لا أسمعك. اقرأ بصوت مسموع وقرّب الهاتف';

  @override
  String get recitationNotRecognised =>
      'أسمعك، لكن لم أتعرّف على الكلمة. أعد قراءتها';

  @override
  String get recitationHintSkipped => 'تُرِكت كلمة. اقرأها';

  @override
  String recitationHintLetter(String heard, String expected) {
    return 'سُمِع «$heard» بدل «$expected»';
  }

  @override
  String recitationHintVowel(String heard, String expected) {
    return 'حركة أخرى: سُمِعت $heard والمكتوب $expected';
  }

  @override
  String get recitationVowelFatha => 'فتحة';

  @override
  String get recitationVowelKasra => 'كسرة';

  @override
  String get recitationVowelDamma => 'ضمة';

  @override
  String get recitationHintGhunnah => 'الغنّة قصيرة: أطِل الصوت من الأنف';

  @override
  String get recitationHintMadd => 'المدّ قصير: أطِل الحرف';

  @override
  String get recitationHintUnknown => 'لم أتعرّف على الكلمة. أعد قراءتها';

  @override
  String get recitationHintIkhfa => 'إخفاء: النون لا تُظهَر هنا، أخفِها بغنّة';

  @override
  String get recitationHintIqlab => 'إقلاب: النون قبل الباء تُقلَب ميمًا بغنّة';

  @override
  String get recitationHintQalqalah => 'القلقلة غائبة: أظهِر نبرة الحرف';

  @override
  String get recitationHintShaddah => 'الشدّة: الحرف غير مشدَّد';

  @override
  String recitationHintShaddahLetter(String letter) {
    return 'الحرف «$letter» مشدَّد هنا: شدِّده ولا تخفِّفه';
  }

  @override
  String get recitationHintMaddNatural =>
      'حرف المدّ قُرئ قصيرًا: مُدَّه حركتين';

  @override
  String get recitationHintIzhar => 'إظهار: النون تُنطَق قصيرة بلا إطالة';

  @override
  String get recitationHintOmitted => 'سقط حرف أو مقطع من الكلمة';

  @override
  String get recitationHintAdded => 'في الكلمة حرف زائد';

  @override
  String get recitationUnavailable =>
      'التعرّف على الكلام غير متاح: لا توجد خدمة تعرّف في الهاتف أو لم يُسمح باستخدام الميكروفون.';

  @override
  String get recitationDenied =>
      'الميكروفون أو التعرّف على الكلام غير مسموح به في إعدادات iPhone.';

  @override
  String get recitationDictationOff =>
      'فعّل الإملاء: الإعدادات ← عام ← لوحة المفاتيح.';

  @override
  String get recitationMicBusy => 'الميكروفون مشغول بتطبيق آخر أو غير متاح.';

  @override
  String get recitationNoArabic =>
      'التعرّف على الكلام في هذا الهاتف لا يدعم العربية.';

  @override
  String get recitationNoNetwork =>
      'لا يوجد اتصال بخدمة التعرّف على الكلام. تحقق من الإنترنت.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsSubtitle => 'كل ما يذكّرك به IQRO في مكان واحد';

  @override
  String get notificationsMoreHint => 'الصلاة، الأذان، الجمعة، المراجعة';

  @override
  String get afterPrayerReadingSection => 'القراءة بعد الصلاة';

  @override
  String get afterPrayerReadingSwitch => 'ذكّرني بالخطة';

  @override
  String get afterPrayerReadingHint =>
      'يذكر إشعار الصلاة عدد الصفحات التي تقرؤها بعدها. المفتاح نفسه على الموقع.';

  @override
  String get afterPrayerReadingPagesOnly =>
      'يعمل عندما يكون الهدف اليومي بالصفحات.';

  @override
  String get fridaySection => 'الجمعة';

  @override
  String get occasionFridayKahf => 'سورة الكهف';

  @override
  String get occasionFridayKahfHint => 'يوم الجمعة، بعد الشروق بساعة';

  @override
  String get occasionFridayLastHour => 'الساعة الأخيرة قبل المغرب';

  @override
  String get occasionFridayLastHourHint =>
      'وقت ترجى فيه إجابة الدعاء · قبل المغرب بساعة';

  @override
  String get salawatSection => 'الصلاة على النبي ﷺ';

  @override
  String get occasionFridaySalawat => 'كل ساعة يوم الجمعة';

  @override
  String get occasionFridaySalawatHint =>
      'من الفجر إلى المغرب: صلاة قصيرة على النبي واهتزاز';

  @override
  String occasionNextAt(String time) {
    return 'القادم: $time';
  }

  @override
  String get occasionNextNone => 'لم يُجدول القادم بعد';

  @override
  String get phoneNotificationSettings => 'إعدادات إشعارات الهاتف';

  @override
  String get phoneNotificationSettingsHint => 'الصوت واللافتات وعدم الإزعاج';

  @override
  String get moreContactSection => 'تواصل معنا';

  @override
  String get moreAppSection => 'التطبيق';

  @override
  String get contactUs => 'اتصل بنا';

  @override
  String get contactUsHint => 'سؤال أو خطأ أو اقتراح';

  @override
  String get contactSheetBody =>
      'راسلنا عبر البريد. وبعد تسجيل الدخول يمكنك المراسلة داخل التطبيق.';

  @override
  String get contactByEmail => 'اكتب رسالة بريد';

  @override
  String get contactSignIn => 'سجّل الدخول للمراسلة في التطبيق';

  @override
  String get followUs => 'تابعنا';

  @override
  String get followUsHint => 'تيليغرام وإنستغرام ويوتيوب وغيرها';

  @override
  String get socialSheetTitle => 'IQRO على وسائل التواصل';

  @override
  String get socialSheetBody => 'تابعنا لتعرف أخبار IQRO أولاً.';

  @override
  String get socialUnavailable => 'تعذّر تحميل القائمة. تحقق من الإنترنت.';

  @override
  String get rateApp => 'قيّم IQRO';

  @override
  String get rateAppHintAndroid => 'مراجعة على Google Play';

  @override
  String get rateAppHintIos => 'مراجعة على App Store';

  @override
  String get quranSearchTitle => 'البحث في القرآن';

  @override
  String get quranSearchHint => 'كلمة من آية أو من ترجمتها';

  @override
  String get quranSearchIntro =>
      'اكتب كلمة بالعربية لتظهر الآيات التي وردت فيها. رقم مثل «2:255» أو اسم السورة يفتح الموضع مباشرة.';

  @override
  String get quranSearchEmpty =>
      'لا توجد نتائج. تحقق من الكتابة أو جرّب كلمة أخرى.';

  @override
  String quranSearchCount(int count) {
    return 'عدد الآيات: $count';
  }

  @override
  String get quranSearchMore => 'عرض المزيد';

  @override
  String get quranSearchOffline =>
      'البحث يحتاج إلى الإنترنت. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get quiz => 'اختبار';

  @override
  String get quizHint => 'اختبر نفسك في موضوعات الدورات';

  @override
  String get quizOther => 'أخرى';

  @override
  String quizQuestionCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سؤال',
      many: '$count سؤالًا',
      few: '$count أسئلة',
      two: 'سؤالان',
      one: 'سؤال واحد',
      zero: '$count سؤال',
    );
    return '$_temp0';
  }

  @override
  String quizBest(int correct, int total) {
    return 'أفضل نتيجة: $correct من $total';
  }

  @override
  String quizMistakes(int count) {
    return 'الأخطاء: $count';
  }

  @override
  String get quizStart => 'ابدأ';

  @override
  String quizRepeatMistakes(int count) {
    return 'أعد الأخطاء ($count)';
  }

  @override
  String quizQuestionOf(int number, int total) {
    return 'السؤال $number من $total';
  }

  @override
  String get quizCorrect => 'صحيح!';

  @override
  String get quizWrong => 'خطأ';

  @override
  String get quizYourAnswer => 'إجابتك';

  @override
  String get quizRightAnswer => 'الإجابة الصحيحة';

  @override
  String quizSource(String source) {
    return 'المصدر: $source';
  }

  @override
  String quizLessonLink(String title) {
    return 'المزيد في موضوع «$title» ←';
  }

  @override
  String get quizNext => 'التالي';

  @override
  String get quizShowResult => 'النتيجة';

  @override
  String quizScore(int correct, int total) {
    return '$correct من $total';
  }

  @override
  String get quizMistakesTitle => 'الأخطاء';

  @override
  String get quizAllCorrect => 'كل الإجابات صحيحة';

  @override
  String get quizRetake => 'أعد الاختبار';

  @override
  String get quizAllQuizzes => 'كل الاختبارات';

  @override
  String get quizBackToCourse => 'العودة إلى الدورة';

  @override
  String quizCourse(String title) {
    return 'دورة «$title»';
  }

  @override
  String get quizCheckYourself => 'اختبر نفسك';

  @override
  String get quizOfflineBanner => 'لا يوجد اتصال — تظهر الاختبارات المحفوظة';

  @override
  String get quizEmpty => 'ستظهر الاختبارات الجديدة هنا.';

  @override
  String get quizOfflineEmpty =>
      'لا توجد اختبارات محفوظة بعد. افتح هذا القسم مع الإنترنت وستبقى الاختبارات على الهاتف.';

  @override
  String get quizLoadFailed => 'تعذّر تحميل الاختبارات';

  @override
  String get quizUnavailable => 'هذا الاختبار غير متاح الآن';

  @override
  String get quizUpdateAppMessage =>
      'يحتاج هذا الاختبار إلى إصدار أحدث من IQRO.';

  @override
  String coursesChapter(int number, String title) {
    return 'الفصل $number · $title';
  }
}
