# Страница приложения в App Store

Тексты для App Store Connect → приложение → версия iOS и App Information. Основной язык —
русский, локализации — английский (США), арабский, турецкий.

Порядок — по указанию владельца 30.11.2026: «наша киллер фича — это чтение, а программа сама
проверяет в реальном времени, так же разбор таджвида (курс), так же большое количество разных
чтецов». Поэтому в Subtitle, Promotional Text, первой строке описания и первых ключевых словах —
проверка чтения вслух, затем таджвид, затем чтецы; Мусхаф, намаз, Имена Аллаха и ду'а — ниже.
Число чтецов: 221 запись в публичном каталоге `https://iqro.forum/api/v1/reciters` (219 разных
имён, у всех есть чтение для прослушивания) на 30.11.2026 — пишем «более 200». Описание шире,
чем в [google-play-listing.md](google-play-listing.md), и без «Продолжить с Google»: на iOS
этого входа нет (см. [app-store.md](app-store.md), раздел 14).

Лимиты App Store Connect: Name и Subtitle — до 30 знаков, Promotional Text — до 170,
Description — до 4000, Keywords — до 100 **байт** в UTF-8 (так в справке Apple: кириллица и
арабские буквы — по 2 байта, поэтому в ru и ar влезает около 50 знаков; слова через запятую без
пробелов, слова из названия и подзаголовка не повторяем: App Store и так ищет по ним).
Promotional Text можно менять без новой версии. При правке считайте снова.

Счёт 30.11.2026 (знаки, в скобках — байты UTF-8):

| Язык | Name /30 | Subtitle /30 | Promotional Text /170 | Keywords /100 | Description /4000 |
|---|---|---|---|---|---|
| ru | 27 | 30 | 162 | 51 (93 Б) | 2508 |
| en-US | 27 | 26 | 164 | 97 (97 Б) | 2546 |
| ar | 24 | 29 | 145 | 51 (93 Б) | 2055 |
| tr | 27 | 28 | 164 | 79 (82 Б) | 2345 |

Проверка чтения на iPhone с 1.0.20 — та же модель в телефоне, что на Android: слова, буквы и
огласовки. Распознавание Apple включается, только если модель не запустилась, и сверяет одни
слова. Поэтому в описании сказано «может ошибаться». Из таджвида модель отмечает только почти
пропущенную гунну и вдвое укороченный мадд муттасыль — в тексты это не выносим.

Названия en-US и ar изменены 30.11.2026 при вводе в App Store Connect: Apple не приняла
«IQRO — Quran, Audio & Prayer» и «IQRO — القرآن والتلاوة والصلاة» как уже занятые. В App
Store Connect сейчас — варианты ниже.

Шапка страницы («Заголовок и результаты поиска», iOS 27+) — к следующей версии:
[app-store-header](app-store-header/README.md), 4 языка, в App Store Connect не загружена.

### Ключевые слова к следующей версии (подготовлено 01.12.2026)

Вписать в App Store Connect вместе со следующей версией (ключевые слова меняются только с версией).

| Язык | Сейчас | Следующая версия | Байт | Почему |
|---|---|---|---|---|
| en-US | `reciter,quran reading,hifz,koran,salah,adhan,dua,surah,islam,muslim,qibla,namaz,azan,tafsir,hijri` | `reciter,reading,prayer,hifz,koran,mushaf,adhan,dua,surah,islam,muslim,qibla,namaz,azan,tafsir,hijri` | 99 | «salah» и «quran» уже в названии; «prayer» после смены названия на «Salah» больше нигде нет, а «prayer times» ищут часто; добавлен «mushaf» |
| tr | `kari,hafız,kuran,ezan,dua,sure,islam,hicri,kıble,ezber,hatim,tefsir,esma,kıraat` | `kari,hafız,kuran,ezan,dua,sure,islam,hicri,kıble,ezber,hatim,tefsir,esma,kıraat,mushaf,vakti` | 95 | было 18 байт свободно; «vakti» вместе с «Namaz» из названия даёт «namaz vakti» |
| ru | без изменений | — | 93 | места нет; менять слова — по статистике поиска |
| ar | без изменений | — | 93 | то же |

Через 2–4 недели после выхода посмотреть в App Analytics («Источники» → поиск в App Store), по
каким словам приходят, и тогда решить, какие слова ru и ar заменить.

Нельзя: упоминать Android и другие платформы, цены, «лучший» и «№1», чужие названия
приложений в ключевых словах (правило 2.3).

## Русский (ru)

**Name:** IQRO — Коран, аудио и намаз

