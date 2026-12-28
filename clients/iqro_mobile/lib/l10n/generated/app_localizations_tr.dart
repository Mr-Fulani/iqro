// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String homePrayerIn(String time) {
    return '$time sonra';
  }

  @override
  String get homeSavedHint => 'Kaydedilen ayetler ve dualar';

  @override
  String get homeDownloads => 'İndirilenler';

  @override
  String get homeSections => 'Bölümler';

  @override
  String get homeAllSections => 'Tüm bölümler';

  @override
  String get homeReadingPractice => 'Okuma alıştırması';

  @override
  String get bookmarks => 'Yer işaretleri';

  @override
  String get emptyBookmarks =>
      'Henüz yer işareti yok. Mushaftaki yer işareti simgesine dokunarak bir ayeti kaydedin.';

  @override
  String get bookmarksLoadError => 'Yer işaretleri yüklenemedi';

  @override
  String get notes => 'Notlar';

  @override
  String get emptyNotes => 'Henüz not yok. Mushaf\'ta bir ayete not ekleyin.';

  @override
  String get addNote => 'Not ekle';

  @override
  String get editNote => 'Notu düzenle';

  @override
  String get noteHint => 'Bu ayet hakkında bir not yazın';

  @override
  String get noteLabel => 'NOTUNUZ';

  @override
  String noteWordCount(int count) {
    return 'Kelime: $count';
  }

  @override
  String get removeNote => 'Notu sil';

  @override
  String get noteSaved => 'Not kaydedildi';

  @override
  String get noteRemoved => 'Not silindi';

  @override
  String get highlightAyah => 'Vurgula';

  @override
  String get chooseHighlightColor => 'Vurgu rengi seç';

  @override
  String get highlightColorEmerald => 'Zümrüt';

  @override
  String get highlightColorYellow => 'Sarı';

  @override
  String get highlightColorPink => 'Pembe';

  @override
  String get highlightColorLime => 'Limon';

  @override
  String get highlightColorBlue => 'Mavi';

  @override
  String get highlightColorLavender => 'Lavanta';

  @override
  String get removeHighlight => 'Vurguyu kaldır';

  @override
  String get removeHighlightWithNote => 'Bu ayetin notu da silinecek.';

  @override
  String get highlightRemoved => 'Vurgu kaldırıldı';

  @override
  String get repeatSelectedAyah => 'Seçili ayeti tekrarla';

  @override
  String get copyAyah => 'Ayeti kopyala';

  @override
  String get shareAyah => 'Ayeti paylaş';

  @override
  String get copied => 'Ayet kopyalandı';

  @override
  String get copyAyahFailed => 'Ayet kopyalanamadı';

  @override
  String get mushafFitWidth => 'Genişliğe sığdır';

  @override
  String get mushafFitPage => 'Tam sayfa';

  @override
  String get checkMushafUpdates => 'Güncellemeleri denetle';

  @override
  String get mushafUpToDate => 'İndirilen Mushaf güncel';

  @override
  String get updateMushaf => 'Mushafı güncelle';

  @override
  String updateMushafConfirmation(String size) {
    return 'Güncellenen sayfaları indir ($size). Yeni paket indirilip doğrulanana kadar mevcut Mushaf kullanılabilir kalır.';
  }

  @override
  String get hijriCalendar => 'Hicri takvim';

  @override
  String get hijriMethod => 'Ümmü\'l-Kurâ · çevrimdışı';

  @override
  String get hijriDisclaimer =>
      'Hesaplanan tarihler yerel hilal gözleminden farklı olabilir. Ramazan ve bayram başlangıçlarını yerel yetkili mercilerden doğrulayın. Hicri gün, önceki miladi günün gün batımında başlar.';

  @override
  String get hijriAdjustment => 'Tarih düzeltmesi';

  @override
  String get hijriAdjustmentHint =>
      'Yerel takviminize göre ayarlayın. Düzeltme tüm takvime uygulanır.';

  @override
  String get hijriSources => 'Dayanaklar ve kaynaklar';

  @override
  String get hijriNoEvents => 'Bu gün için özel bir işaret yok.';

  @override
  String get hijriUnavailable =>
      'Tarih desteklenen takvim aralığının dışında (1937–2077).';

  @override
  String get hijriToday => 'Bugünün hicri tarihi';

  @override
  String get hijriCivilDate => 'Miladi tarih';

  @override
  String get hijriSunsetDate => 'Yerel akşam vaktine göre tarih';

  @override
  String get hijriCivilHint =>
      'Bugünün akşam vakti yoksa miladi günün karşılığı gösterilir.';

  @override
  String get hijriYearSuffix => 'H';

  @override
  String get hijriEventHint =>
      'Bunlar kaynak işaretleridir, kişisel fetva değildir. Bayramlar nafile oruç günü olarak işaretlenmez; hacılar için Arefe gününün hükümleri farklıdır.';

  @override
  String get appLicenses => 'Bileşen lisansları';

  @override
  String hijriMonthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muharrem',
      'm2': 'Safer',
      'm3': 'Rebiülevvel',
      'm4': 'Rebiülahir',
      'm5': 'Cemaziyelevvel',
      'm6': 'Cemaziyelahir',
      'm7': 'Recep',
      'm8': 'Şaban',
      'm9': 'Ramazan',
      'm10': 'Şevval',
      'm11': 'Zilkade',
      'm12': 'Zilhicce',
      'other': 'Hicri',
    });
    return '$_temp0';
  }

  @override
  String hijriEventName(String event) {
    String _temp0 = intl.Intl.selectLogic(event, {
      'ramadan': 'Ramazan',
      'eidFitr': 'Ramazan Bayramı',
      'arafah': 'Arefe günü',
      'eidAdha': 'Kurban Bayramı',
      'tashriq': 'Teşrik günleri',
      'ashura': 'Aşure günü',
      'whiteDays': 'Eyyâm-ı bîd · 13–15',
      'lastTenNights': 'Ramazan\'ın son on gecesi',
      'other': 'Önemli gün',
    });
    return '$_temp0';
  }

  @override
  String get appName => 'IQRO';

  @override
  String get navHome => 'Ana sayfa';

  @override
  String get navQuran => 'Kur\'an';

  @override
  String get navPlan => 'Plan';

  @override
  String get navAudio => 'Ses';

  @override
  String get navMore => 'Daha';

  @override
  String get back => 'Geri';

  @override
  String get open => 'Aç';

  @override
  String get save => 'Kaydet';

  @override
  String get cancel => 'İptal';

  @override
  String get close => 'Kapat';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get newsTitle => 'Yenilikler';

  @override
  String get newsDescription =>
      'Sitede ve uygulamada yeni kâriler, özellikler ve içerikler.';

  @override
  String get newsEmpty => 'Henüz haber yok.';

  @override
  String get newsLoadMore => 'Daha fazla göster';

  @override
  String get newsLoadError =>
      'Haberler yüklenemedi. Daha sonra tekrar deneyin.';

  @override
  String get newsAll => 'Tümü';

  @override
  String get newsFilterLabel => 'Haber türü';

  @override
  String get newsFilterReciter => 'Kâriler';

  @override
  String get newsFilterFeature => 'Özellikler';

  @override
  String get newsFilterContent => 'İçerik';

  @override
  String get newsFilterAppRelease => 'Uygulama';

  @override
  String get newsFilterGeneral => 'Genel';

  @override
  String get newsKindReciter => 'Yeni kâri';

  @override
  String get newsKindFeature => 'Yenilik';

  @override
  String get newsKindAppRelease => 'Yeni sürüm';

  @override
  String get newsKindContent => 'Yeni içerik';

  @override
  String get newsKindGeneral => 'Duyuru';

  @override
  String get newsUnread => 'Okunmadı';

  @override
  String get newsHowTo => 'Nasıl kullanılır';

  @override
  String get newsMore => 'Ayrıntılar';

  @override
  String get newsPrevious => 'Önceki';

  @override
  String get newsNext => 'Sonraki';

  @override
  String newsCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String newsBubble(int count) {
    return 'Yeni: $count. Aç';
  }

  @override
  String get continueLabel => 'Devam';

  @override
  String get done => 'Bitti';

  @override
  String get namesOfAllah => 'Esmâü\'l-Hüsnâ';

  @override
  String get namesSoonTitle => 'Bölüm hazırlanıyor';

  @override
  String get namesSoonText =>
      'İsimlerin listesi kitaplarla karşılaştırılıyor. Yakında burada olacak.';

  @override
  String get namesSound => 'Ses';

  @override
  String get namesLabelsGroup => 'Yazılar ve ses';

  @override
  String get namesLabelsLocale => 'Tür';

  @override
  String get namesSeen => 'Geçildi';

  @override
  String namesSeenCount(int seen, int total) {
    return '$seen / $total';
  }

  @override
  String get namesWheelLabel => 'İsimler çarkı: sol ve sağ ok tuşları';

  @override
  String get namesNext => 'Sonraki isim';

  @override
  String get namesOpenCard => 'Kartı aç';

  @override
  String get namesHint =>
      'Çarkı parmağınızla çevirin. Ortaya dokunmak sonraki isme geçer. Kartı açmak için çarkın altındaki isme dokunun.';

  @override
  String namesCardNumber(int number, int total) {
    return 'İsim $number / $total';
  }

  @override
  String get namesListen => 'Dinle';

  @override
  String get namesStop => 'Durdur';

  @override
  String get namesLearned => 'Öğrenildi';

  @override
  String get namesMarkLearned => 'Öğrenildi olarak işaretle';

  @override
  String get namesNoRecording =>
      'Kayıt şu anda kullanılamıyor. Bağlantınızı kontrol edip tekrar deneyin.';

  @override
  String get namesTafsir => 'Açıklama';

  @override
  String namesSource(String source) {
    return 'Kaynak: $source';
  }

  @override
  String get namesInQuran => 'Kur\'an\'da';

  @override
  String namesListSource(String source) {
    return 'İsimlerin listesi: $source';
  }

  @override
  String get namesPrevious => 'Önceki';

  @override
  String get namesFollowing => 'Sonraki';

  @override
  String get soon => 'Yakında';

  @override
  String get search => 'Ara';

  @override
  String get settings => 'Ayarlar';

  @override
  String get welcomeTitle => 'Huzurlu bir günlük pratik';

  @override
  String get welcomeBody =>
      'Tek, özel ve odaklı uygulamada okuyun, dinleyin ve ritminizi koruyun.';

  @override
  String get chooseLanguage => 'Dil seçin';

  @override
  String get chooseGoal => 'Neye odaklanmak istersiniz?';

  @override
  String get goalReading => 'Günlük okuma';

  @override
  String get goalMemorization => 'Ezber';

  @override
  String get goalPrayer => 'Namaz desteği';

  @override
  String get goalDua => 'Dua';

  @override
  String get dailyNorm => 'Rahat bir günlük hedef seçin';

  @override
  String get minutes => 'dakika';

  @override
  String get pages => 'sayfa';

  @override
  String get ayahs => 'ayet';

  @override
  String get startAsGuest => 'Özel olarak başla';

  @override
  String get guestNote =>
      'İlerlemeniz bu cihazda kaydedilir. Daha sonra hesap bağlayabilirsiniz.';

  @override
  String get greeting => 'Selamün aleyküm';

  @override
  String get continueReading => 'Okumaya devam et';

  @override
  String get read => 'Oku';

  @override
  String get nextPrayer => 'Sonraki namaz';

  @override
  String get yourRhythm => 'Ritminiz';

  @override
  String get today => 'Bugün';

  @override
  String get openPlan => 'Planı aç';

  @override
  String get calmPace => 'Sakin bir tempo';

  @override
  String get afterPrayer => 'Namaz sonrası';

  @override
  String get memorization => 'Ezber';

  @override
  String get recentReciter => 'Son kâri';

  @override
  String get duaOfDay => 'Günün duası';

  @override
  String get readingAsGuest => 'Misafir olarak okuyorsunuz';

  @override
  String get guestSyncHint => 'Başka cihazda devam etmek için giriş yapın';

  @override
  String get quranSubtitle => 'Medine Mushafı · Hafs';

  @override
  String get alFatiha => 'Fâtiha';

  @override
  String get textMode => 'Tefsir';

  @override
  String get mushafMode => 'Mushaf';

  @override
  String get mushafNightOn => 'Gece modu';

  @override
  String get mushafNightOff => 'Açık sayfa';

  @override
  String get readerPlainText => 'Arapça metin';

  @override
  String get readerSwipeHint => 'Sağa kaydırın: Arapça metin, sola: Mushaf';

  @override
  String readerPlainTextPlace(String ayah, String page) {
    return 'Ayet $ayah · s. $page';
  }

  @override
  String get selectedMushaf => 'Seçili Mushaf';

  @override
  String get chooseMushaf => 'Mushaf seçin';

  @override
  String get mushafCatalogEmpty => 'Mushaflar henüz yüklenmedi';

  @override
  String get mushafPreviewDescription => 'Hafs · IQRO düzeni · ön izleme';

  @override
  String get mushafPublishedDescription =>
      'Hafs · çevrimiçi ve çevrimdışı okuma';

  @override
  String get mushafPickerHint => 'Yakından bakmak için sayfaya dokunun';

  @override
  String get mushafMakePrimary => 'Ana Mushaf yap';

  @override
  String get mushafIsPrimary => 'Ana Mushaf';

  @override
  String get mushafTextDescription => 'Ekrana uyarlanmış net metin';

  @override
  String get mushafWebOnly =>
      'Bu yazı tipi şimdilik yalnızca web sürümünde kullanılabilir';

  @override
  String get mushafUnavailable => 'Kaynakta geçici olarak kullanılamıyor';

  @override
  String get mushafCachedDescription =>
      'İlk açılışta indirilir · ardından çevrimdışı kullanılabilir';

  @override
  String get mushafLoading => 'Sayfa ve resmî yazı tipi yükleniyor…';

  @override
  String get mushafFontError =>
      'Resmî yazı tipi açılamadı. İnternete bağlıyken yeniden deneyin.';

  @override
  String get mushafOfflineMissing =>
      'Bu sayfa henüz cihaza kaydedilmedi. İnternete bağlanıp yeniden deneyin.';

  @override
  String get continueSaved => 'Kayıtlı yerden devam et';

  @override
  String get surahs => 'Sureler';

  @override
  String get juz => 'Cüz';

  @override
  String get hizb => 'Hizb';

  @override
  String get rubElHizb => 'Rub el-hizb';

  @override
  String rubMarkJuz(String number) {
    return 'Cüz $number';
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
  String get page => 'Sayfa';

  @override
  String get surah => 'Sure';

  @override
  String get ayah => 'Ayet';

  @override
  String get quickJump => 'Hızlı geçiş';

  @override
  String get navigation => 'Gezinme';

  @override
  String get meccan => 'Mekkî';

  @override
  String get medinan => 'Medenî';

  @override
  String get noQuranData => 'Kur\'an kataloğu kullanılamıyor';

  @override
  String get quranTextNotDownloaded => 'Kur\'an metni henüz indirilmedi';

  @override
  String get quranTextDownloadsItself =>
      'İnternete bağlanın: metin kendiliğinden iner, sonra her sure çevrimdışı açılır.';

  @override
  String get offlineUsingCache => 'Çevrimdışı — kayıtlı içerik gösteriliyor';

  @override
  String get readerSettings => 'Okuma ayarları';

  @override
  String get textAppearance => 'Metin görünümü';

  @override
  String get arabicTextSize => 'Arapça metin boyutu';

  @override
  String get lineSpacing => 'Satır aralığı';

  @override
  String get ayahSpacing => 'Ayetler arası boşluk';

  @override
  String get focusMode => 'Odak modu';

  @override
  String get focusModeDescription => 'Üst çubuğu ve yardımcı ipuçlarını gizle';

  @override
  String get exitFocusMode => 'Odak modundan çık';

  @override
  String get translation => 'Meal';

  @override
  String get tafsir => 'Tefsir';

  @override
  String get loadOnDemand => 'İstek üzerine yükle';

  @override
  String get translationUnavailable =>
      'Bu dil için onaylı bir meal henüz bağlı değil.';

  @override
  String get tafsirUnavailable =>
      'Tefsir, onaylı bir kaynak seçildikten sonra kullanılabilir.';

  @override
  String get tafsirShowAll => 'Tamamını oku';

  @override
  String get tafsirCollapse => 'Daralt';

  @override
  String tafsirRangeTitle(int from, int to) {
    return '$from–$to. ayetlerin tefsiri';
  }

  @override
  String tafsirSharedNote(int from, int to, int ayah) {
    return '$from–$to. ayetlerin tefsiri — $ayah. ayete bakın';
  }

  @override
  String get bookmarkAdded => 'Favorilere eklendi';

  @override
  String get bookmarkRemoved => 'Yer imi kaldırıldı';

  @override
  String get listen => 'Dinle';

  @override
  String get tapForControls => 'Oynatıcı ve menü için dokunun';

  @override
  String get zoom => 'Yakınlaştırma';

  @override
  String get listenPage => 'Bu sayfayı dinle';

  @override
  String get audioTitle => 'Kur\'an\'ı dinleyin';

  @override
  String get chooseReciter => 'Kâri seçin';

  @override
  String get allReciters => 'Tüm kâriler';

  @override
  String get recitationStyle => 'Okuyuş stili';

  @override
  String get chooseRecitationStyle => 'Okuyuş stilini seçin';

  @override
  String get styleMurattal => 'Mürattel';

  @override
  String get styleMujawwad => 'Mücevved';

  @override
  String get styleMuallim => 'Muallim';

  @override
  String get styleKidsRepeat => 'Çocuklar için tekrarlı';

  @override
  String get refreshReciters => 'Kâri kataloğunu yenile';

  @override
  String get recitersUpdated => 'Kâri kataloğu güncellendi';

  @override
  String get recitersRefreshFailed =>
      'Katalog yenilenemedi. Kayıtlı veriler gösteriliyor.';

  @override
  String get noAudio => 'Oynatılabilir ses yok';

  @override
  String get searchReciters => 'Kâri ara';

  @override
  String get reciterNotFound => 'Kâri bulunamadı';

  @override
  String get fullReciterHint => 'Mushaf ve Ezber\'de de var';

  @override
  String showAllReciters(int count) {
    return 'Tümünü göster: $count';
  }

  @override
  String get nowPlaying => 'Şimdi çalıyor';

  @override
  String get mushafReciter => 'Mushaf kârisi';

  @override
  String get play => 'Oynat';

  @override
  String get pause => 'Duraklat';

  @override
  String get previousSurah => 'Önceki sure';

  @override
  String get nextSurah => 'Sonraki sure';

  @override
  String get previousAyah => 'Önceki ayet';

  @override
  String get nextAyah => 'Sonraki ayet';

  @override
  String get nextSurahHint => 'Yukarı çekin veya dokunun';

  @override
  String nextSurahRelease(String number) {
    return '$number. sureyi açmak için bırakın';
  }

  @override
  String get quranEnd => 'Kur’an’ın sonu';

  @override
  String quranEndNote(String surah) {
    return 'Bu son sure — $surah. Sonrası yok.';
  }

  @override
  String get toSurahList => 'Sure listesine';

  @override
  String get mediaBack10 => '10 saniye geri';

  @override
  String get mediaForward10 => '10 saniye ileri';

  @override
  String mediaSpeed(String speed) {
    return 'Hız $speed×';
  }

  @override
  String get speed => 'Hız';

  @override
  String get audioQuality => 'Ses kalitesi';

  @override
  String get playerBackground => 'Oynatıcı arka planı';

  @override
  String get qualityAutomatic => 'Otomatik';

  @override
  String get qualityEconomy => 'Veri tasarrufu';

  @override
  String get qualityStandard => 'Standart';

  @override
  String get qualityHigh => 'Yüksek';

  @override
  String audioBitrate(int bitrate) {
    return '$bitrate kb/sn';
  }

  @override
  String get range => 'Aralık';

  @override
  String get sleepTimer => 'Uyku zamanlayıcısı';

  @override
  String get repeat => 'Tekrar';

  @override
  String get repeatOff => 'Tekrar kapalı';

  @override
  String get repeatOn => 'Tekrar açık';

  @override
  String get off => 'Kapalı';

  @override
  String get backgroundPlayback => 'Arka plan ve kilit ekranı kontrolleri';

  @override
  String get dailyPlan => 'Günlük plan';

  @override
  String get dailyGoal => 'Günlük hedef';

  @override
  String get completed => 'Tamamlandı';

  @override
  String get remaining => 'Kalan';

  @override
  String get history => 'Geçmiş';

  @override
  String get manualEntry => 'Okuma ekle';

  @override
  String get addPages => 'Sayfa ekle';

  @override
  String get afterPrayerPlan => 'Namaz sonrası plan';

  @override
  String get prayer => 'Namaz vakitleri';

  @override
  String get calculationMethod => 'Hesaplama yöntemi';

  @override
  String prayerMethodSuggestion(String recommended, String current) {
    return 'Bu yer için genellikle “$recommended” yöntemi kullanılır. Şu an seçili: “$current”.';
  }

  @override
  String get prayerMethodSuggestionAccept => 'Geç';

  @override
  String get prayerMethodSuggestionKeep => 'Böyle kalsın';

  @override
  String get prayerMethodAuto =>
      'Yöntem, bulunduğunuz yerin ülkesine göre seçildi. Başka bir yöntem seçebilirsiniz; seçiminiz saklanır.';

  @override
  String prayerMethodRecommended(String name) {
    return '$name · burada önerilen';
  }

  @override
  String get prayerCalculationSettings => 'Namaz hesaplama ayarları';

  @override
  String get prayerSettingsDefault => 'Standart ikindi · elle düzeltme yok';

  @override
  String get prayerAdjustedTimes => 'vakit düzeltildi';

  @override
  String get savedOnDevice => 'Bu cihaza kaydedildi';

  @override
  String get prayerSettingsSyncPending =>
      'Ayarlar çevrimdışı çalışır ve ağ geri geldiğinde hesabınızla eşitlenir.';

  @override
  String get asrCalculation => 'İkindi hesabı';

  @override
  String get asrStandard => 'Standart';

  @override
  String get asrHanafi => 'Hanefi';

  @override
  String get asrStandardHint =>
      'Şafii, Maliki ve Hanbeli mezheplerinde kullanılan gölge katsayısı 1.';

  @override
  String get asrHanafiHint => 'Hanefi mezhebinde kullanılan gölge katsayısı 2.';

  @override
  String get manualPrayerAdjustments => 'Elle vakit düzeltmeleri';

  @override
  String get manualPrayerAdjustmentsHint =>
      'Yalnızca güvendiğiniz yerel takvimle eşleştirmek için dakika ekleyin veya çıkarın.';

  @override
  String get advancedCalculationRules => 'Gelişmiş kurallar';

  @override
  String get highLatitudeRule => 'Yüksek enlem kuralı';

  @override
  String get polarResolution => 'Kutup dairesi işleme';

  @override
  String get middleOfNight => 'Gecenin ortası';

  @override
  String get seventhOfNight => 'Gecenin yedide biri';

  @override
  String get twilightAngle => 'Alacakaranlık açısı';

  @override
  String get noPolarSubstitution => 'Değiştirme yok';

  @override
  String get nearestLatitude => 'En yakın enlem';

  @override
  String get nearestDay => 'En yakın gün';

  @override
  String get sunrise => 'Güneş';

  @override
  String get decrease => 'Azalt';

  @override
  String get increase => 'Artır';

  @override
  String get currentLocation => 'Geçerli konum';

  @override
  String get locationNotSelected => 'Konum seçilmedi';

  @override
  String get cityFallbackHint => 'Cihaz konumunu kullanın veya şehir seçin';

  @override
  String get chooseCity => 'Şehir seç';

  @override
  String get chooseCityInstead => 'Bunun yerine şehir seç';

  @override
  String get cityFallbackDescription =>
      'Şehir, kesin konum kullanılamadığında cihazda saklanan özel bir yedek seçenektir.';

  @override
  String get searchCity => 'Şehir ara';

  @override
  String get cityNotFound => 'Eşleşen şehir yok';

  @override
  String get qibla => 'Kıble';

  @override
  String get qiblaDirection => 'Kıble yönü';

  @override
  String get fromGeographicNorth => 'coğrafi kuzeyden';

  @override
  String get qiblaNorthHint =>
      'Bu canlı pusula değil, coğrafi bir açıdır. Oku izlemeden önce telefonun üstünü kuzeye hizalayın.';

  @override
  String get qiblaNorth => 'K';

  @override
  String get qiblaLiveHint =>
      'Cihaz pusulası açık: telefonu yatay tutun — ok, kıbleyi telefonun üstüne göre gösterir.';

  @override
  String get qiblaFacing => 'Kıbleye dönüksünüz';

  @override
  String get qiblaCalibrationNeeded => 'Pusulanın kalibre edilmesi gerekiyor';

  @override
  String get qiblaCalibrationHint =>
      'Telefonu havada birkaç kez sekiz çizerek hareket ettirin; metalden ve mıknatıslardan, mıknatıslı kılıflar dahil, uzak durun.';

  @override
  String get qiblaCompassUnavailable => 'Bu cihazda pusula kullanılamıyor.';

  @override
  String get prayerCalendar => 'Aylık namaz takvimi';

  @override
  String get prayerCalendarHint =>
      'Seçilen ayın tüm vakitleri çevrimdışı kullanılabilir';

  @override
  String get prayerCalendarUnavailable => 'Bu ay hesaplanamadı';

  @override
  String get prayerCalendarNeedsLocation =>
      'Önce namaz ekranında bir konum seçin';

  @override
  String get previousMonth => 'Önceki ay';

  @override
  String get nextMonth => 'Sonraki ay';

  @override
  String get prayerWidget => 'Namaz vakitleri widget\'ı';

  @override
  String get prayerWidgetHint =>
      'Şimdiki vakit, sonrakine kalan süre ve günün vakitleri ana ekranınızda, internet olmadan da görünür';

  @override
  String get homeWidgets => 'Ana ekran widget\'ları';

  @override
  String get planWidget => 'Okuma planı widget\'ı';

  @override
  String get planWidgetHint =>
      'Günlük hedef, hurma ağacı ve namaz sonrası okuma';

  @override
  String get planWidgetEmpty =>
      'Bugünün hedefini burada görmek için IQRO’da planı açın';

  @override
  String get addPrayerWidget => 'Widget ekle';

  @override
  String get homeWidgetAlreadyAdded =>
      'Widget zaten eklenmiş. Verileri güncellendi.';

  @override
  String get prayerWidgetPinRequested =>
      'IQRO widget\'ı için ana ekranınızda bir yer seçin';

  @override
  String get prayerWidgetManualAndroid =>
      'Ana ekranda boş bir alana dokunup basılı tutun, Widget\'ları açın ve IQRO\'yu seçin.';

  @override
  String get prayerWidgetManualIos =>
      'Ana ekranda boş bir yere dokunup basılı tutun, ardından Düzenle → Araç Takımı Ekle\'ye dokunun (iOS 17 ve öncesinde + düğmesine). IQRO\'yu bulun ve widget\'ı ekleyin.';

  @override
  String get prayerWidgetNeedsLocation =>
      'Önce bir konum seçip namaz vakitlerini hesaplayın';

  @override
  String get prayerLocationPrivacy =>
      'Koordinatlar yalnızca namaz vakitlerini hesaplamak için IQRO sunucusuna gönderilir. Sunucu bunları saklamaz; koordinatlar kullanım istatistiklerine de girmez.';

  @override
  String get useMyLocation => 'Konumumu kullan';

  @override
  String get locationDenied =>
      'Konum erişimi kapalı. Cihaz ayarlarından açabilirsiniz.';

  @override
  String get locationServicesDisabled => 'Telefonda konum kapalı';

  @override
  String get locationServicesDisabledBody =>
      'Konum hizmetlerini açıp IQRO\'ya dönün; namaz vakitleri otomatik olarak hesaplanacaktır.';

  @override
  String get locationPermissionRequired => 'Konum erişimi gerekli';

  @override
  String get locationPermissionRequiredBody =>
      'Namaz vakitlerini hesaplamak için bir kez izin verin. IQRO sunucusu koordinatları saklamaz.';

  @override
  String get locationUnavailable => 'Konum belirlenemedi';

  @override
  String get prayerCalculationFailed =>
      'Namaz vakitleri hesaplanamadı. Hesaplama yöntemini kontrol edip tekrar deneyin.';

  @override
  String get prayerUnavailable => 'Namaz vakitleri henüz hesaplanmadı';

  @override
  String get fajr => 'İmsak';

  @override
  String get dhuhr => 'Öğle';

  @override
  String get asr => 'İkindi';

  @override
  String get maghrib => 'Akşam';

  @override
  String get isha => 'Yatsı';

  @override
  String get memorizationTitle => 'Ezber çalışması';

  @override
  String get memorizationCreatePlan => 'Ezber planı oluştur';

  @override
  String get memorizationEditPlan => 'Planı düzenle';

  @override
  String get memorizationPlanDescription =>
      'Sureyi, ayet aralığını, günlük hedefi, bekleme süresini ve okuyuşu seçin. Plan hesabınızla eşitlenir.';

  @override
  String get memorizationDailyRepetitions => 'Günlük tekrar';

  @override
  String get memorizationPauseSeconds => 'Tekrarlar arası bekleme, sn.';

  @override
  String get memorizationReciter => 'Çalışma kârisi';

  @override
  String get memorizationWithoutAudio => 'Ses olmadan';

  @override
  String get memorizationSavePlan => 'Planı kaydet';

  @override
  String get memorizationPlanSaved => 'Ezber planı kaydedildi';

  @override
  String get memorizationRangeInvalid =>
      'Ayet aralığının başlangıç ve bitişini kontrol edin';

  @override
  String get memorizationTodayCompleted => 'Bugünün hedefi tamamlandı';

  @override
  String get memorizationRemaining => 'Kalan tekrar';

  @override
  String get repetitionTarget => 'Tekrar';

  @override
  String get again => 'Tekrar';

  @override
  String get hard => 'Zor';

  @override
  String get good => 'İyi';

  @override
  String get resetToday => 'Bugünü sıfırla';

  @override
  String get resetConfirm => 'Yalnızca bugünkü tekrar sonucu silinsin mi?';

  @override
  String get dua => 'Dua';

  @override
  String get duaSubtitle => 'Kaynağı izlenebilir dua ve zikirler';

  @override
  String get duaFavoritesSubtitle => 'Kaydedilen dualar';

  @override
  String get duaDisplayOptions => 'Gösterilecekler';

  @override
  String get duaShowTransliteration => 'Okunuş';

  @override
  String get duaShowTranslation => 'Meal';

  @override
  String duaReferenceHisn(int number) {
    return 'Hısnu\'l-Müslim, No. $number';
  }

  @override
  String duaReferenceQuran(String reference) {
    return 'Kur\'an, $reference';
  }

  @override
  String duaReferenceEntry(String source, int number) {
    return '$source, No. $number';
  }

  @override
  String duaChapterNumber(int number) {
    return 'Bölüm $number';
  }

  @override
  String duaCounterRemaining(int count) {
    return '$count kaldı';
  }

  @override
  String get duaAudioFailed => 'Ses oynatılamadı';

  @override
  String duaCount(int count) {
    return '$count dua';
  }

  @override
  String get noDuaCategories => 'Henüz dua kategorisi yok';

  @override
  String get noDuaFound => 'Eşleşen dua bulunamadı';

  @override
  String get duaSearchMinCharacters => 'Aramak için en az 2 karakter girin';

  @override
  String get duaUnavailable => 'Bu dua kullanılamıyor';

  @override
  String get cachedDuaWarning =>
      'Kaydedilmiş bir kopya gösteriliyor. Güncel sürüm doğrulandıktan sonra ses kullanılabilir.';

  @override
  String get duaAudio => 'Dua sesi';

  @override
  String get duaAudioStreaming => 'Dinlemek için internet bağlantısı gerekir';

  @override
  String get duaPractice => 'Tekrar pratiği';

  @override
  String get duaPracticeHint =>
      'Her okumadan sonra dokunun. Bu sayaç yalnızca bu ekranda tutulur.';

  @override
  String get reset => 'Sıfırla';

  @override
  String get sourceAndVerification => 'Kaynak ve doğrulama';

  @override
  String get sourceDeclared => 'Kaynak belirtildi';

  @override
  String get sourceUnavailable => 'Kaynak bilgileri kullanılamıyor';

  @override
  String get editoriallyVerified => 'Editöryal olarak doğrulandı';

  @override
  String get copyText => 'Metni kopyala';

  @override
  String get textCopied => 'Metin kopyalandı';

  @override
  String get shareDua => 'Duayı paylaş';

  @override
  String get shareReadInIqro => 'IQRO\'da oku';

  @override
  String get duaReader => 'Okuyucu';

  @override
  String get practiceStage => 'Aşama';

  @override
  String get markRepetition => 'Tekrarı say';

  @override
  String get author => 'Yazar';

  @override
  String get translator => 'Çevirmen';

  @override
  String get reviewer => 'Editör';

  @override
  String get sourceVersion => 'Kaynak sürümü';

  @override
  String get sourceReference => 'Referans';

  @override
  String get grade => 'Derece';

  @override
  String get rights => 'Kullanım koşulları';

  @override
  String get favorites => 'Favoriler';

  @override
  String get all => 'Tümü';

  @override
  String get emptyFavorites => 'Bir ayet veya duayı kaydedin; burada görünsün.';

  @override
  String get account => 'Hesap';

  @override
  String get personalProfile => 'Kişisel profil';

  @override
  String get signIn => 'Giriş yap';

  @override
  String get email => 'E-posta';

  @override
  String get invalidEmail => 'E-posta biçimini kontrol edin.';

  @override
  String get verificationCode => 'Doğrulama kodu';

  @override
  String get sendCode => 'Kodu gönder';

  @override
  String get googleContinue => 'Google ile devam et';

  @override
  String get googleOrEmail => 'veya e-posta koduyla';

  @override
  String googleSignedInAs(String email) {
    return '$email olarak giriş yapıldı';
  }

  @override
  String get verify => 'Doğrula';

  @override
  String get signOut => 'Çıkış yap';

  @override
  String get accountSwitch => 'Hesap değiştir';

  @override
  String get accountSwitchHint =>
      'Çıkış yapın ve başka bir Google hesabı veya e-posta seçin';

  @override
  String get accountSwitchHintEmail =>
      'Çıkış yapın ve başka bir e-postayla giriş yapın';

  @override
  String get devices => 'Cihazlar';

  @override
  String get currentDevice => 'Bu cihaz';

  @override
  String get noDevices => 'Cihaz bulunamadı.';

  @override
  String get feedbackTitle => 'Geri bildirim ve dini denetim';

  @override
  String get feedbackAccountHint =>
      'Metin, ses, namaz vakitleri veya uygulama hakkında bildirim gönderin.';

  @override
  String get feedbackSignInRequired => 'Talep göndermek için giriş yapın';

  @override
  String get ayahTimingsMissing => 'ayet zamanlaması yok';

  @override
  String get surahPlaysWhole =>
      'Bu kârinin bu surede ayet zamanlaması yok; surenin tamamı çalınır.';

  @override
  String get memorizationSurahUntimed =>
      'Bu kârinin bu surede ayet zamanlaması yok. Ezberlemek için başka bir kâri seçin.';

  @override
  String get feedbackDescription =>
      'Metin, zaman kodu veya namaz hesaplamalarındaki hataları dini editör ekibine bildirin.';

  @override
  String get feedbackCreate => 'Talep oluştur';

  @override
  String get feedbackCategory => 'Talep kategorisi';

  @override
  String get feedbackSubject => 'Konu';

  @override
  String get feedbackSubjectPlaceholder => 'Kısa açıklama';

  @override
  String get feedbackMessage => 'Mesaj';

  @override
  String get feedbackMessagePlaceholder =>
      'Sorunun veya notun ayrıntılı açıklaması…';

  @override
  String get feedbackSend => 'Talebi gönder';

  @override
  String get feedbackNone => 'Etkin talep yok.';

  @override
  String feedbackTicket(String id) {
    return 'Talep $id';
  }

  @override
  String feedbackTeam(String team) {
    return 'Ekip: $team';
  }

  @override
  String get feedbackNoMessages => 'Henüz mesaj yok.';

  @override
  String get feedbackAddMessage => 'Mesaj ekle';

  @override
  String get feedbackReplyPlaceholder => 'Editör veya desteğe yanıtınız';

  @override
  String get feedbackSendMessage => 'Mesaj gönder';

  @override
  String get feedbackReopen => 'Yeniden aç';

  @override
  String get feedbackCloseTicket => 'Talebi kapat';

  @override
  String get feedbackCloseConfirmation =>
      'Bu talep kapatılsın mı? Daha sonra yeniden açabilirsiniz.';

  @override
  String get feedbackNoFurtherActions =>
      'Bu talep için başka mesaj gönderilemez.';

  @override
  String get feedbackRequiredFields => 'Konu ve mesaj girin.';

  @override
  String get feedbackRateLimited =>
      'Çok fazla talep var. Daha sonra tekrar deneyin.';

  @override
  String get feedbackActionError =>
      'Talep işlemi tamamlanamadı. Daha sonra tekrar deneyin.';

  @override
  String get feedbackCategoryReligious => 'Dini içerik';

  @override
  String get feedbackCategoryLayout => 'Mushaf sayfası veya düzeni';

  @override
  String get feedbackCategoryAudio => 'Ses, zaman kodu veya okuyucu';

  @override
  String get feedbackCategoryAdvertisement => 'Reklam';

  @override
  String get feedbackCategoryTechnical => 'Teknik sorun';

  @override
  String get feedbackCategoryAccount => 'Hesap veya eşitleme';

  @override
  String get feedbackCategoryDonation => 'Bağış veya harici bağlantı';

  @override
  String get feedbackCategoryAccessibility =>
      'Erişilebilirlik veya yerelleştirme';

  @override
  String get feedbackCategoryGeneral => 'Genel öneri';

  @override
  String get feedbackCategoryOther => 'Diğer';

  @override
  String get feedbackStatusNew => 'Yeni';

  @override
  String get feedbackStatusTriaged => 'İnceleniyor';

  @override
  String get feedbackStatusProgress => 'Devam ediyor';

  @override
  String get feedbackStatusWaiting => 'Yanıtınız bekleniyor';

  @override
  String get feedbackStatusResolved => 'Çözüldü';

  @override
  String get feedbackStatusRejected => 'Reddedildi';

  @override
  String get feedbackStatusDuplicate => 'Yinelenen';

  @override
  String get feedbackStatusClosed => 'Kapalı';

  @override
  String get feedbackSupport => 'Destek';

  @override
  String get feedbackYou => 'Siz';

  @override
  String get feedbackSystem => 'Sistem';

  @override
  String get signOutConfirmation => 'Bu cihazdan çıkış yapılsın mı?';

  @override
  String get syncNow => 'Şimdi eşitle';

  @override
  String get syncHint =>
      'Yerel değişiklikleri gönderin ve diğer cihazlardan güncellemeleri alın.';

  @override
  String get language => 'Dil';

  @override
  String get theme => 'Tema';

  @override
  String get systemTheme => 'Sistem';

  @override
  String get lightTheme => 'Açık';

  @override
  String get darkTheme => 'Koyu';

  @override
  String get shareApp => 'IQRO\'yu paylaş';

  @override
  String get shareTitle => 'Sevdiklerinizi IQRO\'ya davet edin';

  @override
  String get shareBody =>
      'IQRO — Kur\'an okuma eğitmeni: sesli okuyun, uygulama okumanızı kontrol etsin. Ayrıca sesli tilavet, namaz vakitleri, dualar ve kurslar.';

  @override
  String get shareButton => 'Uygulamayı paylaş';

  @override
  String get copyLink => 'Bağlantıyı kopyala';

  @override
  String get linkCopied => 'Bağlantı kopyalandı';

  @override
  String get referralSummary => 'Davetleriniz';

  @override
  String get invited => 'Davet edilen';

  @override
  String get qualified => 'Onaylanan';

  @override
  String get rewardBalance => 'Ödül bakiyesi';

  @override
  String get referralRequiresAccount =>
      'Kişisel davet bağlantısı e-posta doğrulamasından sonra açılır.';

  @override
  String get remoteCopy => 'Kampanya metni IQRO tarafından yönetiliyor';

  @override
  String get bundledCopy => 'Yerleşik paylaşım metni kullanılıyor';

  @override
  String get networkError => 'IQRO\'ya ulaşılamadı';

  @override
  String get sessionExpired =>
      'Oturumunuz sona erdi. Çevrimdışı çalışmalarınız güvende.';

  @override
  String get syncConflict => 'Diğer cihazınızda daha yeni ilerleme var.';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get offline => 'Çevrimdışı';

  @override
  String get offlineMushaf => 'Çevrimdışı Mushaf';

  @override
  String get offlineMushafDescription =>
      'Tüm sayfaları ve ayet haritasını indirin. Dosyalar etkinleştirilmeden önce doğrulanır.';

  @override
  String get downloadForOffline => 'İndir';

  @override
  String get mushafDownloading => 'Mushaf indiriliyor';

  @override
  String get mushafAvailableOffline => 'Çevrimdışı kullanılabilir';

  @override
  String get mushafDownloadFailed =>
      'İndirme durdu. Kaydedilen yerden devam edebilirsiniz.';

  @override
  String get resumeDownload => 'Devam et';

  @override
  String get offlineAudio => 'Çevrimdışı ses';

  @override
  String get offlineAudioDescription =>
      'Bu kıraatin 114 sûresinin tamamını indirin. Her dosya etkinleştirilmeden önce doğrulanır.';

  @override
  String get audioDownloading => 'Ses indiriliyor';

  @override
  String get audioAvailableOffline => 'Ses çevrimdışı kullanılabilir';

  @override
  String get audioDownloadFailed =>
      'Ses indirme durdu. Kaydedilen yerden devam edebilirsiniz.';

  @override
  String get audioOfflineUnavailable =>
      'Bu kayıt çevrimdışı indirme için lisanslı değil.';

  @override
  String get offlineStorage => 'Çevrimdışı depolama';

  @override
  String get offlineStorageSettingsSubtitle =>
      'İndirilen Mushaf sayfaları, sesler ve namaz kursu resimleri';

  @override
  String offlineStorageUsed(String size) {
    return 'Çevrimdışı kullanılan: $size';
  }

  @override
  String get offlineStorageDescription =>
      'Burada yalnızca uygulamanın indirdiği dosyalar gösterilir. Hiçbir şey otomatik olarak silinmez.';

  @override
  String offlineStorageQuota(String size) {
    return 'Uygulama sınırı: $size';
  }

  @override
  String get offlineStorageQuotaExceeded =>
      'Bu paket çevrimdışı depolama sınırına sığmıyor. Önce gereksiz bir paketi silin.';

  @override
  String downloadOfflineConfirmation(String size) {
    return 'Tam paket yaklaşık $size kullanacak. İndirme başlatılsın mı?';
  }

  @override
  String get downloadedContent => 'İndirilen içerik';

  @override
  String get noOfflinePackages => 'Henüz çevrimdışı paket indirilmedi.';

  @override
  String get noOfflinePackagesHint =>
      'Çevrimdışı kullanmak için «Ses» sekmesinden bir kâri veya «Kur\'an» sekmesinden Mushaf sayfalarını indirin. Namaz öğrenimi görselleri kursun içinden indirilir. İndirdikleriniz burada görünür.';

  @override
  String get offlineStorageGetAudio => 'Ses indir';

  @override
  String get offlineStorageGetMushaf => 'Mushaf indir';

  @override
  String get storageReadFailed => 'Çevrimdışı depolama okunamadı';

  @override
  String get tryAgain => 'Lütfen tekrar deneyin.';

  @override
  String get refresh => 'Yenile';

  @override
  String get deleteOfflinePackage => 'Çevrimdışı paketi sil';

  @override
  String deleteOfflinePackageConfirmation(String name, String size) {
    return '“$name” ($size) bu cihazdan silinsin mi? Çevrimdışı kullanım için tekrar indirmeniz gerekir.';
  }

  @override
  String deletePlayingAudioConfirmation(String name, String size) {
    return '“$name” şu anda çalıyor. Oynatıcı durdurulup çevrimdışı paket ($size) bu cihazdan silinsin mi?';
  }

  @override
  String get offlinePackageDeleted => 'Çevrimdışı paket silindi';

  @override
  String get offlinePackageDeleteFailed => 'Çevrimdışı paket silinemedi';

  @override
  String packageTotalSize(String size) {
    return 'tam boyut $size';
  }

  @override
  String get completeMushafPages => 'Eksiksiz Mushaf sayfaları';

  @override
  String get offlinePreviousVersion => 'Önceki sürüm';

  @override
  String get completeRecitation => 'Eksiksiz Kur\'an tilaveti';

  @override
  String get downloadInProgress => 'İndirme sürüyor';

  @override
  String get downloadFailed => 'İndirme kesildi';

  @override
  String get notReady => 'Hazır değil';

  @override
  String get availableOffline => 'Çevrimdışı kullanılabilir';

  @override
  String get moreTools => 'Pratik ve araçlar';

  @override
  String get books => 'Kitaplar';

  @override
  String get quizzes => 'Testler';

  @override
  String get support => 'Destek';

  @override
  String get privacy => 'Gizlilik';

  @override
  String get analyticsTitle => 'Kullanım istatistikleri';

  @override
  String get analyticsCardText =>
      'Onayınızla, hangi bölümlerin yararlı olduğunu anlamak için uygulama kullanımını Google Analytics ile sayarız. Onay vermeseniz de uygulama aynı şekilde çalışır.';

  @override
  String get analyticsPolicy => 'Gizlilik politikası';

  @override
  String get analyticsAccept => 'Kabul et';

  @override
  String get analyticsDecline => 'Reddet';

  @override
  String get analyticsStateGranted =>
      'İstatistiğe izin verdiniz: Google Analytics bu cihazda açık.';

  @override
  String get analyticsStateDenied =>
      'İstatistiği reddettiniz: Google Analytics bu cihazda kapalı.';

  @override
  String get analyticsStateUnset =>
      'Henüz seçim yapmadınız. Seçim yapana kadar Google Analytics kapalı kalır.';

  @override
  String get analyticsReminderText =>
      'IQRO\'yu bir aydır kullanıyorsunuz. Google Analytics ile kullanım istatistiklerine izin verin; bu, uygulamayı geliştirmemize yardımcı olur. İzin vermeseniz de uygulama aynı şekilde çalışır.';

  @override
  String get analyticsReminderAccept => 'İzin ver';

  @override
  String get analyticsReminderDecline => 'Hayır, teşekkürler';

  @override
  String get reminders => 'Hatırlatıcılar';

  @override
  String get remindersSubtitle => 'Namaz ve ezan';

  @override
  String get notificationAccess => 'Bildirimlere izin verin';

  @override
  String get notificationAccessBody =>
      'IQRO, uygulama kapalıyken bile seçtiğiniz saatte hatırlatır.';

  @override
  String get notificationsForReminders => 'Hatırlatmalar için bildirimler';

  @override
  String get notificationsOff => 'Bildirimler kapalı';

  @override
  String get allowNotifications => 'Bildirimlere izin ver';

  @override
  String get notificationDenied => 'Bildirimler cihaz ayarlarında kapalı.';

  @override
  String get approximateDelivery =>
      'Pil tasarrufu için sistem bildirimleri kısa bir gecikmeyle iletebilir.';

  @override
  String get prayerReminders => 'Namaz hatırlatıcıları';

  @override
  String get adhan => 'Ezan';

  @override
  String get adhanMakkah => 'Mekke';

  @override
  String get adhanMadinah => 'Medine';

  @override
  String get adhanSystemSound => 'Standart';

  @override
  String get adhanHint =>
      'Namaz vaktinde kısa ezan. Telefonun sesi açık olmalıdır.';

  @override
  String get prayerReminderSetup =>
      'Önce Namaz vakitleri bölümünde hesaplama yöntemini ve konumu ayarlayın.';

  @override
  String get quranReviewReminders => 'Kur’an tekrarı';

  @override
  String get addReminder => 'Hatırlatıcı ekle';

  @override
  String get noReminders => 'Henüz tekrar hatırlatıcısı yok.';

  @override
  String get reviewReminder => 'Ayet tekrarı';

  @override
  String get reminderTime => 'Saat';

  @override
  String get reminderDays => 'Günler';

  @override
  String get everyDay => 'Her gün';

  @override
  String get signal => 'Uyarı';

  @override
  String get sound => 'Sesli';

  @override
  String get vibration => 'Titreşim';

  @override
  String get silent => 'Sessiz';

  @override
  String get timezone => 'Saat dilimi';

  @override
  String get deviceTimezone => 'Cihaz saat dilimi';

  @override
  String get fixedTimezone => 'Sabit';

  @override
  String get timezoneName => 'IANA saat dilimi';

  @override
  String get startAyah => 'İlk ayet';

  @override
  String get endAyah => 'Son ayet';

  @override
  String get delete => 'Sil';

  @override
  String get deleteReminderConfirm => 'Bu hatırlatıcı silinsin mi?';

  @override
  String get reminderSaved => 'Hatırlatıcı kaydedildi';

  @override
  String get mondayShort => 'Pzt';

  @override
  String get tuesdayShort => 'Sal';

  @override
  String get wednesdayShort => 'Çar';

  @override
  String get thursdayShort => 'Per';

  @override
  String get fridayShort => 'Cum';

  @override
  String get saturdayShort => 'Cmt';

  @override
  String get sundayShort => 'Paz';

  @override
  String get readerHaptics => 'Sayfa çevirme titreşimi';

  @override
  String get readerHapticsHint =>
      'Mushaf sayfası değiştiğinde kısa titreşim. Android dokunma titreşimi de açık olmalıdır.';

  @override
  String get readerHapticsHintIos =>
      'Mushaf sayfası değiştiğinde kısa titreşim.';

  @override
  String get mushafPageCaching =>
      'Sayfalar okudukça yüklenir. Açılan sayfalar ve yazı tipleri cihazda saklanır ve çevrimdışı kullanılabilir.';

  @override
  String get planCreditedToday => 'Bugün kaydedilen';

  @override
  String get planGoalLabel => 'Günlük hedef';

  @override
  String get planEditGoal => 'Hedefi değiştir';

  @override
  String get planGoalReached => 'Günlük hedefe ulaşıldı';

  @override
  String planRemainingAmount(String amount) {
    return 'Hedefe kalan: $amount';
  }

  @override
  String planGoalAmount(String amount) {
    return 'Hedef: $amount';
  }

  @override
  String planCreditedAmount(String amount) {
    return 'Kaydedilen: $amount';
  }

  @override
  String get planManualEntry => 'Okumayı elle ekle';

  @override
  String get planManualHelp =>
      'Henüz sayılmamış okumayı ekleyin. Bu, günlük hedefinizi değil bugünkü ilerlemenizi artırır.';

  @override
  String get planHowCounted => 'İlerleme nasıl hesaplanır';

  @override
  String get planPagesHelp =>
      'Okuyucuda sonraki sayfaya geçmek otomatik olarak bir sayfa ekler. Elle girilen kayıtlar da sayılır. Sayfa çevirmek, sayfayı okuduğunuzu doğrulamaz.';

  @override
  String get planMinutesHelp =>
      'Okuyucuda etkin geçirilen süre otomatik sayılır. Elle eklenen dakikalar da ilerlemeye dahildir.';

  @override
  String get planAyahsHelp =>
      'Okuyucuda ayetler arasında sırayla ilerlemek otomatik sayılır. Elle eklenen ayetler de ilerlemeye dahildir.';

  @override
  String get planDailyHelp =>
      'İlerleme her gün ayrı hesaplanır. Hedefi değiştirmek ilerlemeyi sıfırlamaz; önceki günler geçmişte kalır.';

  @override
  String get planResetHelp =>
      'Namaz sonrası kayıtları − düğmesiyle azaltabilirsiniz. Bu ekranda bugünkü tüm ilerleme sıfırlanamaz.';

  @override
  String get planPrayerTitle => 'Namaz sonrası okuma';

  @override
  String get planPrayerSummary =>
      'Günlük hedefiniz beş namaza bölünür. Her yeni gün kendiliğinden yeniden başlar — okuduğunuzu işaretlemeniz yeterli.';

  @override
  String get planEditPrayer => 'Bugünkü kayıtları düzenle';

  @override
  String get planPrayerInstructions =>
      'Günlük hedefiniz beş namaza bölünür ve her yeni güne kendiliğinden geçer — yeniden girmeniz gerekmez. Okuduktan sonra «İşaretle»ye dokunun. Tam miktarı + ve − ile düzeltebilirsiniz. Okuma kaldığınız yerden devam eder.';

  @override
  String planPrayerPortion(String amount) {
    return 'Pay: $amount';
  }

  @override
  String get planPrayerMark => 'İşaretle';

  @override
  String planRemovePage(String prayer) {
    return 'Bir sayfa çıkar: $prayer';
  }

  @override
  String planAddPage(String prayer) {
    return 'Bir sayfa ekle: $prayer';
  }

  @override
  String get planUnavailable =>
      'Plan güncellenemedi. Kayıtlı ilerleme gösteriliyor; başarılı güncellemeden sonra değişiklik yapabilirsiniz.';

  @override
  String get planGoalHint =>
      'Günlük hedefinizi dakika, sayfa veya ayet olarak seçin. Bu, hedef belirler; tamamlanan okumayı kaydetmez.';

  @override
  String planBestStreak(String streak) {
    return 'En uzun seri: $streak';
  }

  @override
  String planActiveTime(String amount) {
    return 'Etkin okuma: $amount';
  }

  @override
  String planPages(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString sayfa';
  }

  @override
  String planMinutes(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString dakika';
  }

  @override
  String planAyahs(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString ayet';
  }

  @override
  String planStreak(num count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Üst üste $countString gün';
  }

  @override
  String get palmTitle => 'Hurma ağacınız';

  @override
  String get palmStageSeed => 'Hurma çekirdeği';

  @override
  String get palmStageSprout => 'Filiz';

  @override
  String get palmStageSeedling => 'Fidan';

  @override
  String get palmStageYoungPalm => 'Genç hurma';

  @override
  String get palmStagePalm => 'Hurma ağacı';

  @override
  String get palmStageFruitingPalm => 'Meyve veren hurma';

  @override
  String get palmMoodPlanting => 'Çekirdeği ekin: ilk sayfanızı okuyun';

  @override
  String get palmMoodFlourishing =>
      'Bugünkü hedef tamam — hurma güneşe uzanıyor';

  @override
  String get palmMoodGrowing => 'Bugünkü okumanız hurmanızı besliyor';

  @override
  String get palmMoodWaiting => 'Hurmanız bugünkü okumanızı bekliyor';

  @override
  String get palmMoodResting =>
      'Hurmanız gölgede dinleniyor. Tek bir sayfa bile onu sevindirir';

  @override
  String palmNextStage(String stage) {
    return 'Sıradaki: $stage';
  }

  @override
  String get palmFullyGrown => 'Tamamen büyüdü — bereketle meyve versin';

  @override
  String get palmHowItGrows =>
      'Okuma günü +1, tamamlanan hedef +2. Kaçırılan günler hurmaya zarar vermez, sadece dinlenir.';

  @override
  String get planSummaryTitle => 'İlerleme özeti';

  @override
  String planSummaryRange(num days) {
    return 'Son $days gün';
  }

  @override
  String get planReadingDays => 'okuma günü';

  @override
  String get planCompletedDays => 'tamamlanan hedef';

  @override
  String get planPartialDays => 'kısmi gün';

  @override
  String get planCalendarTitle => 'İlerleme takvimi';

  @override
  String get planCalendarHint =>
      'Hedefi, okumayı ve namaz sonrası işaretleri görmek için bir gün seçin.';

  @override
  String get planCalendarEmpty => 'Bu dönem için veri yok.';

  @override
  String get planSelectedDay => 'Seçili gün';

  @override
  String get planRelatedTools => 'İlgili bölümler';

  @override
  String get planHistoryEmpty => 'Bu dönem için okuma kaydı yok.';

  @override
  String planPrayerCount(num count) {
    return 'Namaz sonrası işaretler: $count';
  }

  @override
  String planAutomaticSessions(num count) {
    return 'Otomatik oturumlar: $count';
  }

  @override
  String get planManualRecord => 'Elle eklendi';

  @override
  String get planEditEntry => 'Kaydı düzenle';

  @override
  String get planDeleteEntry => 'Kaydı sil';

  @override
  String get planDeleteEntryTitle => 'Kayıt silinsin mi?';

  @override
  String get planDeleteEntryConfirm =>
      'Bu elle eklenen kayıt silinecek ve ilerleme yeniden hesaplanacak.';

  @override
  String get planReadingAmount => 'Miktar';

  @override
  String get planReadingDate => 'Okuma tarihi';

  @override
  String get planStateNoGoal => 'Hedef yok';

  @override
  String get planStatePending => 'Bugün';

  @override
  String get planStateMissed => 'Kaçırıldı';

  @override
  String get planStatePartial => 'Kısmi';

  @override
  String get planStateCompleted => 'Tamamlandı';

  @override
  String planDays(num count) {
    return '$count gün';
  }

  @override
  String get salahTitle => 'Namaz öğrenimi';

  @override
  String get salahHint => 'Adım adım: abdest ve beş vakit namaz';

  @override
  String salahLessonsProgress(int done, int total) {
    return '$total dersten $done tamamlandı';
  }

  @override
  String get salahContinue => 'Devam et';

  @override
  String get salahStart => 'Başla';

  @override
  String salahStepOf(int current, int total) {
    return 'Adım $current/$total';
  }

  @override
  String salahRakatOf(int current, int total) {
    return 'Rekât $current/$total';
  }

  @override
  String get salahBack => 'Geri';

  @override
  String get salahNext => 'İleri';

  @override
  String get salahFinish => 'Bitir';

  @override
  String get salahNextStep => 'Sonraki adım';

  @override
  String get salahPreviousStep => 'Önceki adım';

  @override
  String get salahModeLearn => 'Öğren';

  @override
  String get salahModePractice => 'Pratik';

  @override
  String get salahDisplayOptions => 'Gösterilecekler';

  @override
  String get salahShowArabic => 'Arapça metin';

  @override
  String get salahShowTransliteration => 'Okunuş';

  @override
  String get salahShowTranslation => 'Meal';

  @override
  String get salahStepAudio => 'Adımın seslendirmesi';

  @override
  String get salahNotes => 'Bu adımla ilgili notlar';

  @override
  String get salahNoteHelp => 'Açıklama';

  @override
  String get salahNoteWarning => 'Önemli';

  @override
  String get salahNoteClose => 'Notu kapat';

  @override
  String salahMinutes(int count) {
    return '$count dk';
  }

  @override
  String get salahLessonCompleted => 'Ders tamamlandı';

  @override
  String get salahStatusCompleted => 'Tamamlandı';

  @override
  String get salahStatusInProgress => 'Devam ediyor';

  @override
  String get salahUnavailable => 'Kurs henüz kullanılamıyor';

  @override
  String get salahLessonNotFound => 'Bu ders kursta yok';

  @override
  String get salahRulingShart => 'Şart';

  @override
  String get salahRulingRukn => 'Rükün';

  @override
  String get salahRulingWajib => 'Vacip';

  @override
  String get salahRulingSunnah => 'Sünnet';

  @override
  String get salah3dSchematic => 'Şematik 3D çizim';

  @override
  String get salah3dPlay => 'Hareketi oynat';

  @override
  String get salah3dPause => 'Hareketi duraklat';

  @override
  String salah3dSpeed(String speed) {
    return 'Hareket hızı: $speed';
  }

  @override
  String get salah3dReplay => 'Tekrar oynat';

  @override
  String get salah3dTurnLeft => 'Sola çevir';

  @override
  String get salah3dTurnRight => 'Sağa çevir';

  @override
  String get salah3dResetView => 'Görünümü sıfırla';

  @override
  String get salahOfflineTitle => 'Çevrimdışı görseller';

  @override
  String get salahOfflineImages => 'Kursun görselleri';

  @override
  String get salahOfflineSaved => 'Bu cihaza kaydedildi';

  @override
  String get salahOfflineUpdateAvailable => 'Yeni sürüm mevcut';

  @override
  String get salahOfflineUpdate => 'Güncelle';

  @override
  String get accountSignOutEverywhere => 'Tüm cihazlardan çık';

  @override
  String get accountSignOutEverywhereTitle =>
      'Tüm oturumlar sonlandırılsın mı?';

  @override
  String get accountSignOutEverywhereDescription =>
      'Geçerli oturum ve diğer cihazlardaki girişler iptal edilir. Devam etmek için yeni bir e-posta kodu gerekir.';

  @override
  String get accountSignOutEverywhereConfirm => 'Her yerden çıkışı onayla';

  @override
  String get accountSignOutEverywhereError =>
      'Tüm oturumlar sonlandırılamadı. Tekrar deneyin.';

  @override
  String get accountDangerZone => 'Tehlikeli alan';

  @override
  String get accountDeletionTitle => 'Hesap silme';

  @override
  String get accountDeletionDescription =>
      'E-posta yeniden doğrulandıktan sonra 7 günlük iptal süresi başlar. Bu süre bitmeden geri alınamaz silme yapılmaz.';

  @override
  String get accountDelete => 'Hesabı sil';

  @override
  String get accountDeletionRequestTitle => 'Hesap silme planlansın mı?';

  @override
  String get accountDeletionRequestDescription =>
      'Normal erişim hemen engellenir. 7 gün sonra eşitlenen veriler silinir ve hesap anonimleştirilir.';

  @override
  String get accountDeletionCancelTitle => 'Silme iptal edilsin mi?';

  @override
  String get accountDeletionCancelDescription =>
      'Hesabı geri yüklemek için yeni bir tek kullanımlık kodla e-posta sahipliğini doğrulayın.';

  @override
  String accountSendCodeTo(String email) {
    return '$email adresine kod gönder';
  }

  @override
  String get accountConfirmDeletion => 'Silmeyi onayla';

  @override
  String get accountRestore => 'Hesabı geri yükle';

  @override
  String get accountNewCode => 'Yeni kod iste';

  @override
  String get accountPendingDeletionTitle => 'Hesap silme planlandı';

  @override
  String accountPendingDeletionDescription(String date) {
    return 'Hesap ve eşitlenen veriler $date tarihinden sonra silinecek. O zamana kadar e-posta doğrulamasıyla silme iptal edilebilir.';
  }

  @override
  String get accountCancelDeletion => 'Silmeyi iptal et';

  @override
  String get accountDeletionScheduledNotice =>
      'Hesap silme planlandı. Belirtilen tarihe kadar iptal edebilirsiniz.';

  @override
  String get accountDeletionCancelledNotice => 'Hesap silme iptal edildi.';

  @override
  String get accountCodeSendError => 'Kod gönderilemedi. Tekrar deneyin.';

  @override
  String get accountCodeVerifyError => 'Kod doğrulanamadı.';

  @override
  String get accountCodeExpired => 'Onayın süresi doldu. Yeni kod isteyin.';

  @override
  String get accountActionError => 'Hesap işlemi tamamlanamadı.';

  @override
  String downloadOfflineSurahsConfirmation(int count, String size) {
    return 'Sure sayısı: $count, yaklaşık $size. İndirme başlatılsın mı?';
  }

  @override
  String audioOfflineSurahs(int count) {
    return 'Cihazdaki sureler: $count';
  }

  @override
  String audioOfflineNewSurahs(int count) {
    return 'Yeni sureler: $count';
  }

  @override
  String get apiErrorEmailInvalid =>
      'Kod geçersiz veya oturum değişti. Yeni kod isteyin.';

  @override
  String get apiErrorEmailExpired => 'Kodun süresi doldu. Yeni kod isteyin.';

  @override
  String get apiErrorEmailDelivery =>
      'Kod gönderilemedi. Daha sonra tekrar deneyin.';

  @override
  String get apiErrorGoogleFailed =>
      'Google ile giriş yapılamadı. Tekrar deneyin veya e-posta koduyla giriş yapın.';

  @override
  String get apiErrorGoogleEmailUnverified =>
      'Bu Google hesabının e-postası doğrulanmamış. E-posta koduyla giriş yapın.';

  @override
  String get apiErrorGoogleUnavailable =>
      'Google ile giriş şu anda kullanılamıyor. E-posta koduyla giriş yapın.';

  @override
  String get apiErrorRateLimited =>
      'Çok fazla deneme. Daha sonra tekrar deneyin.';

  @override
  String get apiErrorInstallationMissing =>
      'Cihaz oturumu kayboldu. Yeni kod isteyin.';

  @override
  String get apiErrorLinkUnavailable =>
      'Bu giriş mevcut oturumda tamamlanamaz.';

  @override
  String get apiErrorIdentityLinked => 'Bu e-posta başka bir hesaba bağlı.';

  @override
  String get apiErrorReauthRequired =>
      'Bu işlem için yeni bir e-posta kodu gerekir.';

  @override
  String get apiErrorLifecycleUnavailable =>
      'Bu hesap işlemi şu anda kullanılamıyor.';

  @override
  String get apiErrorCurrentDevice =>
      'Geçerli cihaz için normal çıkışı kullanın.';

  @override
  String get apiErrorDeviceNotFound =>
      'Cihaz zaten bağlantısı kesilmiş veya kullanılamıyor.';

  @override
  String get apiErrorCursorExpired =>
      'Senkronizasyon geçmişi eskidi. Tam eşitleme yapılıyor.';

  @override
  String get apiErrorUnknown => 'Daha sonra tekrar deneyin.';

  @override
  String get tajweedLegendAyah => 'Bu ayetteki tecvid kuralları';

  @override
  String get tajweedWordTitle => 'Bu kelimedeki tecvid';

  @override
  String get tajweedRuleTitle => 'Tecvid kuralı';

  @override
  String get tajweedWhyHere => 'Neden burada';

  @override
  String get tajweedWhenApplies => 'Ne zaman uygulanır';

  @override
  String tajweedWordRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu kelimede $count kural',
    );
    return '$_temp0';
  }

  @override
  String get tajweedNamesLabel => 'Kural adları';

  @override
  String get tajweedNamesSimple => 'Sade';

  @override
  String get tajweedNamesTerms => 'Terimler';

  @override
  String get tajweedHowDetail => 'Nasıl okunur — ayrıntılı';

  @override
  String tajweedCounts(String counts) {
    return 'Hareke: $counts';
  }

  @override
  String get tajweedHowToRead => 'Nasıl okunur';

  @override
  String get tajweedOccurrencesAyah => 'Bu ayette nerede';

  @override
  String get tajweedListen => 'Kelimeyi dinle';

  @override
  String get tajweedStop => 'Durdur';

  @override
  String get tajweedSlow => '0,75×';

  @override
  String get tajweedSlowLabel => 'Daha yavaş, 0,75×';

  @override
  String get tajweedClose => 'Kapat';

  @override
  String get tajweedReviewNote =>
      'Bu açıklamalar bir tecvid hocası tarafından gözden geçiriliyor.';

  @override
  String get tajweedAudioError => 'Kelime çalınamadı.';

  @override
  String get tajweedAudioUnavailable =>
      'Hiçbir kârinin bu kelimeler için zamanlaması yok, tek başına çalınamazlar. Ayetin tamamını dinleyebilirsiniz.';

  @override
  String get tajweedBreakdown => 'Tecvid incelemesi';

  @override
  String get tajweedPlayAyah => 'Ayetin tamamını dinle';

  @override
  String tajweedStepOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String tajweedStepNumber(int number) {
    return 'Adım $number';
  }

  @override
  String get tajweedPrevious => 'Geri';

  @override
  String get tajweedNext => 'İleri';

  @override
  String get tajweedToSummary => 'Özet';

  @override
  String get tajweedDone => 'Tamam';

  @override
  String get tajweedSummary => 'Özet';

  @override
  String get tajweedSummaryTitle => 'Bu ayette geçen kurallar';

  @override
  String get tajweedRestart => 'Baştan başla';

  @override
  String get tajweedBackToSummary => 'Özete dön';

  @override
  String get tajweedNextStep => 'Sonraki adım';

  @override
  String get tajweedPreviousStep => 'Önceki adım';

  @override
  String get tajweedCourseTitle => 'Tecvid';

  @override
  String get tajweedCourseHint => 'Adım adım okuma kuralları';

  @override
  String tajweedCourseProgress(int completed, int total) {
    return '$total dersten $completed';
  }

  @override
  String get tajweedCourseStart => 'Kursa başla';

  @override
  String get tajweedCourseContinue => 'Devam et';

  @override
  String get tajweedCourseAllCompleted => 'Tüm dersler tamamlandı';

  @override
  String get tajweedCourseStatusCompleted => 'Tamamlandı';

  @override
  String get tajweedCourseStatusInProgress => 'Başlandı';

  @override
  String tajweedCourseStepOf(int current, int total) {
    return 'Adım $current/$total';
  }

  @override
  String get tajweedCourseRule => 'Kural';

  @override
  String get tajweedCourseStepExplanation => 'Açıklama';

  @override
  String get tajweedCourseStepTable => 'Tablo';

  @override
  String get tajweedCourseStepPractise => 'Nasıl çalışılır';

  @override
  String get tajweedCourseLetters => 'Kuralın harfleri';

  @override
  String tajweedCourseExampleOf(int current, int total) {
    return 'Örnek $current/$total';
  }

  @override
  String tajweedCourseAyahReference(int surah, int ayah) {
    return '$surah. sure, $ayah. ayet';
  }

  @override
  String get tajweedCourseMoreExamples => 'Daha fazla örnek';

  @override
  String get tajweedCourseExamplesLoading => 'Kur\'an\'dan örnekler seçiliyor…';

  @override
  String get tajweedCourseExamplesError => 'Örnekler yüklenemedi.';

  @override
  String get tajweedCourseRetry => 'Tekrar dene';

  @override
  String get tajweedCourseFindTitle => 'Kuralı ayette bulun';

  @override
  String tajweedCourseFindPrompt(String rule) {
    return '$rule bulunan kelimeye dokunun.';
  }

  @override
  String tajweedCourseFindCorrect(String rule) {
    return 'Doğru! Burada $rule var.';
  }

  @override
  String get tajweedCourseFindWrong =>
      'Bu kelimede yok — başka bir kelime deneyin.';

  @override
  String get tajweedCourseShowAnswer => 'Cevabı göster';

  @override
  String tajweedCourseAnswerShown(String rule) {
    return '$rule burada.';
  }

  @override
  String get tajweedCourseAnotherAyah => 'Başka bir ayet';

  @override
  String get tajweedCourseFinish => 'Dersi bitir';

  @override
  String get tajweedCourseLessonCompleted => 'Ders tamamlandı';

  @override
  String tajweedCourseNextLesson(String title) {
    return 'Sonraki ders: $title';
  }

  @override
  String get tajweedCourseAllLessons => 'Tüm dersler';

  @override
  String get tajweedCourseUnavailable => 'Kurs henüz kullanılamıyor.';

  @override
  String tajweedCourseChapterCount(int completed, int total) {
    return '$completed/$total';
  }

  @override
  String tajweedCourseChapterProgress(int completed, int total) {
    return 'Tamamlanan dersler: $completed / $total';
  }

  @override
  String tajweedCourseChapterOf(String chapter, int completed, int total) {
    return '$chapter: $completed / $total';
  }

  @override
  String get tajweedCourseLessonOpen => 'Başla';

  @override
  String get tajweedCourseWhatToDo => 'Ne yapmalı';

  @override
  String get tajweedCourseWhen => 'Ne zaman';

  @override
  String get tajweedCourseLooks => 'Nasıl görünür';

  @override
  String get tajweedCourseHear => 'Dinle';

  @override
  String get tajweedCourseDetails => 'Ayrıntılı açıklama';

  @override
  String get tajweedCourseListenFor => 'Şuna dikkat edin';

  @override
  String get tajweedCourseLearned => 'Bu kuralı öğrendiniz';

  @override
  String get tajweedPracticeTitle => 'Tecvid alıştırması';

  @override
  String get tajweedPracticeShort => 'Alıştırma';

  @override
  String get tajweedPracticeDescription =>
      'Tamamladığınız derslerden görevler: kuralı ayette bulun, adını söyleyin, kulakla tanıyın.';

  @override
  String get tajweedPracticeCta =>
      'Tamamladığınız kuralları Kur\'an\'ın tamamından ayetlerle pekiştirin.';

  @override
  String get tajweedPracticeOpen => 'Alıştırmayı aç';

  @override
  String get tajweedPracticeStart => 'Alıştırmaya başla';

  @override
  String get tajweedPracticeNoLessons =>
      'Önce kurstan en az bir dersi tamamlayın: alıştırma tamamladığınız kurallardan oluşur.';

  @override
  String get tajweedPracticeToCourse => 'Kursa dön';

  @override
  String get tajweedPracticeScore => 'Puan';

  @override
  String get tajweedPracticeStreak => 'Seri';

  @override
  String tajweedPracticeStreakDays(int count) {
    return '$count gün üst üste';
  }

  @override
  String tajweedPracticeReviewCount(int count) {
    return 'Tekrar edilecek: $count';
  }

  @override
  String get tajweedPracticeLearned => 'Tamamlanan kurallar';

  @override
  String tajweedPracticeTaskOf(int current, int total) {
    return 'Görev $current/$total';
  }

  @override
  String get tajweedPracticeReviewBadge => 'Tekrar';

  @override
  String tajweedPracticeFindPrompt(String rule) {
    return 'Ayette bulun: $rule';
  }

  @override
  String get tajweedPracticeIdentifyPrompt => 'İşaretli yerdeki kural hangisi?';

  @override
  String get tajweedPracticeListenPrompt => 'Dinleyin ve kuralı belirleyin';

  @override
  String get tajweedPracticeOptions => 'Cevaplar';

  @override
  String get tajweedPracticeCorrect => 'Doğru!';

  @override
  String tajweedPracticeWrong(String rule) {
    return 'Değil. Burada $rule var.';
  }

  @override
  String get tajweedPracticeLoading => 'Görevler hazırlanıyor…';

  @override
  String get tajweedPracticeError => 'Görevler hazırlanamadı.';

  @override
  String get tajweedPracticeNext => 'İleri';

  @override
  String get tajweedPracticePrevious => 'Geri';

  @override
  String get tajweedPracticeFinish => 'Bitir';

  @override
  String tajweedPracticeSummary(int correct, int total) {
    return '$total görevden $correct doğru';
  }

  @override
  String get tajweedPracticeAgain => 'Tekrar';

  @override
  String get coursesTitle => 'Kurslar';

  @override
  String get coursesSubtitle => 'Özetli konular';

  @override
  String get coursesOfflineBanner =>
      'İnternet yok — kaydedilen kurslar gösteriliyor';

  @override
  String get coursesEmpty => 'Yeni kurslar burada görünecek.';

  @override
  String get coursesOfflineEmpty =>
      'Henüz kaydedilmiş kurs yok. Bir kursu internetteyken açın, telefonunuzda kalır.';

  @override
  String get coursesLoadFailed => 'Kurslar yüklenemedi';

  @override
  String get coursesContinue => 'Devam et';

  @override
  String get coursesStart => 'Başla';

  @override
  String coursesLessonCount(num count) {
    return '$count konu';
  }

  @override
  String coursesHours(int hours) {
    return '$hours sa';
  }

  @override
  String coursesHoursMinutes(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String coursesStatusStarted(int done, int total) {
    return 'Başlandı · $done/$total';
  }

  @override
  String get coursesStatusCompleted => 'Tamamlandı';

  @override
  String coursesNamesHint(int count) {
    return '$count isim · anlamı, açıklaması ve ayeti';
  }

  @override
  String coursesNamesLearned(int done, int total) {
    return 'Öğrenildi · $done/$total';
  }

  @override
  String coursesProgress(int done, int total) {
    return 'Çalışılan konular: $done/$total';
  }

  @override
  String coursesTopicOf(int number, int total) {
    return 'Konu $number/$total';
  }

  @override
  String get coursesContinueTopic => 'Konuya devam et';

  @override
  String coursesLessonOf(String course, int number, int total) {
    return '$course · konu $number/$total';
  }

  @override
  String get coursesSource => 'Yazar ve kaynaklar';

  @override
  String get coursesLessons => 'Konular';

  @override
  String get coursesNotes => 'Ders notu';

  @override
  String get coursesSources => 'Kaynaklar';

  @override
  String get coursesImportant => 'Önemli';

  @override
  String get coursesMarkWarning => 'Dikkat';

  @override
  String get coursesMarkHelp => 'Açıklama';

  @override
  String get coursesMarkClose => 'Kapat';

  @override
  String get coursesEvidenceAyah => 'Ayet';

  @override
  String get coursesEvidenceHadith => 'Hadis';

  @override
  String get coursesLinkOpensBrowser => 'tarayıcıda açılır';

  @override
  String get coursesMarkDone => 'Çalıştım';

  @override
  String get coursesLessonDone => 'Konu çalışıldı';

  @override
  String get coursesUnmark => 'İşareti kaldır';

  @override
  String get coursesPrevious => 'Geri';

  @override
  String get coursesNext => 'İleri';

  @override
  String coursesPreviousTopic(String title) {
    return 'Önceki: $title';
  }

  @override
  String coursesNextTopic(String title) {
    return 'Sonraki: $title';
  }

  @override
  String get coursesAllLessons => 'Tüm konular';

  @override
  String get coursesCompleted => 'Kurs tamamlandı';

  @override
  String get coursesUpdateApp => 'Uygulamayı güncelleyin';

  @override
  String get coursesUpdateAppMessage =>
      'Bu kurs IQRO\'nun daha yeni bir sürümünü gerektiriyor.';

  @override
  String get coursesUnavailable => 'Bu kurs şu anda kullanılamıyor';

  @override
  String get coursesLessonNotFound => 'Bu konu kursta yok';

  @override
  String coursesVideoMeta(String duration, int size) {
    return '$duration · $size MB';
  }

  @override
  String coursesVideoWatch(String title, String meta) {
    return '«$title» videosunu izle, $meta';
  }

  @override
  String coursesVideoResumeFrom(String time) {
    return '$time konumundan devam et';
  }

  @override
  String coursesVideoFrom(String time) {
    return 'Video $time konumundan';
  }

  @override
  String coursesVideoLanguage(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'ru': 'Rusça video',
      'en': 'İngilizce video',
      'ar': 'Arapça video',
      'tr': 'Türkçe video',
      'other': 'Başka dilde video',
    });
    return '$_temp0';
  }

  @override
  String get coursesVideoFailed => 'Video yüklenemedi';

  @override
  String get coursesVideoBack10 => '10 saniye geri';

  @override
  String get coursesVideoForward10 => '10 saniye ileri';

  @override
  String get coursesVideoPosition => 'Video konumu';

  @override
  String get coursesVideoFullscreen => 'Tam ekran';

  @override
  String get coursesVideoExitFullscreen => 'Tam ekrandan çık';

  @override
  String get lessonMediaSlides => 'Slaytlar';

  @override
  String lessonMediaSlideOf(int current, int total) {
    return 'Slayt $current / $total';
  }

  @override
  String lessonMediaSlideCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get lessonMediaPreviousSlide => 'Önceki slayt';

  @override
  String get lessonMediaNextSlide => 'Sonraki slayt';

  @override
  String get coursesShare => 'Paylaş';

  @override
  String get coursesVoteQuestion => 'Bu konu faydalı oldu mu?';

  @override
  String get coursesVoteHelpful => 'Faydalı';

  @override
  String get coursesVoteNotHelpful => 'Pek değil';

  @override
  String get coursesVoteThanks => 'Geri bildiriminiz için teşekkürler';

  @override
  String get coursesRatingQuestion => 'Kurs ne kadar faydalı oldu?';

  @override
  String coursesRatingStars(int stars) {
    return '5 üzerinden $stars';
  }

  @override
  String get coursesRatingComment => 'Yorum (isteğe bağlı)';

  @override
  String get coursesSend => 'Gönder';

  @override
  String coursesRatingThanks(int stars) {
    return 'Teşekkürler! Puanınız: 5 üzerinden $stars';
  }

  @override
  String get coursesRatingChange => 'Değiştir';

  @override
  String get coursesSendFailed => 'Gönderilemedi. Lütfen tekrar deneyin.';

  @override
  String get coursesSendTooOften =>
      'Çok sık denendi. Lütfen daha sonra tekrar deneyin.';

  @override
  String get coursesReportError => 'Hata bildir';

  @override
  String get coursesReportType => 'Bildirim türü';

  @override
  String get coursesReportReligious => 'Dini içerikte hata';

  @override
  String get coursesReportTypo => 'Yazım hatası veya çeviri';

  @override
  String get coursesReportTechnical => 'Video veya sayfa çalışmıyor';

  @override
  String get coursesReportOther => 'Diğer';

  @override
  String get coursesReportMessage => 'Bildirim metni';

  @override
  String get coursesReportMessageRequired => 'Bildirimi açıklayın';

  @override
  String get coursesReportEmail => 'Yanıt için e-posta (isteğe bağlı)';

  @override
  String coursesReportThanks(String id) {
    return 'Teşekkürler! Talep numarası $id';
  }

  @override
  String get coursesReportOpen => 'Talebi aç';

  @override
  String get queueAfterSurah => 'Sure bitince';

  @override
  String get queueModeStop => 'Dur';

  @override
  String get queueModeNext => 'Sonraki';

  @override
  String get queueModeLoop => 'Döngü';

  @override
  String get queueTitle => 'Sıra';

  @override
  String get queueUpNext => 'Sıradaki';

  @override
  String get queueWholeQuranFromStart => 'Baştan tüm Kur\'an';

  @override
  String get listenWholeQuran => 'Tüm Kur\'an\'ı dinle';

  @override
  String get recitationVariant => 'Okuma türü';

  @override
  String get chooseRecitationVariant => 'Ne dinlenecek';

  @override
  String queueHeldSurahs(int count) {
    return '114 sureden $count tanesi var';
  }

  @override
  String queueMissingSurahs(int from, int to) {
    return '$from–$to. sureler yüklenmedi';
  }

  @override
  String queueMissingSurah(int number) {
    return '$number. sure yüklenmedi';
  }

  @override
  String get recitationAllSurahs => '114 surenin hepsi';

  @override
  String recitationSomeSurahs(int count) {
    return '114 sureden $count';
  }

  @override
  String get onboardingWelcomeTitle => 'IQRO\'ya hoş geldiniz';

  @override
  String get onboardingWelcomeBody =>
      'Kur\'an, dua, namaz ve öğrenme tek bir uygulamada. Bir dil seçin: arayüz hemen değişir.';

  @override
  String get onboardingLanguageHint =>
      'Telefonunuzun dili önceden seçildi. İstediğiniz zaman Ayarlar\'dan değiştirebilirsiniz.';

  @override
  String get onboardingRtl => 'sağdan sola';

  @override
  String get onboardingSkipTour => 'Turu geç';

  @override
  String get onboardingNext => 'İleri';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Adım $current / $total';
  }

  @override
  String onboardingSlideOf(int current, int total) {
    return 'Slayt $current / $total';
  }

  @override
  String get onboardingTourQuranTitle => 'Kur\'an ve Mushaf';

  @override
  String get onboardingTourQuran1 =>
      'Dört dilde meal ve tefsirlerle Kur\'an metni.';

  @override
  String get onboardingTourQuran2 => 'Basılı nüsha gibi sayfa sayfa Mushaf.';

  @override
  String get onboardingTourQuran3 =>
      'Renkli tecvid, yer imleri ve ayetlere notlar.';

  @override
  String get onboardingTourAudioTitle => 'Ses ve kâriler';

  @override
  String get onboardingTourAudio1 =>
      'Tanınmış kâriler ve okunan ayeti vurgulayan oynatıcı.';

  @override
  String get onboardingTourAudio2 =>
      'Dinleme sırası ve kilit ekranından kontrol.';

  @override
  String get onboardingTourAudio3 =>
      'İnternetsiz dinlemek için sureleri indirin.';

  @override
  String get onboardingTourStudyTitle => 'Adım adım öğrenme';

  @override
  String get onboardingTourStudy1 =>
      'Okuma planı: günlük hedef ve namaz sonrası okuma.';

  @override
  String get onboardingTourStudy2 => 'Düzenli tekrarla sure ezberi.';

  @override
  String get onboardingTourStudy3 =>
      'Namaz ve tecvid kursları: video, alıştırma ve testler.';

  @override
  String get onboardingTourDailyTitle => 'Her gün için';

  @override
  String get onboardingTourDaily1 =>
      'Namaz vakitleri, kıble yönü ve hicri takvim.';

  @override
  String get onboardingTourDaily2 => 'Farklı durumlar için dualar ve zikirler.';

  @override
  String get onboardingTourDaily3 =>
      'İnternetsiz çalışır: indirdikleriniz hep yanınızda.';

  @override
  String get onboardingGoalTitle => 'Hedefiniz';

  @override
  String get onboardingGoalBody =>
      'Ana ekranı ve günlük planı buna göre hazırlarız. Daha sonra Plan bölümünden değiştirebilirsiniz.';

  @override
  String get onboardingDailyNorm => 'Günlük hedef';

  @override
  String onboardingPerDay(String amount) {
    return 'Günde $amount';
  }

  @override
  String get onboardingLess => 'Azalt';

  @override
  String get onboardingMore => 'Artır';

  @override
  String get onboardingPrayerTitle => 'Namaz vakitleri';

  @override
  String get onboardingPrayerBody =>
      'Namaz vakitlerini ve kıbleyi hesaplamak için şehrinizi bilmemiz gerekir. IQRO sunucusu koordinatları yalnızca hesaplama için alır ve saklamaz.';

  @override
  String get onboardingUseLocation => 'Konumumu bul';

  @override
  String get onboardingUseLocationHint => 'Yaklaşık, semt düzeyinde';

  @override
  String get onboardingChooseCity => 'Listeden şehir seç';

  @override
  String get onboardingChooseCityHint => 'Konum erişimi gerekmez';

  @override
  String onboardingLocationSelected(String place) {
    return 'Seçilen: $place';
  }

  @override
  String get onboardingPrayerOffline =>
      'Sunucuya bağlanılamadı. Namaz vakitlerini daha sonra Namaz ekranından ayarlayabilirsiniz.';

  @override
  String get onboardingLater => 'Sonra';

  @override
  String get onboardingRemindersTitle => 'Hatırlatmalar';

  @override
  String get onboardingRemindersBody =>
      'Her namaz vakti girdiğinde bildirim göndeririz. İzin vermezseniz her şey yine çalışır, yalnızca hatırlatma olmaz.';

  @override
  String get onboardingFivePrayers => 'Beş vakit namaz';

  @override
  String get onboardingPreviewBody => 'Namaz vakti girdi';

  @override
  String get onboardingNotificationsOn => 'Bildirimlere izin verildi';

  @override
  String get onboardingNotificationsBlocked =>
      'Bildirimler kapalı. Telefon ayarlarından açabilirsiniz.';

  @override
  String get onboardingExactTitle => 'Tam vaktinde';

  @override
  String get onboardingExactBody =>
      'Android pil tasarrufu için bildirimleri birkaç dakika geciktirebilir. Namaz hatırlatmalarının tam vaktinde gelmesi için IQRO\'ya “Alarmlar ve hatırlatıcılar” izni verin.';

  @override
  String get onboardingExactStep1 => '“Ayarları aç”a dokunun';

  @override
  String get onboardingExactStep2 =>
      '“Alarm ve hatırlatıcı ayarlamaya izin ver”i açın';

  @override
  String get onboardingExactStep3 => 'IQRO\'ya geri dönün';

  @override
  String get onboardingOpenSettings => 'Ayarları aç';

  @override
  String get onboardingKeepApproximate => 'Yaklaşık vakit kalsın';

  @override
  String get onboardingSoundTitle => 'Ezan sesi';

  @override
  String get onboardingSoundBody =>
      'Bildirim sesi kapalı. Açmazsanız ezan duyulmaz.';

  @override
  String get onboardingSoundSwitch => 'Bildirim sesi';

  @override
  String get onboardingSoundOn => 'Ses açık, ezanı duyacaksınız.';

  @override
  String get onboardingAnalyticsCounts =>
      'Sayılanlar: sure açma, ses başlatma, tamamlanan dersler, paylaşma ve giriş';

  @override
  String get onboardingAnalyticsNever =>
      'Asla gönderilmez: konumunuz, notlarınız, adınız veya e-postanız';

  @override
  String get onboardingDoneTitle => 'Her şey hazır';

  @override
  String get onboardingDoneBody => 'Allah okumanızı kolay ve bereketli kılsın.';

  @override
  String get onboardingSummaryPlan => 'Plan';

  @override
  String get onboardingRemindersOn => 'Açık';

  @override
  String get onboardingAnalyticsOn => 'İzin verildi';

  @override
  String get onboardingAnalyticsOff => 'İzin verilmedi';

  @override
  String get onboardingDoneHint =>
      'Bunların hepsini Ayarlar\'dan değiştirebilir, bu tanıtımı da oradan yeniden izleyebilirsiniz.';

  @override
  String get onboardingStart => 'Başla';

  @override
  String get onboardingReplay => 'Tanıtımı yeniden izle';

  @override
  String get onboardingReplayHint => 'Özellikler, dil ve izinler';

  @override
  String get memorizationListLearn => 'Ezberle';

  @override
  String memorizationListLearnTitle(String range) {
    return '$range ezberle';
  }

  @override
  String get memorizationListAddedToQueue => 'Ezber sırana eklendi.';

  @override
  String get memorizationListOpen => 'Aç';

  @override
  String memorizationListAlreadyIn(String range) {
    return 'Zaten listende: $range.';
  }

  @override
  String get memorizationListAlreadyInShort => 'Zaten listende.';

  @override
  String get memorizationListContinuesCurrent =>
      'Bu ayet mevcut bölümünün hemen ardından geliyor.';

  @override
  String memorizationListExtendTo(String range) {
    return '$range olarak genişlet';
  }

  @override
  String get memorizationListQueueSeparately => 'Ayrıca sıraya ekle';

  @override
  String memorizationListCurrentIs(String range) {
    return 'Şu an $range ezberliyorsun.';
  }

  @override
  String get memorizationListAddToQueue => 'Sıraya ekle';

  @override
  String get memorizationListLearnNow => 'Şimdi ezberle';

  @override
  String get memorizationListCurrent => 'Şu an ezberliyorum';

  @override
  String get memorizationListNoCurrent => 'Mevcut bölüm ezberlendi';

  @override
  String memorizationListMemorizedCount(int count) {
    return 'Ezberlenen ayet: $count';
  }

  @override
  String get memorizationListMarkMemorized => 'Ezberlendi';

  @override
  String memorizationListNextPrompt(String range) {
    return 'Sıradaki: $range — başlayalım mı?';
  }

  @override
  String get memorizationListBegin => 'Başla';

  @override
  String memorizationListQueue(int count) {
    return 'Sıra · $count';
  }

  @override
  String memorizationListRemove(String range) {
    return '$range sıradan çıkar';
  }

  @override
  String memorizationListItemRange(String surah, String range) {
    return '$surah, $range';
  }

  @override
  String get appUpdateTitle => 'IQRO\'nun yeni sürümü hazır';

  @override
  String get appUpdateText =>
      'Güncelleme arka planda indirilir, uygulamayı kullanmaya devam edebilirsiniz.';

  @override
  String get appUpdateRequiredText =>
      'Bu önemli bir güncelleme: uygulamanın doğru çalışması için lütfen yükleyin.';

  @override
  String get appUpdateLater => 'Daha sonra';

  @override
  String get appUpdateInstall => 'Güncelle';

  @override
  String get appUpdateReadyTitle => 'Güncelleme indirildi';

  @override
  String get appUpdateReadyText =>
      'Güncellemek için yeniden başlatın. Uygulama birkaç saniyeliğine kapanacak.';

  @override
  String get appUpdateRestart => 'Yeniden başlat';

  @override
  String get appUpdateStoreText =>
      'Google Play\'de IQRO sayfası açılır; orada Güncelle düğmesine dokunun.';

  @override
  String appVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get appUpdateOpenStore => 'Google Play\'i aç';

  @override
  String get appUpdateAppStoreText =>
      'App Store\'da IQRO sayfası açılır; orada Güncelle düğmesine dokunun.';

  @override
  String get appUpdateOpenAppStore => 'App Store\'da güncelle';

  @override
  String get appUpdateDownloadingTitle => 'Güncelleme indiriliyor';

  @override
  String get appUpdateDownloadingText =>
      'Uygulamayı her zamanki gibi kullanın. İndirme bitince burada «Yeniden başlat» görünür.';

  @override
  String appUpdateInstalled(String version) {
    return 'Sizdeki sürüm: $version';
  }

  @override
  String get listenWord => 'Kelimeyi dinle';

  @override
  String get listenSelection => 'Seçimi dinle';

  @override
  String get wordRangeWord => 'Kelime';

  @override
  String get ayahMenu => 'Ayet menüsü';

  @override
  String get tajweedSelectFrom => 'Buradan seç';

  @override
  String wordAt(String ayah, int position) {
    return '$ayah, $position. kelime';
  }

  @override
  String wordNumberOf(int number, int count) {
    return 'Kelime $number/$count';
  }

  @override
  String repeatRound(int round, int total) {
    return 'tekrar $round/$total';
  }

  @override
  String get clearSelection => 'Seçimi kaldır';

  @override
  String get repeatOnce => '1 kez';

  @override
  String get repeatThreeTimes => '3 kez';

  @override
  String get repeatForever => 'Sürekli';

  @override
  String get wordRangeHint => 'Seçimi değiştirmek için tutamaçları sürükleyin';

  @override
  String get wordRangeError => 'Seçim çalınamadı.';

  @override
  String get wordTimingsUnavailable =>
      'Bu kârinin burada kelime kelime zamanlaması yok; bu ayet yalnızca tamamen dinlenebilir. Bu zamanlama her kâride yok, bazılarında da her ayette yok.';

  @override
  String wordRangeTeachingVoice(String reciter) {
    return 'Ses: $reciter, öğretici okuma. Seçilen kârinin kelime kelime zamanlaması yok.';
  }

  @override
  String wordRangeOtherVoice(String reciter, String style) {
    return 'Ses: $reciter · $style. Seçilen kârinin burada kelime kelime zamanlaması yok.';
  }

  @override
  String get shareCardSend => 'Paylaş';

  @override
  String get shareCardStory => 'Hikâye';

  @override
  String get shareCardPost => 'Gönderi';

  @override
  String get shareCardColourEmerald => 'Zümrüt';

  @override
  String get shareCardColourTurquoise => 'Turkuaz';

  @override
  String get shareCardColourMidnight => 'Gece mavisi';

  @override
  String shareCardPart(int number, int total) {
    return 'Görsel $number / $total';
  }

  @override
  String get shareCardTooLong =>
      'Metin görsel için çok uzun. Bağlantıyla birlikte metin olarak gönderebilirsiniz.';

  @override
  String get shareCardSendText => 'Metin olarak gönder';

  @override
  String get shareCardPreparing => 'Görsel hazırlanıyor…';

  @override
  String get shareCardFailed =>
      'Görsel oluşturulamadı. Metni ve bağlantıyı yine de gönderebilirsiniz.';

  @override
  String get shareSelection => 'Seçimi paylaş';

  @override
  String shareCardFromAyah(String reference) {
    return '$reference. ayetten';
  }

  @override
  String shareCardFromAyahs(String reference) {
    return '$reference. ayetlerden';
  }

  @override
  String get recitationCheck => 'Okuma kontrolü';

  @override
  String get recitationStop => 'Mikrofonu kapat';

  @override
  String get recitationHint => 'Dokunun ve sesli okuyun';

  @override
  String get recitationNoticeHow =>
      'Mikrofonu açın ve sesli okuyun: okuduğunuz kelime vurgulanır. Bir kelimeyi atlar veya başka bir kelime söylerseniz vurgu kırmızı olur ve telefon titrer; kelimeyi doğru okuyun, okuma devam eder.';

  @override
  String get recitationNoticeVoice =>
      'Sesinizi Apple\'ın konuşma tanıma hizmeti tanır: mümkünse cihazın kendisinde, değilse internet üzerinden. IQRO kaydı saklamaz ve kendi sunucusuna göndermez. Ardından sistem iki izin isteyecek: konuşma tanıma ve mikrofon.';

  @override
  String get recitationNoticeLimits =>
      'Kelimeler kontrol edilir; tecvid ve harekeler kontrol edilmez.';

  @override
  String get recitationNoticeVoiceOnDevice =>
      'Sesinizi telefonun kendisindeki bir program dinler: ses hiçbir yere gönderilmez, internet gerekmez. IQRO kaydı saklamaz. Program bu telefonda çalışmazsa Google\'ın konuşma tanıma hizmeti dinler; o zaman ses bu hizmete gider.';

  @override
  String get recitationNoticeVoiceOnDeviceApple =>
      'Sesinizi telefonun kendisindeki bir program dinler: ses hiçbir yere gönderilmez, internet gerekmez. IQRO kaydı saklamaz. Ardından sistem mikrofon iznini isteyecek. Program bu telefonda çalışmazsa Apple\'ın konuşma tanıma hizmeti dinler: sistem konuşma tanıma iznini de ister ve ses bu hizmete gider; mümkünse cihazın kendisinde, değilse internet üzerinden.';

  @override
  String get recitationNoticeLimitsOnDevice =>
      'Kelimeler, harfler ve harekeler kontrol edilir. Tecvidden: gunne, ihfa ve iklab, kalkale, izhar, şedde ve medde yapılan açık hatalar; diğer kurallar henüz kontrol edilmez. Program yanılabilir ve bir hocanın yerini tutmaz.';

  @override
  String get recitationNoticeStart => 'Mikrofonu aç';

  @override
  String get recitationListening => 'Dinliyorum…';

  @override
  String get recitationNotHearing =>
      'Sizi duyamıyorum. Sesli okuyun ve interneti kontrol edin';

  @override
  String get recitationNotHearingOnDevice =>
      'Sizi duyamıyorum. Sesli okuyun, telefona yaklaşın';

  @override
  String get recitationNotRecognised =>
      'Sizi duyuyorum ama kelime tanınmadı. Tekrar okuyun';

  @override
  String get recitationHintSkipped => 'Bir kelime atlandı. Onu okuyun';

  @override
  String recitationHintLetter(String heard, String expected) {
    return '«$expected» yerine «$heard» duyuldu';
  }

  @override
  String recitationHintVowel(String heard, String expected) {
    return 'Başka hareke: $heard duyuldu, yazılan $expected';
  }

  @override
  String get recitationVowelFatha => 'fetha';

  @override
  String get recitationVowelKasra => 'kesra';

  @override
  String get recitationVowelDamma => 'damme';

  @override
  String get recitationHintGhunnah => 'Gunne çok kısa: sesi genizden uzatın';

  @override
  String get recitationHintMadd => 'Med çok kısa: harfi daha uzun çekin';

  @override
  String get recitationHintUnknown => 'Kelime tanınmadı. Tekrar okuyun';

  @override
  String get recitationHintIkhfa =>
      'İhfa: «n» burada açık okunmaz, genizden gizleyin';

  @override
  String get recitationHintIqlab =>
      'İklab: «b»den önceki «n» genizden «m» okunur';

  @override
  String get recitationHintQalqalah => 'Kalkale yok: harfi titreşimle okuyun';

  @override
  String get recitationHintShaddah => 'Şedde: harf çift okunmadı';

  @override
  String recitationHintShaddahLetter(String letter) {
    return '«$letter» harfi burada şeddeli: harfi çift okuyun';
  }

  @override
  String get recitationHintMaddNatural =>
      'Uzatılacak harf kısa okundu: bir elif miktarı uzatın';

  @override
  String get recitationHintIzhar => 'İzhar: «n» uzatılmadan kısa okunur';

  @override
  String get recitationHintOmitted => 'Kelimenin bir sesi veya hecesi atlandı';

  @override
  String get recitationHintAdded => 'Kelimede fazladan bir ses var';

  @override
  String get recitationUnavailable =>
      'Konuşma tanıma kullanılamıyor: telefonda tanıma hizmeti yok veya mikrofona izin verilmedi.';

  @override
  String get recitationDenied =>
      'Mikrofona veya konuşma tanımaya iPhone Ayarları\'nda izin verilmemiş.';

  @override
  String get recitationDictationOff =>
      'Dikteyi açın: Ayarlar → Genel → Klavye.';

  @override
  String get recitationMicBusy =>
      'Mikrofon başka bir uygulamada kullanılıyor veya kullanılamıyor.';

  @override
  String get recitationNoArabic =>
      'Bu telefondaki konuşma tanıma Arapçayı desteklemiyor.';

  @override
  String get recitationNoNetwork =>
      'Konuşma tanıma hizmetine bağlanılamıyor. İnterneti kontrol edin.';

  @override
  String get notificationsTitle => 'Bildirimler';

  @override
  String get notificationsSubtitle =>
      'IQRO\'nun hatırlattığı her şey tek yerde';

  @override
  String get notificationsMoreHint => 'Namaz, ezan, cuma, tekrar';

  @override
  String get afterPrayerReadingSection => 'Namazdan sonra okuma';

  @override
  String get afterPrayerReadingSwitch => 'Planı hatırlat';

  @override
  String get afterPrayerReadingHint =>
      'Namaz bildirimi, sonrasında kaç sayfa okunacağını söyler. Sitedekiyle aynı anahtar.';

  @override
  String get afterPrayerReadingPagesOnly =>
      'Günlük hedef sayfa olarak belirlendiğinde çalışır.';

  @override
  String get fridaySection => 'Cuma';

  @override
  String get occasionFridayKahf => 'Kehf Suresi';

  @override
  String get occasionFridayKahfHint =>
      'Cuma günü, güneş doğduktan bir saat sonra';

  @override
  String get occasionFridayLastHour => 'Akşamdan önceki son saat';

  @override
  String get occasionFridayLastHourHint =>
      'Duaların kabul vakti · akşamdan bir saat önce';

  @override
  String get salawatSection => 'Peygamberimize ﷺ salavat';

  @override
  String get occasionFridaySalawat => 'Cuma günü her saat';

  @override
  String get occasionFridaySalawatHint =>
      'Sabahtan akşama: kısa bir salavat ve titreşim';

  @override
  String occasionNextAt(String time) {
    return 'Sıradaki: $time';
  }

  @override
  String get occasionNextNone => 'Sıradaki henüz planlanmadı';

  @override
  String get phoneNotificationSettings => 'Telefon bildirim ayarları';

  @override
  String get phoneNotificationSettingsHint => 'Ses, afişler, Rahatsız Etmeyin';

  @override
  String get moreContactSection => 'Bize ulaşın';

  @override
  String get moreAppSection => 'Uygulama';

  @override
  String get contactUs => 'Bize yazın';

  @override
  String get contactUsHint => 'Soru, hata ya da öneri';

  @override
  String get contactSheetBody =>
      'Bize e-posta ile yazın. Giriş yaparsanız yazışma doğrudan uygulamada olur.';

  @override
  String get contactByEmail => 'E-posta yaz';

  @override
  String get contactSignIn => 'Giriş yap ve uygulamada yaz';

  @override
  String get followUs => 'Bizi takip edin';

  @override
  String get followUsHint => 'Telegram, Instagram, YouTube ve diğerleri';

  @override
  String get socialSheetTitle => 'Sosyal medyada IQRO';

  @override
  String get socialSheetBody =>
      'IQRO haberlerini ilk siz duymak için takip edin.';

  @override
  String get socialUnavailable => 'Liste yüklenemedi. İnterneti kontrol edin.';

  @override
  String get rateApp => 'IQRO\'yu değerlendir';

  @override
  String get rateAppHintAndroid => 'Google Play\'de yorum';

  @override
  String get rateAppHintIos => 'App Store\'da yorum';

  @override
  String get quranSearchTitle => 'Kur’an’da ara';

  @override
  String get quranSearchHint => 'Ayetten veya mealden bir kelime';

  @override
  String get quranSearchIntro =>
      'Arapça veya meal dilinde bir kelime yazın; geçtiği ayetleri gösterelim. “2:255” gibi bir numara veya sure adı doğrudan o yeri açar.';

  @override
  String get quranSearchEmpty =>
      'Sonuç bulunamadı. Yazımı kontrol edin veya başka bir kelime deneyin.';

  @override
  String quranSearchCount(int count) {
    return 'Bulunan ayet: $count';
  }

  @override
  String get quranSearchMore => 'Daha fazla göster';

  @override
  String get quranSearchOffline =>
      'Arama internet gerektirir. Bağlantıyı kontrol edip yeniden deneyin.';

  @override
  String get quiz => 'Test';

  @override
  String get quizHint => 'Kurs konularında kendinizi sınayın';

  @override
  String get quizOther => 'Diğer';

  @override
  String quizQuestionCount(num count) {
    return '$count soru';
  }

  @override
  String quizBest(int correct, int total) {
    return 'En iyi sonuç: $correct/$total';
  }

  @override
  String quizMistakes(int count) {
    return 'Hata: $count';
  }

  @override
  String get quizStart => 'Başla';

  @override
  String quizRepeatMistakes(int count) {
    return 'Hataları tekrarla ($count)';
  }

  @override
  String quizQuestionOf(int number, int total) {
    return 'Soru $number/$total';
  }

  @override
  String get quizCorrect => 'Doğru!';

  @override
  String get quizWrong => 'Yanlış';

  @override
  String get quizYourAnswer => 'cevabınız';

  @override
  String get quizRightAnswer => 'doğru cevap';

  @override
  String quizSource(String source) {
    return 'Kaynak: $source';
  }

  @override
  String quizLessonLink(String title) {
    return 'Ayrıntılar “$title” konusunda →';
  }

  @override
  String get quizNext => 'İleri';

  @override
  String get quizShowResult => 'Sonuç';

  @override
  String quizScore(int correct, int total) {
    return '$correct/$total';
  }

  @override
  String get quizMistakesTitle => 'Hatalar';

  @override
  String get quizAllCorrect => 'Tüm cevaplar doğru';

  @override
  String get quizRetake => 'Yeniden çöz';

  @override
  String get quizAllQuizzes => 'Tüm testler';

  @override
  String get quizBackToCourse => 'Kursa dön';

  @override
  String quizCourse(String title) {
    return '“$title” kursu';
  }

  @override
  String get quizCheckYourself => 'Kendini sına';

  @override
  String get quizOfflineBanner => 'İnternet yok — kayıtlı testler gösteriliyor';

  @override
  String get quizEmpty => 'Yeni testler burada görünecek.';

  @override
  String get quizOfflineEmpty =>
      'Henüz kayıtlı test yok. Bu bölümü internetle açın, testler telefonda kalır.';

  @override
  String get quizLoadFailed => 'Testler yüklenemedi';

  @override
  String get quizUnavailable => 'Bu test şu anda kullanılamıyor';

  @override
  String get quizUpdateAppMessage =>
      'Bu test IQRO\'nun daha yeni bir sürümünü gerektiriyor.';

  @override
  String coursesChapter(int number, String title) {
    return 'Bölüm $number · $title';
  }
}
