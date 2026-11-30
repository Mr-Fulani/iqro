# Страница приложения в App Store

Тексты для App Store Connect → приложение → версия iOS и App Information. Основной язык —
русский, локализации — английский (США), арабский, турецкий. Описание шире, чем в
[google-play-listing.md](google-play-listing.md): в нём то, что вышло к 30.11.2026 (проверка
чтения вслух моделью в телефоне, 99 имён Аллаха, напоминания о повторении, «Поделиться» аятом),
и нет «Продолжить с Google»: на iOS этого входа нет (см. [app-store.md](app-store.md), раздел 14).

Лимиты App Store Connect: Name и Subtitle — до 30 знаков, Promotional Text — до 170,
Description — до 4000, Keywords — до 100 (держим до 100 байт в UTF-8 на случай подсчёта
в байтах; слова через запятую без пробелов, слова из названия и подзаголовка не повторяем).
Promotional Text можно менять без новой версии. При правке считайте снова.

Счёт 30.11.2026 (знаки, в скобках — байты UTF-8):

| Язык | Name /30 | Subtitle /30 | Promotional Text /170 | Keywords /100 | Description /4000 |
|---|---|---|---|---|---|
| ru | 27 | 27 | 150 | 54 (99 Б) | 2157 |
| en-US | 28 | 30 | 155 | 98 (98 Б) | 2147 |
| ar | 30 | 30 | 140 | 52 (95 Б) | 1758 |
| tr | 27 | 28 | 150 | 73 (74 Б) | 2011 |

Проверка чтения на iPhone с 1.0.20 — та же модель в телефоне, что на Android: слова, буквы и
огласовки. Распознавание Apple включается, только если модель не запустилась, и сверяет одни
слова — поэтому в описании сказано «может ошибаться», а не «проверяет всё».

Нельзя: упоминать Android и другие платформы, цены, «лучший» и «№1», чужие названия
приложений в ключевых словах (правило 2.3).

## Русский (ru)

**Name:** IQRO — Коран, аудио и намаз

**Subtitle:** Мусхаф, чтецы, время намаза

**Promotional Text:** Читайте вслух — IQRO подсветит слово и отметит ошибку, звук остаётся в телефоне. Мусхаф с таджвидом, чтецы, 99 имён Аллаха, время намаза. Без рекламы.

**Keywords:** `азан,таджвид,дуа,сура,ислам,кибла,хифз,аят,зикр,тафсир`

**Description:**

IQRO — спокойное место для ежедневного чтения и изучения Корана.

КОРАН И МУСХАФ
• Страницы Мусхафа в нескольких вариантах, в том числе с цветами таджвида, и ночной режим
• Арабский текст с переводом и тафсиром под каждым аятом
• Закладки, заметки к аятам и продолжение с того места, где остановились
• Поделиться аятом: картинка с арабским текстом или ссылка на суру
• Скачанные страницы и аудио доступны без интернета

ЧТЕНИЕ ВСЛУХ
• Включите микрофон и читайте: слово, которое вы читаете, подсвечивается
• Пропущенное или неверное слово, ошибку в букве или огласовке приложение отметит красным и лёгкой вибрацией
• Голос слушает программа в самом телефоне: звук никуда не уходит и не хранится. Программа может ошибаться и не заменяет учителя

АУДИО
• Чтецы в стилях муратталь, муджаввад и муаллим
• Поаятная подсветка в Мусхафе во время чтения
• Очередь: следующая сура или весь Коран подряд, скорость, перемотка, управление с экрана блокировки

ЕЖЕДНЕВНАЯ ПРАКТИКА
• Дневная цель и план чтения, распределённый между пятью намазами
• Заучивание с повторами аятов и напоминания о повторении
• Виджеты на главный экран: время намаза и план чтения

99 ИМЁН АЛЛАХА
• Имена на большом колесе: крутите пальцем
• Карточка имени: значение, толкование, аяты, где оно встречается, и произношение

НАМАЗ И КАЛЕНДАРЬ
• Время намаза по вашему городу, разные методы расчёта и мазхабы
• Направление киблы
• Напоминания о намазе с коротким азаном
• Календарь Хиджры

КУРСЫ
• «Обучение намазу» — пошагово: вуду и пять молитв
• «Таджвид» — правила чтения с примерами из Корана
• Тематические курсы с видео, конспектами и источниками

ДУ'А
• Ду'а и зикры на каждый день по темам, на основе «Хисн аль-Муслим»
• Арабский текст, транслитерация и смысл

ЯЗЫКИ И ДАННЫЕ
• Интерфейс на русском, английском, арабском и турецком
• Всё работает без регистрации; вход по коду из письма нужен только для синхронизации между устройствами
• Без рекламы. Для статистики приложение отправляет обезличенные дневные суммы — какие разделы открывали; подробная статистика — только с вашего согласия

Тексты и записи публикуются с указанием источников и лицензий: https://iqro.forum/ru/sources

## English (U.S.) (en-US)

**Name:** IQRO — Quran, Audio & Prayer

**Subtitle:** Mushaf, reciters, prayer times

