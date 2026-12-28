import { formatMessage, type Locale, type TranslationVariables } from "./i18n.ts";

/**
 * Texts for <meta name="description">: what search engines show under the
 * link. Server-only, so the pages' own message bundles do not grow.
 *
 * Section texts are written to fit 120–160 characters. A `…Context` text is a
 * second sentence for pages whose own summary is short (a lesson, a surah).
 */
export const META_DESCRIPTION_MIN = 120;
export const META_DESCRIPTION_MAX = 160;

const ru = {
  home: "IQRO — Коран онлайн: Мединский мусхаф в чтении Хафс, переводы и тафсир, аудио известных чтецов, ду’а и азкары, время намаза, курсы намаза и таджвида.",
  tagline: "IQRO — Коран, аудио чтецов, ду’а, время намаза и курсы на сайте и в приложении.",
  quran: "Читайте 114 сур Священного Корана по аятам или страницам Мединского мусхафа: переходы по джузам и хизбам, переводы, тафсир и поиск по тексту.",
  dua: "Ду’а и азкары из проверяемых изданий: утренние и вечерние поминания, мольбы на каждый день — арабский текст, перевод смысла, транслитерация и источники.",
  audio: "Слушайте Коран онлайн в исполнении известных чтецов: выбирайте чтеца и стиль чтения, включайте любую суру, повторяйте аяты и меняйте скорость.",
  prayer: "Время намаза для вашего города на сегодня: расчёт пяти обязательных молитв по признанным методикам (MWL, Умм аль-Кура, ISNA и др.) и направление киблы.",
  salah: "Пошаговый курс: подготовка к молитве, омовение и пять ежедневных намазов по ханбалитскому мазхабу, с арабским текстом, транслитерацией, переводом и аудио.",
  tajweed: "Курс таджвида: правила чтения Корана по шагам — объяснение простыми словами, примеры из аятов с прослушиванием и упражнение в каждом уроке.",
  courses: "Короткие курсы об основах ислама с конспектами: намаз, таджвид, пост и другое. Учитесь в своём темпе — прогресс сохраняется на этом устройстве.",
  quiz: "Викторины по курсам IQRO: короткие вопросы помогают проверить себя после уроков и закрепить пройденное. Результаты сохраняются на этом устройстве.",
  names: "Прекрасные имена Аллаха на одном колесе: арабское написание, значение, толкование ас-Са‘ди, аят Корана и запись чтеца для каждого имени.",
  reciters: "Каталог чтецов Корана на IQRO: полные лицензированные записи с правом потокового воспроизведения. Выберите чтеца и слушайте любую суру онлайн.",
  quranContext: "Арабский текст по аятам и переход в читалку с переводами и аудио.",
  editionContext: "Читайте Коран онлайн по сурам и аятам на IQRO.",
  audioContext: "Выбирайте суру и слушайте онлайн на IQRO.",
  duaContext: "Арабский текст, смысл, транслитерация и ссылка на источник.",
  courseContext: "Уроков в курсе: {count}. Конспекты и источники — на IQRO.",
  lessonContext: "Урок курса «{course}» на IQRO: объяснение темы, конспект и ссылки на источники.",
  quizContext: "Викторина на IQRO: проверьте себя после курса.",
  salahLessonContext: "Урок курса намаза на IQRO: шаги с арабским текстом, транслитерацией, переводом и аудио.",
  tajweedLessonContext: "Урок курса таджвида на IQRO: объяснение, примеры из аятов с прослушиванием и упражнение.",
};

type SeoTexts = Record<keyof typeof ru, string>;
export type SeoTextKey = keyof SeoTexts;