**Subtitle:** Проверка чтения вслух, таджвид

**Promotional Text:** Читайте Коран вслух — IQRO слушает в реальном времени, ведёт по словам и сразу показывает ошибку. Курс таджвида с разбором правил и более 200 чтецов. Без рекламы.

**Keywords:** `чтец,хифз,азан,дуа,сура,кибла,тафсир,аят,ислам,зикр`

**Description:**

IQRO слушает, как вы читаете Коран: читайте вслух — приложение в реальном времени ведёт вас по словам и сразу показывает ошибку.

ЧТЕНИЕ ВСЛУХ С ПРОВЕРКОЙ
• Включите микрофон и читайте: слово, которое вы читаете, подсвечивается
• Пропущенное или неверное слово, ошибку в букве или огласовке приложение сразу отметит красным и лёгкой вибрацией — прочитайте верно, и чтение пойдёт дальше
• Голос слушает программа в самом телефоне: звук никуда не уходит и не хранится, интернет не нужен. Программа может ошибаться и не заменяет учителя

ТАДЖВИД
• Курс «Таджвид»: правила по шагам, буквы каждого правила, примеры из Корана со звуком
• Разбор таджвида аята: какое правило, почему оно здесь и как читать, с прослушиванием фрагмента
• Практика: найдите правило в аяте, назовите его, узнайте на слух
• Мусхаф с цветами таджвида

ЧТЕЦЫ
• Более 200 чтецов в стилях муратталь, муджаввад и муаллим
• Поаятная подсветка в Мусхафе во время чтения
• Очередь: следующая сура или весь Коран подряд, скорость, перемотка, управление с экрана блокировки

КОРАН И МУСХАФ
• Страницы Мусхафа в нескольких вариантах и ночной режим
• Арабский текст с переводом и тафсиром под каждым аятом
• Закладки, заметки к аятам и продолжение с того места, где остановились
• Поделиться аятом: картинка с арабским текстом или ссылка на суру
• Скачанные страницы и аудио доступны без интернета

ЕЖЕДНЕВНАЯ ПРАКТИКА
• Дневная цель и план чтения, распределённый между пятью намазами
• Заучивание с повторами аятов и напоминания о повторении
• Виджеты на главный экран: время намаза и план чтения

НАМАЗ
• Время намаза по вашему городу, разные методы расчёта и мазхабы
• Направление киблы и календарь Хиджры
• Напоминания о намазе с коротким азаном
• Курс «Обучение намазу» — пошагово: вуду и пять молитв

99 ИМЁН АЛЛАХА
• Имена на большом колесе: крутите пальцем
• Карточка имени: значение, толкование, аяты, где оно встречается, и произношение

КУРСЫ И ДУ'А
• Тематические курсы с видео, конспектами и источниками
• Ду'а и зикры на каждый день по темам, на основе «Хисн аль-Муслим»: арабский текст, транслитерация и смысл

ЯЗЫКИ И ДАННЫЕ
• Интерфейс на русском, английском, арабском и турецком
• Всё работает без регистрации; вход по коду из письма нужен только для синхронизации между устройствами
• Без рекламы. Для статистики приложение отправляет обезличенные дневные суммы — какие разделы открывали; подробная статистика — только с вашего согласия

Тексты и записи публикуются с указанием источников и лицензий: https://iqro.forum/ru/sources

## English (U.S.) (en-US)

**Name:** IQRO — Quran, Audio & Salah

**Subtitle:** Recitation check & tajweed

**Promotional Text:** Read the Quran aloud: IQRO listens in real time, follows you word by word and shows a slip at once. A tajweed course with rule breakdowns and 200+ reciters. No ads.

**Keywords:** `reciter,quran reading,hifz,koran,salah,adhan,dua,surah,islam,muslim,qibla,namaz,azan,tafsir,hijri`

**Description:**

IQRO listens as you read the Quran: read aloud, and the app follows you word by word in real time and shows a slip at once.

RECITATION CHECK
• Turn the microphone on and read: the word you are reading is highlighted
• A skipped or wrong word, or a slip in a letter or short vowel, is marked in red at once with a light vibration; read it rightly and the reading goes on
• Your voice is heard by a program on the phone itself: the sound goes nowhere and is not kept, no internet needed. It can be wrong and does not replace a teacher

TAJWEED
• The "Tajweed" course: rules step by step, the letters of each rule, examples from the Quran with sound
• Tajweed breakdown of an ayah: which rule, why it applies here and how to read it, with the passage to listen to
• Practice: find the rule in an ayah, name it, recognise it by ear
• Mushaf with tajweed colours