**Promotional Text:** Read aloud and IQRO highlights the word and marks a slip; your voice stays on the phone. Tajweed Mushaf, reciters, 99 Names of Allah, prayer times. No ads.

**Keywords:** `koran,salah,adhan,tajweed,dua,surah,islam,muslim,hijri,qibla,namaz,hifz,azan,tafsir,names of allah`

**Description:**

IQRO is a calm place to read and study the Quran every day.

QURAN AND MUSHAF
• Mushaf pages in several editions, including tajweed colours, and a night mode
• Arabic text with a translation and tafsir under each ayah
• Bookmarks, notes on ayahs, and continue where you left off
• Share an ayah as an image with the Arabic text or as a link to the surah
• Downloaded pages and audio work offline

READING ALOUD
• Turn the microphone on and read: the word you are reading is highlighted
• A skipped or wrong word, or a slip in a letter or short vowel, is marked in red with a light vibration
• Your voice is heard by a program on the phone itself: the sound goes nowhere and is not kept. It can be wrong and does not replace a teacher

AUDIO
• Reciters in murattal, mujawwad and muallim styles
• Ayah-by-ayah highlighting in the Mushaf while you listen
• Queue: next surah or the whole Quran in a row, speed, seeking, lock-screen controls

DAILY PRACTICE
• A daily goal and a reading plan spread across the five prayers
• Memorization with ayah repetition and revision reminders
• Home-screen widgets: prayer times and reading plan

99 NAMES OF ALLAH
• The names on a large wheel you turn with your finger
• A card for each name: meaning, explanation, the ayahs where it appears, and pronunciation

PRAYER AND CALENDAR
• Prayer times for your city, with different calculation methods and madhhabs
• Qibla direction
• Prayer reminders with a short adhan
• Hijri calendar

COURSES
• "Learning Salah" — step by step: wudu and the five prayers
• "Tajweed" — reading rules with examples from the Quran
• Thematic courses with video, notes and sources

DU'A
• Daily du'a and adhkar by topic, based on Hisn al-Muslim
• Arabic text, transliteration and meaning

LANGUAGES AND DATA
• Interface in English, Russian, Arabic and Turkish
• Everything works without an account; sign-in by email code is only for syncing devices
• No ads. For statistics the app sends anonymous daily totals of which sections were opened; detailed statistics only with your consent

Texts and recordings are published with their sources and licenses: https://iqro.forum/en/sources

## Arabic (ar)

**Name:** IQRO — القرآن والتلاوة والصلاة

**Subtitle:** المصحف والقرّاء ومواقيت الصلاة

**Promotional Text:** اقرأ بصوتك فيميّز IQRO الكلمة وينبّهك إلى الخطأ، والصوت يبقى في هاتفك. مصحف التجويد والقرّاء وأسماء الله الحسنى ومواقيت الصلاة. بلا إعلانات.

**Keywords:** `أذان,تجويد,دعاء,سورة,إسلام,هجري,قبلة,حفظ,تفسير,أذكار`

**Description:**

IQRO مكان هادئ لقراءة القرآن ودراسته كل يوم.

القرآن والمصحف
• صفحات المصحف بعدة طبعات، منها مصحف التجويد الملوّن، ووضع ليلي
• نص السورة بالعربية متصلًا كما في المصحف، بالحجم الذي تختاره
• العلامات والملاحظات على الآيات ومتابعة القراءة من حيث توقفت
• مشاركة الآية صورةً بالنص العربي أو رابطًا إلى السورة
• الصفحات والتلاوات المحمّلة تعمل دون اتصال

القراءة بصوت مسموع
• شغّل الميكروفون واقرأ: تتميّز الكلمة التي تقرؤها
• الكلمة المتروكة أو الخاطئة، أو الخطأ في حرف أو حركة، تظهر بالأحمر مع اهتزاز خفيف
• يستمع إلى صوتك برنامج داخل الهاتف نفسه: لا يُرسل الصوت ولا يُحفظ. قد يخطئ البرنامج، ولا يغني عن المعلّم

التلاوات
• قرّاء بأساليب المرتّل والمجوّد والمعلّم
• تمييز الآية في المصحف أثناء الاستماع
• قائمة تشغيل: السورة التالية أو القرآن كاملًا، السرعة، التقديم، التحكم من شاشة القفل

الورد اليومي
• هدف يومي وخطة قراءة موزعة على الصلوات الخمس
• الحفظ مع تكرار الآيات وتذكير بالمراجعة
• أدوات على الشاشة الرئيسية: مواقيت الصلاة وخطة القراءة

أسماء الله الحسنى
• الأسماء على عجلة كبيرة تديرها بإصبعك
• بطاقة لكل اسم: المعنى والشرح والآيات التي ورد فيها والنطق

الصلاة والتقويم
• مواقيت الصلاة لمدينتك بطرق حساب ومذاهب مختلفة
• اتجاه القبلة
• تذكير بالصلاة مع أذان قصير
• التقويم الهجري

الدورات
• «تعلّم الصلاة» — خطوة بخطوة: الوضوء والصلوات الخمس
• «التجويد» — أحكام التلاوة بأمثلة من القرآن
• دورات موضوعية بالفيديو والملخصات والمصادر