const en: SeoTexts = {
  home: "IQRO — the Quran online: the Madani Mushaf in Hafs, translations and tafsir, audio by known reciters, duas and adhkar, prayer times, salah and tajweed courses.",
  tagline: "IQRO — the Quran, reciters' audio, duas, prayer times and courses on the site and in the app.",
  quran: "Read all 114 surahs of the Holy Quran by ayah or by Madani Mushaf page: navigation by juz and hizb, translations, tafsir and search across the text.",
  dua: "Duas and adhkar from traceable editions: morning and evening remembrance and daily supplications, with Arabic text, meaning, transliteration and sources.",
  audio: "Listen to the Quran online from well-known reciters: choose a reciter and a recitation style, play any surah, repeat ayahs and change the speed.",
  prayer: "Prayer times for your city today: the five obligatory prayers calculated with recognized methods (MWL, Umm al-Qura, ISNA and others), plus the qibla direction.",
  salah: "Step-by-step course: preparing for prayer, ablution and the five daily prayers in the Hanbali school, with Arabic text, transliteration, translation and audio.",
  tajweed: "Tajweed course: the rules of reciting the Quran step by step, with a plain explanation, examples from ayahs to listen to and an exercise in every lesson.",
  courses: "Short courses on the basics of Islam with notes: prayer, tajweed, fasting and more. Learn at your own pace — your progress is saved on this device.",
  quiz: "Quizzes on IQRO courses: short questions help you check yourself after the lessons and reinforce what you have learned. Results are saved on this device.",
  names: "The beautiful names of Allah on one wheel: Arabic script, meaning, as-Sa‘di's explanation, a Quran ayah and a reciter's recording for every name.",
  reciters: "The catalog of Quran reciters on IQRO: complete recitations licensed for streaming. Choose a reciter and listen to any surah online.",
  quranContext: "Arabic text ayah by ayah, with a link to the reader with translations and audio.",
  editionContext: "Read the Quran online by surah and ayah on IQRO.",
  audioContext: "Choose a surah and listen online on IQRO.",
  duaContext: "Arabic text, meaning, transliteration and a source reference.",
  courseContext: "Lessons in the course: {count}. Notes and sources on IQRO.",
  lessonContext: "A lesson of the course “{course}” on IQRO: the topic explained, notes and source references.",
  quizContext: "A quiz on IQRO: check yourself after the course.",
  salahLessonContext: "A lesson of the prayer course on IQRO: steps with Arabic text, transliteration, translation and audio.",
  tajweedLessonContext: "A lesson of the tajweed course on IQRO: an explanation, examples from ayahs to listen to and an exercise.",
};