RECITERS
• More than 200 reciters in murattal, mujawwad and muallim styles
• Ayah-by-ayah highlighting in the Mushaf while you listen
• Queue: next surah or the whole Quran in a row, speed, seeking, lock-screen controls

QURAN AND MUSHAF
• Mushaf pages in several editions and a night mode
• Arabic text with a translation and tafsir under each ayah
• Bookmarks, notes on ayahs, and continue where you left off
• Share an ayah as an image with the Arabic text or as a link to the surah
• Downloaded pages and audio work offline

DAILY PRACTICE
• A daily goal and a reading plan spread across the five prayers
• Memorization with ayah repetition and revision reminders
• Home-screen widgets: prayer times and reading plan

PRAYER
• Prayer times for your city, with different calculation methods and madhhabs
• Qibla direction and the Hijri calendar
• Prayer reminders with a short adhan
• The "Learning Salah" course — step by step: wudu and the five prayers

99 NAMES OF ALLAH
• The names on a large wheel you turn with your finger
• A card for each name: meaning, explanation, the ayahs where it appears, and pronunciation

COURSES AND DU'A
• Thematic courses with video, notes and sources
• Daily du'a and adhkar by topic, based on Hisn al-Muslim: Arabic text, transliteration and meaning

LANGUAGES AND DATA
• Interface in English, Russian, Arabic and Turkish
• Everything works without an account; sign-in by email code is only for syncing devices
• No ads. For statistics the app sends anonymous daily totals of which sections were opened; detailed statistics only with your consent

Texts and recordings are published with their sources and licenses: https://iqro.forum/en/sources

## Arabic (ar)

**Name:** IQRO — قرآن وتلاوة وصلاة

**Subtitle:** تصحيح القراءة بالصوت والتجويد

**Promotional Text:** اقرأ القرآن بصوتك: يستمع إليك IQRO لحظة بلحظة، ويتابعك كلمة كلمة وينبّهك إلى الخطأ فورًا. دورة تجويد بشرح الأحكام وأكثر من 200 قارئ. بلا إعلانات.

**Keywords:** `قارئ,مقرئ,حفظ,أذان,دعاء,سورة,قبلة,تفسير,إسلام,أذكار`

**Description:**

IQRO يستمع إليك وأنت تقرأ القرآن: اقرأ بصوتك، فيتابعك التطبيق كلمة كلمة لحظة بلحظة وينبّهك إلى الخطأ فورًا.

القراءة بالصوت مع التصحيح
• شغّل الميكروفون واقرأ: تتميّز الكلمة التي تقرؤها
• الكلمة المتروكة أو الخاطئة، أو الخطأ في حرف أو حركة، تظهر فورًا بالأحمر مع اهتزاز خفيف؛ اقرأها صحيحة فتستمر القراءة
• يستمع إلى صوتك برنامج داخل الهاتف نفسه: لا يُرسل الصوت ولا يُحفظ، ولا حاجة إلى الإنترنت. قد يخطئ البرنامج، ولا يغني عن المعلّم

التجويد
• دورة «التجويد»: الأحكام خطوة بخطوة، وحروف كل حكم، وأمثلة من القرآن بالصوت
• شرح تجويد الآية: أي حكم، ولماذا هنا، وكيف يُقرأ، مع الاستماع إلى المقطع
• تمارين: اعثر على الحكم في الآية، وسمّه، وميّزه بالسمع
• مصحف بألوان التجويد

القرّاء
• أكثر من 200 قارئ بأساليب المرتّل والمجوّد والمعلّم
• تمييز الآية في المصحف أثناء الاستماع
• قائمة تشغيل: السورة التالية أو القرآن كاملًا، السرعة، التقديم، التحكم من شاشة القفل

القرآن والمصحف
• صفحات المصحف بعدة طبعات، ووضع ليلي
• نص السورة بالعربية متصلًا كما في المصحف، بالحجم الذي تختاره
• العلامات والملاحظات على الآيات ومتابعة القراءة من حيث توقفت
• مشاركة الآية صورةً بالنص العربي أو رابطًا إلى السورة
• الصفحات والتلاوات المحمّلة تعمل دون اتصال

الورد اليومي
• هدف يومي وخطة قراءة موزعة على الصلوات الخمس
• الحفظ مع تكرار الآيات وتذكير بالمراجعة
• أدوات على الشاشة الرئيسية: مواقيت الصلاة وخطة القراءة