الأدعية
• أدعية وأذكار يومية حسب الموضوع، من «حصن المسلم»
• النص العربي والنطق والمعنى

اللغات والبيانات
• الواجهة بالعربية والإنجليزية والروسية والتركية
• كل شيء يعمل دون حساب؛ الدخول برمز البريد للمزامنة بين الأجهزة فقط
• بلا إعلانات. للإحصاء يرسل التطبيق مجاميع يومية مجهولة الهوية عن الأقسام التي فُتحت؛ أما الإحصاءات المفصّلة فبموافقتك فقط

تُنشر النصوص والتلاوات مع مصادرها وتراخيصها: https://iqro.forum/ar/sources

## Turkish (tr)

**Name:** IQRO — Kur'an, Ses ve Namaz

**Subtitle:** Mushaf, kâriler, namaz vakti

**Promotional Text:** Sesli okuyun: IQRO kelimeyi vurgular, hatayı işaretler; sesiniz telefonda kalır. Tecvidli Mushaf, kâriler, Esmâü'l-Hüsnâ, namaz vakitleri. Reklam yok.

**Keywords:** `kuran,ezan,tecvid,dua,sure,kari,islam,hicri,kıble,ezber,hatim,tefsir,esma`

**Description:**

IQRO, Kur'an'ı her gün okumak ve öğrenmek için sakin bir yer.

KUR'AN VE MUSHAF
• Tecvid renkli olanlar dahil birkaç baskıda Mushaf sayfaları ve gece modu
• Her ayetin altında meal ve tefsirle Arapça metin
• Yer imleri, ayetlere notlar ve kaldığınız yerden devam
• Ayeti Arapça metinli bir görsel ya da sureye bağlantı olarak paylaşın
• İndirilen sayfalar ve sesler internetsiz çalışır

SESLİ OKUMA
• Mikrofonu açıp okuyun: okuduğunuz kelime vurgulanır
• Atlanan ya da yanlış kelime, harf veya harekedeki hata kırmızıyla ve hafif titreşimle işaretlenir
• Sesinizi telefonun içindeki bir program dinler: ses hiçbir yere gitmez ve saklanmaz. Program yanılabilir, hocanın yerini tutmaz

SES
• Mürettel, mücevved ve muallim tarzında kâriler
• Dinlerken Mushaf'ta ayet ayet vurgulama
• Sıra: sonraki sure veya Kur'an'ın tamamı, hız, ileri-geri sarma, kilit ekranından kontrol

GÜNLÜK PRATİK
• Günlük hedef ve beş vakte dağıtılmış okuma planı
• Ayet tekrarlı ezberleme ve tekrar hatırlatıcıları
• Ana ekran widget'ları: namaz vakitleri ve okuma planı

ESMÂÜ'L-HÜSNÂ
• İsimler, parmağınızla çevirdiğiniz büyük bir çarkta
• Her isim için kart: anlamı, açıklaması, geçtiği ayetler ve telaffuzu

NAMAZ VE TAKVİM
• Şehrinize göre namaz vakitleri, farklı hesaplama yöntemleri ve mezhepler
• Kıble yönü
• Kısa ezanlı namaz hatırlatıcıları
• Hicri takvim

KURSLAR
• "Namaz Öğrenimi" — adım adım: abdest ve beş vakit namaz
• "Tecvid" — Kur'an'dan örneklerle okuma kuralları
• Video, notlar ve kaynaklarla konu kursları

DUALAR
• Hisnu'l-Müslim'e dayalı, konulara göre günlük dualar ve zikirler
• Arapça metin, okunuş ve anlam

DİLLER VE VERİLER
• Türkçe, İngilizce, Rusça ve Arapça arayüz
• Her şey hesap açmadan çalışır; e-posta koduyla giriş yalnızca cihazlar arası eşitleme içindir
• Reklam yok. İstatistik için uygulama hangi bölümlerin açıldığına dair anonim günlük toplamlar gönderir; ayrıntılı istatistikler yalnızca onayınızla

Metinler ve kayıtlar kaynakları ve lisanslarıyla yayınlanır: https://iqro.forum/tr/sources

## «What's New»

Для первой версии в App Store поле не заполняется. Тексты для следующих выпусков — из
`docs/release/notes-<версия>.md`, как для Google Play, но без того, что есть только на Android
(например, то, что зависит от Google). Проверка букв и огласовок с 1.0.20 есть и на iPhone. Если
поле всё же попросят (первая версия — только для iPhone, решение 27.11.2026):

- ru: Первый выпуск IQRO для iPhone.
- en: The first release of IQRO for iPhone.
- ar: الإصدار الأول من IQRO لأجهزة iPhone.
- tr: IQRO'nun iPhone için ilk sürümü.

## URL

- Support URL: `https://iqro.forum/ru/contacts` (в локализациях — `/en/`, `/ar/`, `/tr/`)
- Marketing URL: `https://iqro.forum`
- Privacy Policy URL: `https://iqro.forum/ru/privacy` (в локализациях — `/en/`, `/ar/`, `/tr/`)