const ar: SeoTexts = {
  home: "IQRO — القرآن الكريم على الإنترنت: مصحف المدينة برواية حفص، وترجمات وتفسير، وتلاوات مشاهير القراء، وأدعية وأذكار، ومواقيت الصلاة، ودورات في الصلاة والتجويد.",
  tagline: "IQRO — القرآن الكريم وتلاوات القراء والأدعية ومواقيت الصلاة والدورات على الموقع وفي التطبيق.",
  quran: "اقرأ سور القرآن الكريم الـ114 حسب الآيات أو صفحات مصحف المدينة، وتنقّل بين الأجزاء والأحزاب، مع الترجمات والتفسير والبحث في النص.",
  dua: "أدعية وأذكار من طبعات موثقة المصدر: أذكار الصباح والمساء وأدعية اليوم والليلة، مع النص العربي والمعنى والإحالات إلى المصادر.",
  audio: "استمع إلى القرآن الكريم بأصوات مشاهير القراء: اختر القارئ ونمط التلاوة، وشغّل أي سورة، وكرّر الآيات وغيّر سرعة التلاوة كما يناسبك.",
  prayer: "مواقيت الصلاة في مدينتك اليوم: حساب الصلوات الخمس المفروضة وفق الطرق المعتمدة (رابطة العالم الإسلامي وأم القرى وISNA وغيرها) مع اتجاه القبلة.",
  salah: "دورة خطوة بخطوة: الاستعداد للصلاة والوضوء والصلوات الخمس على المذهب الحنبلي، مع النص العربي لكل ذكر وترجمة معناه وتسجيل صوتي للاستماع.",
  tajweed: "دورة التجويد: أحكام تلاوة القرآن الكريم خطوة بخطوة، مع شرح مبسّط وأمثلة من الآيات يمكن الاستماع إليها وتمرين في نهاية كل درس.",
  courses: "دورات قصيرة في أساسيات الإسلام مع ملخصات: الصلاة والتجويد والصيام وغيرها. تعلّم بالسرعة التي تناسبك، ويُحفظ تقدّمك على هذا الجهاز.",
  quiz: "اختبارات على دورات IQRO: أسئلة قصيرة تساعدك على اختبار نفسك بعد الدروس وتثبيت ما تعلّمته. تُحفظ نتائجك على هذا الجهاز تلقائيًا.",
  names: "أسماء الله الحسنى في عجلة واحدة: الاسم بالخط العربي ومعناه وشرح الشيخ السعدي والآية القرآنية التي ورد فيها وتسجيل القارئ لكل اسم.",
  reciters: "دليل قراء القرآن الكريم على IQRO: تلاوات كاملة مرخّصة للبث. اختر القارئ الذي تحب واستمع إلى أي سورة مباشرة على الموقع أو في التطبيق.",
  quranContext: "النص العربي آيةً آية مع رابط إلى القارئ بالترجمات والتلاوات.",
  editionContext: "اقرأ القرآن الكريم على IQRO حسب السور والآيات.",
  audioContext: "اختر السورة واستمع مباشرة على IQRO.",
  duaContext: "النص العربي والمعنى والإحالة إلى المصدر.",
  courseContext: "عدد دروس الدورة: {count}. الملخصات والمصادر على IQRO.",
  lessonContext: "درس من دورة «{course}» على IQRO: شرح الموضوع مع ملخص وإحالات إلى المصادر.",
  quizContext: "اختبار على IQRO: اختبر نفسك بعد الدورة.",
  salahLessonContext: "درس من دورة الصلاة على IQRO: خطوات مع النص العربي والترجمة والتسجيل الصوتي.",
  tajweedLessonContext: "درس من دورة التجويد على IQRO: شرح وأمثلة من الآيات مع الاستماع وتمرين.",
};