الصلاة
• مواقيت الصلاة لمدينتك بطرق حساب ومذاهب مختلفة
• اتجاه القبلة والتقويم الهجري
• تذكير بالصلاة مع أذان قصير
• دورة «تعلّم الصلاة» — خطوة بخطوة: الوضوء والصلوات الخمس

أسماء الله الحسنى
• الأسماء على عجلة كبيرة تديرها بإصبعك
• بطاقة لكل اسم: المعنى والشرح والآيات التي ورد فيها والنطق

الدورات والأدعية
• دورات موضوعية بالفيديو والملخصات والمصادر
• أدعية وأذكار يومية حسب الموضوع، من «حصن المسلم»: النص العربي والنطق والمعنى

اللغات والبيانات
• الواجهة بالعربية والإنجليزية والروسية والتركية
• كل شيء يعمل دون حساب؛ الدخول برمز البريد للمزامنة بين الأجهزة فقط
• بلا إعلانات. للإحصاء يرسل التطبيق مجاميع يومية مجهولة الهوية عن الأقسام التي فُتحت؛ أما الإحصاءات المفصّلة فبموافقتك فقط

تُنشر النصوص والتلاوات مع مصادرها وتراخيصها: https://iqro.forum/ar/sources

## Turkish (tr)

**Name:** IQRO — Kur'an, Ses ve Namaz

**Subtitle:** Sesli okuma kontrolü, tecvid

**Promotional Text:** Kur'an'ı sesli okuyun: IQRO sizi anında dinler, kelime kelime takip eder ve hatayı hemen gösterir. Kuralları açıklayan tecvid kursu, 200'den fazla kâri. Reklam yok.

**Keywords:** `kari,hafız,kuran,ezan,dua,sure,islam,hicri,kıble,ezber,hatim,tefsir,esma,kıraat`

**Description:**

IQRO, Kur'an okuyuşunuzu dinler: sesli okuyun, uygulama sizi anında kelime kelime takip eder ve hatayı hemen gösterir.

KONTROLLÜ SESLİ OKUMA
• Mikrofonu açıp okuyun: okuduğunuz kelime vurgulanır
• Atlanan ya da yanlış kelime, harf veya harekedeki hata hemen kırmızıyla ve hafif titreşimle işaretlenir; doğru okuyunca okuma devam eder
• Sesinizi telefonun içindeki bir program dinler: ses hiçbir yere gitmez ve saklanmaz, internet gerekmez. Program yanılabilir, hocanın yerini tutmaz

TECVİD
• "Tecvid" kursu: adım adım kurallar, her kuralın harfleri, Kur'an'dan sesli örnekler
• Ayetin tecvid tahlili: hangi kural, neden burada, nasıl okunur; parçayı dinleme imkânıyla
• Alıştırma: ayette kuralı bulun, adını söyleyin, kulakla tanıyın
• Tecvid renkli Mushaf

KÂRİLER
• Mürettel, mücevved ve muallim tarzında 200'den fazla kâri
• Dinlerken Mushaf'ta ayet ayet vurgulama
• Sıra: sonraki sure veya Kur'an'ın tamamı, hız, ileri-geri sarma, kilit ekranından kontrol

KUR'AN VE MUSHAF
• Birkaç baskıda Mushaf sayfaları ve gece modu
• Her ayetin altında meal ve tefsirle Arapça metin
• Yer imleri, ayetlere notlar ve kaldığınız yerden devam
• Ayeti Arapça metinli bir görsel ya da sureye bağlantı olarak paylaşın
• İndirilen sayfalar ve sesler internetsiz çalışır

GÜNLÜK PRATİK
• Günlük hedef ve beş vakte dağıtılmış okuma planı
• Ayet tekrarlı ezberleme ve tekrar hatırlatıcıları
• Ana ekran widget'ları: namaz vakitleri ve okuma planı

NAMAZ
• Şehrinize göre namaz vakitleri, farklı hesaplama yöntemleri ve mezhepler
• Kıble yönü ve Hicri takvim
• Kısa ezanlı namaz hatırlatıcıları
• "Namaz Öğrenimi" kursu — adım adım: abdest ve beş vakit namaz

ESMÂÜ'L-HÜSNÂ
• İsimler, parmağınızla çevirdiğiniz büyük bir çarkta
• Her isim için kart: anlamı, açıklaması, geçtiği ayetler ve telaffuzu

KURSLAR VE DUALAR
• Video, notlar ve kaynaklarla konu kursları
• Hisnu'l-Müslim'e dayalı, konulara göre günlük dualar ve zikirler: Arapça metin, okunuş ve anlam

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