const tr: SeoTexts = {
  home: "IQRO — çevrim içi Kur'an: Hafs rivayetiyle Medine Mushafı, mealler ve tefsir, tanınmış kârilerden kayıtlar, dualar, namaz vakitleri, namaz ve tecvid kursları.",
  tagline: "IQRO — Kur'an, kâri ses kayıtları, dualar, namaz vakitleri ve kurslar sitede ve uygulamada.",
  quran: "Kur'an-ı Kerim'in 114 suresini ayet ayet veya Medine Mushafı sayfasıyla okuyun: cüz ve hizb geçişleri, mealler, tefsir ve metin içinde arama.",
  dua: "Kaynağı izlenebilir baskılardan dualar ve zikirler: sabah akşam zikirleri ve günlük dualar; Arapça metin, anlam, okunuş ve kaynaklarıyla birlikte.",
  audio: "Kur'an'ı tanınmış kârilerden çevrim içi dinleyin: kâriyi ve okuyuş stilini seçin, istediğiniz sureyi açın, ayetleri tekrarlayın ve hızı değiştirin.",
  prayer: "Şehriniz için bugünün namaz vakitleri: beş vakit farz namazın kabul görmüş yöntemlerle (MWL, Ümmü'l-Kura, ISNA ve diğerleri) hesabı ve kıble yönü.",
  salah: "Adım adım kurs: Hanbelî mezhebine göre namaza hazırlık, abdest ve beş vakit namaz; Arapça metin, okunuş, meal ve ses kaydıyla.",
  tajweed: "Tecvid kursu: Kur'an okuma kuralları adım adım; her derste sade bir açıklama, dinleyebileceğiniz ayet örnekleri ve bir alıştırma.",
  courses: "İslam'ın temelleri üzerine notlu kısa kurslar: namaz, tecvid, oruç ve daha fazlası. Kendi hızınızda ilerleyin; ilerlemeniz bu cihazda saklanır.",
  quiz: "IQRO kursları için testler: kısa sorular derslerden sonra kendinizi sınamanıza ve öğrendiklerinizi pekiştirmenize yardım eder. Sonuçlar bu cihazda saklanır.",
  names: "Allah'ın güzel isimleri tek bir çarkta: her isim için Arapça yazılışı, anlamı, es-Sa‘dî'nin açıklaması, Kur'an ayeti ve kâri kaydı.",
  reciters: "IQRO'daki Kur'an kârileri kataloğu: akış izni bulunan tam kıraat kayıtları. Bir kâri seçin ve istediğiniz sureyi çevrim içi dinleyin.",
  quranContext: "Ayet ayet Arapça metin ve meal ile ses içeren okuyucuya bağlantı.",
  editionContext: "Kur'an'ı IQRO'da sure sure, ayet ayet çevrim içi okuyun.",
  audioContext: "Sureyi seçin ve IQRO'da çevrim içi dinleyin.",
  duaContext: "Arapça metin, anlam, okunuş ve kaynak bilgisi.",
  courseContext: "Kurstaki ders sayısı: {count}. Notlar ve kaynaklar IQRO'da.",
  lessonContext: "IQRO'daki “{course}” kursundan bir ders: konunun açıklaması, notlar ve kaynaklar.",
  quizContext: "IQRO'da bir test: kurstan sonra kendinizi sınayın.",
  salahLessonContext: "IQRO namaz kursundan bir ders: Arapça metin, okunuş, meal ve ses kaydıyla adımlar.",
  tajweedLessonContext: "IQRO tecvid kursundan bir ders: açıklama, dinlenebilir ayet örnekleri ve alıştırma.",
};

export const SEO_TEXTS: Record<Locale, SeoTexts> = { ru, en, ar, tr };

export function seoText(
  locale: Locale,
  key: SeoTextKey,
  variables: TranslationVariables = {},
): string {
  return formatMessage(SEO_TEXTS[locale][key], variables);
}

function sentence(text: string): string {
  const clean = text.replace(/\s+/g, " ").trim();
  return /[.!?…؟。]$/.test(clean) ? clean : `${clean}.`;
}

function shorten(text: string): string {
  if (text.length <= META_DESCRIPTION_MAX) return text;
  const head = text.slice(0, META_DESCRIPTION_MAX);
  // A whole sentence, when one ends late enough; otherwise whole words.
  const sentenceEnd = Math.max(
    head.lastIndexOf(". "),
    head.lastIndexOf("! "),
    head.lastIndexOf("? "),
    head.lastIndexOf("؟ "),
  );
  if (sentenceEnd + 1 >= META_DESCRIPTION_MIN) return head.slice(0, sentenceEnd + 1);
  const cut = text.slice(0, META_DESCRIPTION_MAX - 1);
  const wordEnd = cut.lastIndexOf(" ");
  return `${cut.slice(0, wordEnd > 0 ? wordEnd : cut.length).replace(/[\s,;:—–-]+$/, "")}…`;
}

/**
 * One description from the page's own text and the sentences that may follow
 * it. Sentences are added only while the text is shorter than search engines
 * expect; a long text is cut at a sentence or a word.
 */
export function fitMetaDescription(
  text: string,
  followUps: ReadonlyArray<string | null | undefined> = [],
): string {
  let result = text.replace(/\s+/g, " ").trim();
  for (const followUp of followUps) {
    if (result.length >= META_DESCRIPTION_MIN) break;
    if (!followUp?.trim()) continue;
    result = result ? `${sentence(result)} ${followUp.replace(/\s+/g, " ").trim()}` : followUp.trim();
  }
  return shorten(result);
}
