# ruff: noqa: RUF001, E501
"""The first chapter of the tajweed course: the alphabet and its sounds.

Letters and their forms, where the sounds are made (makharij), short vowels,
sukoon, shaddah and tanween, long vowels. These lessons teach reading before
the rules, so they have no target in the Quran markup: no examples from the
verses and no «find the rule» step. Each has its texts and one or two tables.

Like `course_simple.py`, this is not part of a course version: the server adds
the chapter when it serves the document, and only to clients that ask for it
with `basics=1` (docs/tajweed/course.md, «Алфавит и звуки»). Older apps do not
know a lesson without a target, so they never get it.
"""

from __future__ import annotations

import copy
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from typing import Any

from quran_backend.modules.core.editorial.markup import parse_notes, plain_markup

Texts = dict[str, str]
LANGUAGES = ("ru", "en", "ar", "tr")

SECTION = "alphabet"
KIND = "basics"
# Not a colour of the Mushaf: these lessons are about reading itself, not a rule.
COLOR = "#4F6D7A"
GLYPH = "أ ب"
TATWEEL = "ـ"

SECTION_TITLE: Texts = {
    "ru": "Алфавит и звуки",
    "en": "Alphabet and sounds",
    "ar": "الحروف وأصواتها",
    "tr": "Alfabe ve sesler",
}
SECTION_SUMMARY: Texts = {
    "ru": "Буквы, где рождаются звуки, огласовки и долгие гласные",
    "en": "Letters, where sounds are made, vowel signs and long vowels",
    "ar": "الحروف ومخارجها والحركات والمدود",
    "tr": "Harfler, seslerin çıktığı yerler, harekeler ve uzun ünlüler",
}

# The 28 letters in alphabetical order, with their names in every language.
# `joins` is False for the six letters that never join the letter after them.
LETTERS: tuple[tuple[str, Texts, bool], ...] = (
    ("ا", {"ru": "Алиф", "en": "Alif", "ar": "ألف", "tr": "Elif"}, False),
    ("ب", {"ru": "Ба", "en": "Ba", "ar": "باء", "tr": "Be"}, True),
    ("ت", {"ru": "Та", "en": "Ta", "ar": "تاء", "tr": "Te"}, True),
    ("ث", {"ru": "Са", "en": "Tha", "ar": "ثاء", "tr": "Se"}, True),
    ("ج", {"ru": "Джим", "en": "Jim", "ar": "جيم", "tr": "Cîm"}, True),
    ("ح", {"ru": "Ха", "en": "Ḥa", "ar": "حاء", "tr": "Hâ"}, True),
    ("خ", {"ru": "Хо", "en": "Kha", "ar": "خاء", "tr": "Hı"}, True),
    ("د", {"ru": "Даль", "en": "Dal", "ar": "دال", "tr": "Dâl"}, False),
    ("ذ", {"ru": "Заль", "en": "Dhal", "ar": "ذال", "tr": "Zel"}, False),
    ("ر", {"ru": "Ра", "en": "Ra", "ar": "راء", "tr": "Râ"}, False),
    ("ز", {"ru": "Зай", "en": "Zay", "ar": "زاي", "tr": "Ze"}, False),
    ("س", {"ru": "Син", "en": "Sin", "ar": "سين", "tr": "Sîn"}, True),
    ("ش", {"ru": "Шин", "en": "Shin", "ar": "شين", "tr": "Şîn"}, True),
    ("ص", {"ru": "Сад", "en": "Ṣad", "ar": "صاد", "tr": "Sâd"}, True),
    ("ض", {"ru": "Дад", "en": "Ḍad", "ar": "ضاد", "tr": "Dâd"}, True),
    ("ط", {"ru": "Та (твёрдая)", "en": "Ṭa", "ar": "طاء", "tr": "Tı"}, True),
    ("ظ", {"ru": "За (твёрдая)", "en": "Ẓa", "ar": "ظاء", "tr": "Zı"}, True),
    ("ع", {"ru": "Айн", "en": "ʿAyn", "ar": "عين", "tr": "Ayn"}, True),
    ("غ", {"ru": "Гайн", "en": "Ghayn", "ar": "غين", "tr": "Gayn"}, True),
    ("ف", {"ru": "Фа", "en": "Fa", "ar": "فاء", "tr": "Fe"}, True),
    ("ق", {"ru": "Каф", "en": "Qaf", "ar": "قاف", "tr": "Kaf"}, True),
    ("ك", {"ru": "Кяф", "en": "Kaf", "ar": "كاف", "tr": "Kef"}, True),
    ("ل", {"ru": "Лям", "en": "Lam", "ar": "لام", "tr": "Lâm"}, True),
    ("م", {"ru": "Мим", "en": "Mim", "ar": "ميم", "tr": "Mîm"}, True),
    ("ن", {"ru": "Нун", "en": "Nun", "ar": "نون", "tr": "Nûn"}, True),
    ("ه", {"ru": "Ха (лёгкая)", "en": "Ha", "ar": "هاء", "tr": "He"}, True),
    ("و", {"ru": "Вав", "en": "Waw", "ar": "واو", "tr": "Vav"}, False),
    ("ي", {"ru": "Йа", "en": "Ya", "ar": "ياء", "tr": "Ye"}, True),
)


def letter_forms(letter: str, *, joins: bool) -> tuple[str, str, str, str]:
    """Alone, at the start, in the middle and at the end of a word.

    Drawn with a tatweel so any Arabic font shapes them, as in a primer. A
    letter that does not join the next one looks the same at the start as
    alone, and the same in the middle as at the end.
    """
    if joins:
        return letter, letter + TATWEEL, TATWEEL + letter + TATWEEL, TATWEEL + letter
    return letter, letter, TATWEEL + letter, TATWEEL + letter


@dataclass(frozen=True, slots=True)
class Column:
    label: Texts
    arabic: bool


@dataclass(frozen=True, slots=True)
class Group:
    """Rows under one heading; a cell is Arabic text or a text in every language."""

    title: Texts | None
    rows: tuple[tuple[str | Texts, ...], ...]


@dataclass(frozen=True, slots=True)
class Table:
    title: Texts | None
    columns: tuple[Column, ...]
    groups: tuple[Group, ...]


@dataclass(frozen=True, slots=True)
class Lesson:
    slug: str
    minutes: int
    title: Texts
    summary: Texts
    explanation: Texts
    how: Texts
    sources: Texts
    tables: tuple[Table, ...]


def _t(ru: str, en: str, ar: str, tr: str) -> Texts:
    return {"ru": ru, "en": en, "ar": ar, "tr": tr}


def _col(ru: str, en: str, ar: str, tr: str, *, arabic: bool = False) -> Column:
    return Column(_t(ru, en, ar, tr), arabic)


LETTERS_TABLE = Table(
    title=None,
    columns=(
        _col("Название", "Name", "الاسم", "Adı"),
        _col("Отдельно", "Alone", "منفردة", "Tek başına", arabic=True),
        _col("Начало", "Start", "أول الكلمة", "Başta", arabic=True),
        _col("Середина", "Middle", "وسطها", "Ortada", arabic=True),
        _col("Конец", "End", "آخرها", "Sonda", arabic=True),
    ),
    groups=(
        Group(
            title=None,
            rows=tuple(
                (name, *letter_forms(letter, joins=joins)) for letter, name, joins in LETTERS
            ),
        ),
    ),
)

SOURCE_JAZARI = _t(
    "Ибн аль-Джазари. Аль-Мукаддима аль-Джазарийя (المقدمة الجزرية), главы о махраджах и сыфатах.",
    "Ibn al-Jazari. Al-Muqaddimah al-Jazariyyah (المقدمة الجزرية), the chapters on makharij and sifat.",
    "ابن الجزري، المقدمة الجزرية، باب مخارج الحروف وباب صفاتها.",
    "İbnü'l-Cezerî. el-Mukaddimetü'l-Cezeriyye (المقدمة الجزرية), mahreçler ve sıfatlar bölümleri.",
)
SOURCE_NURANIYYA = _t(
    "Нур Мухаммад Хаккани. Нураниййа каида (القاعدة النورانية) — азбука для начинающих.",
    "Nur Muhammad Haqqani. Al-Qaidah an-Nuraniyyah (القاعدة النورانية) — a primer for beginners.",
    "نور محمد حقاني، القاعدة النورانية.",
    "Nur Muhammed Hakkânî. el-Kâidetü'n-Nûrâniyye (القاعدة النورانية) — başlangıç elifbası.",
)


def _lines(*sources: Texts) -> Texts:
    return {language: "\n".join(source[language] for source in sources) for language in LANGUAGES}


LESSONS: tuple[Lesson, ...] = (
    Lesson(
        slug="letters",
        minutes=6,
        title=_t(
            "Буквы и их формы", "Letters and their forms", "الحروف وأشكالها", "Harfler ve şekilleri"
        ),
        summary=_t(
            "28 букв и то, как каждая пишется отдельно, в начале, в середине и в конце слова.",
            "The 28 letters and how each is written alone, at the start, in the middle and at the end of a word.",
            "الحروف الثمانية والعشرون، وكيف يُكتب كل حرف منفردًا وفي أول الكلمة ووسطها وآخرها.",
            "28 harf ve her birinin tek başına, kelimenin başında, ortasında ve sonunda nasıl yazıldığı.",
        ),
        explanation=_t(
            "Арабское письмо идёт **справа налево**. В алфавите 28 букв, и все они — согласные. "
            "Короткие гласные пишутся значками над буквой и под ней: о них следующие уроки.\n\n"
            "Буквы в слове соединяются, поэтому у буквы до четырёх форм: отдельно, в начале, в середине и в конце слова. "
            "Основа буквы почти не меняется — меняются хвостики, которыми она соединяется с соседями.\n\n"
            "! Шесть букв не соединяются со следующей буквой: ا د ذ ر ز و. После них слово продолжается так, будто начинается заново.\n\n"
            "Многие буквы различаются только точками: ب ت ث, ج ح خ, د ذ, ر ز, س ش, ص ض, ط ظ, ع غ. Смотрите на число точек и на то, стоят они над буквой или под ней.\n\n"
            "Хамза ء — тоже звук: короткий толчок в горле. Она пишется отдельно или сидит на алифе, ва́ве или йа: أ إ ؤ ئ.",
            "Arabic is written **from right to left**. The alphabet has 28 letters, and all of them are consonants. "
            "Short vowels are written as small signs above and below the letter: they are the next lessons.\n\n"
            "Letters join inside a word, so a letter has up to four forms: alone, at the start, in the middle and at the end of a word. "
            "The body of the letter hardly changes — only the strokes that join it to its neighbours do.\n\n"
            "! Six letters never join the letter after them: ا د ذ ر ز و. After them the word goes on as if it started again.\n\n"
            "Many letters differ only in their dots: ب ت ث, ج ح خ, د ذ, ر ز, س ش, ص ض, ط ظ, ع غ. Look at how many dots there are and whether they are above or below.\n\n"
            "The hamza ء is a sound too: a short catch in the throat. It is written alone or sits on an alif, a waw or a ya: أ إ ؤ ئ.",
            "تُكتب العربية **من اليمين إلى اليسار**، وحروفها ثمانية وعشرون حرفًا كلها صوامت، "
            "أما الحركات القصيرة فعلامات فوق الحرف وتحته، وهي موضوع الدروس التالية.\n\n"
            "تتصل الحروف في الكلمة، فيكون للحرف إلى أربعة أشكال: منفردًا وفي أول الكلمة ووسطها وآخرها. "
            "يبقى جسم الحرف تقريبًا كما هو، ويتغير ما يصله بجاره.\n\n"
            "! ستة أحرف لا تتصل بما بعدها: ا د ذ ر ز و، فيُكتب ما بعدها كأن الكلمة تبدأ من جديد.\n\n"
            "وحروف كثيرة لا يفرق بينها إلا النقط: ب ت ث، ج ح خ، د ذ، ر ز، س ش، ص ض، ط ظ، ع غ؛ فانظر إلى عدد النقط وموضعها فوق الحرف أو تحته.\n\n"
            "والهمزة ء صوت أيضًا، تُكتب منفردة أو على ألف أو واو أو ياء: أ إ ؤ ئ.",
            "Arapça **sağdan sola** yazılır. Alfabede 28 harf vardır ve hepsi ünsüzdür. "
            "Kısa ünlüler harfin üstüne ve altına konan işaretlerle yazılır; onlar sonraki derslerdedir.\n\n"
            "Kelimede harfler birleşir; bu yüzden bir harfin dörde kadar şekli olur: tek başına, kelimenin başında, ortasında ve sonunda. "
            "Harfin gövdesi pek değişmez, yalnızca onu komşularına bağlayan uçlar değişir.\n\n"
            "! Altı harf kendinden sonraki harfe bağlanmaz: ا د ذ ر ز و. Onlardan sonra kelime yeniden başlıyormuş gibi devam eder.\n\n"
            "Pek çok harf yalnızca noktalarıyla ayrılır: ب ت ث, ج ح خ, د ذ, ر ز, س ش, ص ض, ط ظ, ع غ. Noktaların sayısına ve harfin üstünde mi altında mı olduğuna bakın.\n\n"
            "Hemze ء de bir sestir: boğazda kısa bir kesilme. Tek başına yazılır ya da elif, vav veya ye üzerinde durur: أ إ ؤ ئ.",
        ),
        how=_t(
            "- Идите по таблице строка за строкой: назовите букву и найдите её во всех формах.\n"
            "- Сравните буквы, которые различаются только точками.\n"
            "- Откройте любую страницу Мусхафа и найдите на ней одну букву во всех её формах.",
            "- Go through the table row by row: name the letter and find it in all its forms.\n"
            "- Compare the letters that differ only in their dots.\n"
            "- Open any page of the Mushaf and find one letter on it in all its forms.",
            "- اقرأ الجدول سطرًا سطرًا: سمِّ الحرف وتعرّف عليه في كل أشكاله.\n"
            "- قارن بين الحروف التي لا يفرق بينها إلا النقط.\n"
            "- افتح أي صفحة من المصحف وابحث فيها عن حرف واحد بكل أشكاله.",
            "- Tabloyu satır satır geçin: harfin adını söyleyin ve onu bütün şekillerinde bulun.\n"
            "- Yalnızca noktalarıyla ayrılan harfleri karşılaştırın.\n"
            "- Mushaf'tan herhangi bir sayfa açın ve bir harfi orada bütün şekilleriyle bulun.",
        ),
        sources=_lines(SOURCE_NURANIYYA),
        tables=(LETTERS_TABLE,),
    ),
    Lesson(
        slug="makharij",
        minutes=7,
        title=_t(
            "Где рождаются звуки",
            "Where the sounds are made",
            "مخارج الحروف",
            "Seslerin çıktığı yerler",
        ),
        summary=_t(
            "Махрадж — место, где рождается звук буквы. Похожие на слух буквы рождаются в разных местах, и путать их нельзя.",
            "A makhraj is the place where a letter's sound is made. Letters that sound alike come from different places and must not be mixed up.",
            "المخرج موضع خروج الحرف، والحروف المتشابهة في السمع تخرج من مواضع مختلفة فلا يُخلط بينها.",
            "Mahreç, harfin sesinin çıktığı yerdir. Kulağa benzer gelen harfler farklı yerlerden çıkar ve karıştırılmamalıdır.",
        ),
        explanation=_t(
            "Махрадж (مخرج) — место, где рождается звук буквы. Учёные таджвида делят их на пять областей:\n"
            "1. Пустота рта и горла — долгие гласные ا و ي.\n"
            "2. Горло — шесть букв: ء ه из глубины, ع ح из середины, غ خ ближе ко рту.\n"
            "3. Язык — 18 букв, от корня языка до его кончика.\n"
            "4. Губы — ف و ب م.\n"
            "5. Нос — гунна, носовой звук нуна и мима.\n\n"
            "Чтобы найти махрадж буквы, поставьте перед ней хамзу с фатхой и произнесите букву с сукуном: أَبْ, أَتْ, أَقْ. Где звук остановился — там и махрадж.\n\n"
            "Семь букв всегда читаются **твёрдо**, полным ртом: خ ص ض غ ط ق ظ. Их запоминают фразой خُصَّ ضَغْطٍ قِظْ.\n\n"
            "! Буквы, похожие для нашего уха, — разные буквы. Перепутав их, можно изменить смысл: قَلْب — «сердце», كَلْب — «собака».",
            "A makhraj (مخرج) is the place where a letter's sound is made. Tajweed scholars group them into five areas:\n"
            "1. The empty space of the mouth and throat — the long vowels ا و ي.\n"
            "2. The throat — six letters: ء ه from its depth, ع ح from its middle, غ خ nearest the mouth.\n"
            "3. The tongue — 18 letters, from its root to its tip.\n"
            "4. The lips — ف و ب م.\n"
            "5. The nose — ghunnah, the nasal sound of noon and meem.\n\n"
            "To find a letter's makhraj, put a hamza with fatha before it and say the letter with sukoon: أَبْ, أَتْ, أَقْ. Where the sound stops is its makhraj.\n\n"
            "Seven letters are always read **heavy**, with a full mouth: خ ص ض غ ط ق ظ. They are remembered by the phrase خُصَّ ضَغْطٍ قِظْ.\n\n"
            "! Letters that sound alike to us are different letters. Mixing them up can change the meaning: قَلْب is «heart», كَلْب is «dog».",
            "المخرج موضع خروج الحرف، وقد جمعها علماء التجويد في خمسة مواضع:\n"
            "1. الجوف: حروف المد ا و ي.\n"
            "2. الحلق: ستة أحرف، ء ه من أقصاه، ع ح من وسطه، غ خ من أدناه إلى الفم.\n"
            "3. اللسان: ثمانية عشر حرفًا من أقصاه إلى طرفه.\n"
            "4. الشفتان: ف و ب م.\n"
            "5. الخيشوم: الغنة في النون والميم.\n\n"
            "ولمعرفة مخرج الحرف أدخل عليه همزة مفتوحة وانطقه ساكنًا: أَبْ، أَتْ، أَقْ، فحيث انقطع الصوت فثَمّ مخرجه.\n\n"
            "وسبعة أحرف تُفخَّم دائمًا، وهي حروف الاستعلاء: خ ص ض غ ط ق ظ، يجمعها قولهم: خُصَّ ضَغْطٍ قِظْ.\n\n"
            "! الحروف المتقاربة في السمع حروف مختلفة، والخلط بينها قد يغيّر المعنى: قَلْب غير كَلْب.",
            "Mahreç (مخرج), harfin sesinin çıktığı yerdir. Tecvid âlimleri bunları beş bölgede toplar:\n"
            "1. Ağız ve boğaz boşluğu — uzun ünlüler ا و ي.\n"
            "2. Boğaz — altı harf: ء ه en dipten, ع ح ortadan, غ خ ağza en yakın yerden.\n"
            "3. Dil — kökünden ucuna kadar 18 harf.\n"
            "4. Dudaklar — ف و ب م.\n"
            "5. Burun — gunne, nûn ve mîmin genizden gelen sesi.\n\n"
            "Bir harfin mahrecini bulmak için önüne üstünlü bir hemze getirip harfi sükûnla okuyun: أَبْ, أَتْ, أَقْ. Sesin durduğu yer mahrecidir.\n\n"
            "Yedi harf her zaman **kalın**, ağız dolusu okunur: خ ص ض غ ط ق ظ. Bunlar خُصَّ ضَغْطٍ قِظْ sözüyle ezberlenir.\n\n"
            "! Kulağımıza benzer gelen harfler ayrı harflerdir. Karıştırmak anlamı değiştirebilir: قَلْب «kalp», كَلْب ise «köpek» demektir.",
        ),
        how=_t(
            "- Произнесите каждую букву с сукуном после أَ: أَبْ, أَتْ, أَثْ… Следите, где останавливается звук.\n"
            "- Пары из таблицы «Похожие буквы» читайте подряд: أَسْ — أَصْ, أَتْ — أَطْ, أَكْ — أَقْ.\n"
            "- Удобно упражняться перед зеркалом.\n\n"
            "! Махраджи лучше всего ставить с преподавателем: он услышит то, чего не слышите вы.",
            "- Say each letter with sukoon after أَ: أَبْ, أَتْ, أَثْ… Notice where the sound stops.\n"
            "- Read the pairs from the «Similar letters» table one after the other: أَسْ — أَصْ, أَتْ — أَطْ, أَكْ — أَقْ.\n"
            "- A mirror helps.\n\n"
            "! Makharij are best learnt with a teacher: they hear what you do not.",
            "- انطق كل حرف ساكنًا بعد أَ: أَبْ، أَتْ، أَثْ… ولاحظ أين ينقطع الصوت.\n"
            "- اقرأ أزواج جدول «حروف متشابهة» متتابعة: أَسْ — أَصْ، أَتْ — أَطْ، أَكْ — أَقْ.\n"
            "- يفيد التدرب أمام المرآة.\n\n"
            "! تُضبط المخارج على يد معلم، فهو يسمع ما لا تسمعه من نفسك.",
            "- Her harfi أَ'dan sonra sükûnla okuyun: أَبْ, أَتْ, أَثْ… Sesin nerede durduğuna dikkat edin.\n"
            "- «Benzer harfler» tablosundaki çiftleri art arda okuyun: أَسْ — أَصْ, أَتْ — أَطْ, أَكْ — أَقْ.\n"
            "- Ayna karşısında çalışmak işe yarar.\n\n"
            "! Mahreçler en iyi bir hocayla öğrenilir: o, sizin duymadığınızı duyar.",
        ),
        sources=_lines(SOURCE_JAZARI),
        tables=(
            Table(
                title=_t("Пять областей", "Five areas", "المواضع الخمسة", "Beş bölge"),
                columns=(
                    _col("Буквы", "Letters", "الحروف", "Harfler", arabic=True),
                    _col("Где рождаются", "Where they are made", "مخرجها", "Çıktığı yer"),
                ),
                groups=(
                    Group(
                        _t(
                            "Пустота рта и горла",
                            "Mouth and throat space",
                            "الجوف",
                            "Ağız ve boğaz boşluğu",
                        ),
                        (
                            (
                                "ا و ي",
                                _t(
                                    "Долгие гласные: звук идёт из пустоты рта и горла, пока хватает выдоха",
                                    "Long vowels: the sound flows from the empty space of the mouth and throat for as long as the breath lasts",
                                    "حروف المد: تخرج من جوف الفم والحلق وتنقطع بانقطاع الهواء",
                                    "Uzun ünlüler: ses, nefes yettiğince ağız ve boğaz boşluğundan akar",
                                ),
                            ),
                        ),
                    ),
                    Group(
                        _t("Горло", "Throat", "الحلق", "Boğaz"),
                        (
                            (
                                "ء ه",
                                _t(
                                    "Глубина горла",
                                    "Deepest part of the throat",
                                    "أقصى الحلق",
                                    "Boğazın en dibi",
                                ),
                            ),
                            (
                                "ع ح",
                                _t(
                                    "Середина горла",
                                    "Middle of the throat",
                                    "وسط الحلق",
                                    "Boğazın ortası",
                                ),
                            ),
                            (
                                "غ خ",
                                _t(
                                    "Верх горла, ближе ко рту",
                                    "Top of the throat, nearest the mouth",
                                    "أدنى الحلق إلى الفم",
                                    "Boğazın ağza en yakın yeri",
                                ),
                            ),
                        ),
                    ),
                    Group(
                        _t("Язык", "Tongue", "اللسان", "Dil"),
                        (
                            (
                                "ق",
                                _t(
                                    "Самый корень языка и мягкое нёбо над ним",
                                    "The very root of the tongue and the soft palate above it",
                                    "أقصى اللسان مع ما فوقه من الحنك الأعلى",
                                    "Dilin en kökü ve üstündeki yumuşak damak",
                                ),
                            ),
                            (
                                "ك",
                                _t(
                                    "Корень языка, чуть ближе ко рту, чем ق",
                                    "The root of the tongue, a little nearer the mouth than ق",
                                    "أقصى اللسان أسفل من مخرج القاف قليلًا",
                                    "Dilin kökü, ق'tan biraz daha ağza yakın",
                                ),
                            ),
                            (
                                "ج ش ي",
                                _t(
                                    "Середина языка и нёбо над ней",
                                    "The middle of the tongue and the palate above it",
                                    "وسط اللسان مع ما فوقه من الحنك الأعلى",
                                    "Dilin ortası ve üstündeki damak",
                                ),
                            ),
                            (
                                "ض",
                                _t(
                                    "Боковой край языка и коренные зубы",
                                    "The side of the tongue against the back teeth",
                                    "إحدى حافتي اللسان مع ما يليها من الأضراس",
                                    "Dilin yan kenarı ve azı dişleri",
                                ),
                            ),
                            (
                                "ل",
                                _t(
                                    "Края передней части языка и десна передних зубов",
                                    "The front edges of the tongue and the gum of the front teeth",
                                    "أدنى حافتي اللسان إلى منتهى طرفه مع لثة الأسنان",
                                    "Dilin ön kenarları ve ön dişlerin dişetleri",
                                ),
                            ),
                            (
                                "ن",
                                _t(
                                    "Кончик языка и десна над верхними передними зубами",
                                    "The tip of the tongue and the gum above the upper front teeth",
                                    "طرف اللسان مع لثة الثنايا العليا",
                                    "Dilin ucu ve üst ön dişlerin dişeti",
                                ),
                            ),
                            (
                                "ر",
                                _t(
                                    "Кончик языка, чуть ближе к спинке, и десна",
                                    "The tip of the tongue, nearer its back, and the gum",
                                    "طرف اللسان مع ظهره قليلًا ولثة الثنايا العليا",
                                    "Dilin ucu, biraz sırtına yakın, ve dişeti",
                                ),
                            ),
                            (
                                "ط د ت",
                                _t(
                                    "Кончик языка и основание верхних передних зубов",
                                    "The tip of the tongue and the roots of the upper front teeth",
                                    "طرف اللسان مع أصول الثنايا العليا",
                                    "Dilin ucu ve üst ön dişlerin dipleri",
                                ),
                            ),
                            (
                                "ص س ز",
                                _t(
                                    "Кончик языка у передних зубов, со свистом",
                                    "The tip of the tongue at the front teeth, with a whistle",
                                    "طرف اللسان مع ما فوق الثنايا السفلى، وفيها صفير",
                                    "Dilin ucu ön dişlerin yanında, ıslıklı",
                                ),
                            ),
                            (
                                "ظ ذ ث",
                                _t(
                                    "Кончик языка и края верхних передних зубов: язык чуть виден",
                                    "The tip of the tongue and the edges of the upper front teeth: the tongue shows a little",
                                    "طرف اللسان مع أطراف الثنايا العليا",
                                    "Dilin ucu ve üst ön dişlerin uçları: dil biraz görünür",
                                ),
                            ),
                        ),
                    ),
                    Group(
                        _t("Губы", "Lips", "الشفتان", "Dudaklar"),
                        (
                            (
                                "ف",
                                _t(
                                    "Нижняя губа и края верхних передних зубов",
                                    "The lower lip and the edges of the upper front teeth",
                                    "باطن الشفة السفلى مع أطراف الثنايا العليا",
                                    "Alt dudağın içi ve üst ön dişlerin uçları",
                                ),
                            ),
                            (
                                "ب م و",
                                _t(
                                    "Обе губы: для ب и م смыкаются, для و округляются",
                                    "Both lips: closed for ب and م, rounded for و",
                                    "الشفتان: تنطبقان في الباء والميم، وتنضمّان في الواو",
                                    "İki dudak: ب ve م için kapanır, و için yuvarlanır",
                                ),
                            ),
                        ),
                    ),
                    Group(
                        _t("Нос", "Nose", "الخيشوم", "Burun"),
                        (
                            (
                                "نّ مّ",
                                _t(
                                    "Носовая полость: гунна",
                                    "The nasal passage: ghunnah",
                                    "الخيشوم: مخرج الغنة",
                                    "Genizden: gunne",
                                ),
                            ),
                        ),
                    ),
                ),
            ),
            Table(
                title=_t("Похожие буквы", "Similar letters", "حروف متشابهة", "Benzer harfler"),
                columns=(
                    _col("Буквы", "Letters", "الحروف", "Harfler", arabic=True),
                    _col("Чем отличаются", "How they differ", "الفرق بينها", "Farkları"),
                ),
                groups=(
                    Group(
                        None,
                        (
                            (
                                "ء ع",
                                _t(
                                    "ء — короткий толчок в глубине горла; ع — напряжённый звук из середины горла",
                                    "ء is a short catch deep in the throat; ع is a tense sound from the middle of the throat",
                                    "ء انقطاع قصير في أقصى الحلق، وع صوت من وسط الحلق",
                                    "ء boğazın dibinde kısa bir kesilme; ع boğazın ortasından gergin bir ses",
                                ),
                            ),
                            (
                                "ه ح خ",
                                _t(
                                    "ه — лёгкий выдох; ح — сухой шёпот из сжатой середины горла; خ — хрип у верха горла",
                                    "ه is a light breath; ح a dry whisper from a tightened middle of the throat; خ a rasp at the top of the throat",
                                    "ه نفَس خفيف، وح صوت أجشّ من وسط الحلق، وخ من أدناه فيه خشونة",
                                    "ه hafif bir nefes; ح boğazın sıkılmış ortasından kuru bir fısıltı; خ boğazın üstünde hırıltı",
                                ),
                            ),
                            (
                                "خ غ",
                                _t(
                                    "Одно место; خ — глухой, غ — звонкий",
                                    "The same place; خ is voiceless, غ is voiced",
                                    "مخرج واحد، والخاء مهموسة والغين مجهورة",
                                    "Aynı yer; خ sessiz, غ sesli",
                                ),
                            ),
                            (
                                "ك ق",
                                _t(
                                    "ك — как «к»; ق — глубже, из корня языка, твёрдый",
                                    "ك is like «k»; ق is deeper, from the root of the tongue, and heavy",
                                    "الكاف مرققة، والقاف أعمق منها مخرجًا ومفخمة",
                                    "ك «k» gibidir; ق daha derinden, dilin kökünden ve kalın",
                                ),
                            ),
                            (
                                "ت ط",
                                _t(
                                    "ت — мягкое «т»; ط — твёрдое, язык прижат к нёбу",
                                    "ت is a light «t»; ط is heavy, the tongue raised to the palate",
                                    "التاء مرققة، والطاء مفخمة يرتفع فيها اللسان إلى الحنك",
                                    "ت ince «t»; ط kalın, dil damağa kalkar",
                                ),
                            ),
                            (
                                "د ض",
                                _t(
                                    "د — мягкое «д»; ض — твёрдое, от бокового края языка",
                                    "د is a light «d»; ض is heavy, from the side of the tongue",
                                    "الدال مرققة من طرف اللسان، والضاد مفخمة من حافته",
                                    "د ince «d»; ض kalın, dilin yan kenarından",
                                ),
                            ),
                            (
                                "س ص",
                                _t(
                                    "س — мягкое «с»; ص — твёрдое «с»",
                                    "س is a light «s»; ص is a heavy «s»",
                                    "السين مرققة، والصاد مفخمة",
                                    "س ince «s»; ص kalın «s»",
                                ),
                            ),
                            (
                                "ث س",
                                _t(
                                    "ث — кончик языка у краёв зубов, как англ. th в think; س — язык за зубами, со свистом",
                                    "ث has the tongue tip at the teeth edges, as th in think; س has it behind the teeth, with a whistle",
                                    "الثاء من أطراف الثنايا، والسين من فوق الثنايا السفلى بصفير",
                                    "ث dil ucu dişlerin uçlarında, İngilizce think'teki th gibi; س dil dişlerin arkasında, ıslıklı",
                                ),
                            ),
                            (
                                "ذ ز ظ",
                                _t(
                                    "ذ — звонкий межзубный, как англ. th в this; ز — «з»; ظ — твёрдый межзубный",
                                    "ذ is a voiced th as in this; ز is «z»; ظ is a heavy th",
                                    "الذال من أطراف الثنايا مرققة، والزاي بصفير، والظاء من أطراف الثنايا مفخمة",
                                    "ذ sesli peltek ses, İngilizce this'teki th gibi; ز «z»; ظ kalın peltek ses",
                                ),
                            ),
                        ),
                    ),
                ),
            ),
        ),
    ),
    Lesson(
        slug="short-vowels",
        minutes=5,
        title=_t(
            "Огласовки: фатха, кясра, дамма",
            "Vowel signs: fatha, kasra, damma",
            "الحركات: الفتحة والكسرة والضمة",
            "Harekeler: üstün, esre, ötre",
        ),
        summary=_t(
            "Три коротких гласных и их значки над буквой и под ней.",
            "The three short vowels and their signs above and below the letter.",
            "الحركات القصيرة الثلاث وعلاماتها فوق الحرف وتحته.",
            "Üç kısa ünlü ve harfin üstündeki ve altındaki işaretleri.",
        ),
        explanation=_t(
            "Короткие гласные пишутся значками — огласовками (حركات):\n"
            "- **фатха** ـَ — чёрточка над буквой, звук «а»: بَ;\n"
            "- **кясра** ـِ — чёрточка под буквой, звук «и»: بِ;\n"
            "- **дамма** ـُ — маленький вав над буквой, звук «у»: بُ.\n\n"
            "Каждая огласовка короткая: одна харака, то есть время одного короткого гласного. Её не тянут.\n\n"
            "! После твёрдых букв (خ ص ض غ ط ق ظ) фатха звучит глубже, ближе к «о»: قَ, طَ. После остальных — чистое «а», не «э».",
            "Short vowels are written as signs — the harakat (حركات):\n"
            "- **fatha** ـَ — a stroke above the letter, the sound «a»: بَ;\n"
            "- **kasra** ـِ — a stroke below the letter, the sound «i»: بِ;\n"
            "- **damma** ـُ — a small waw above the letter, the sound «u»: بُ.\n\n"
            "Each sign is short: one haraka, the time of one short vowel. It is not held.\n\n"
            "! After the heavy letters (خ ص ض غ ط ق ظ) the fatha sounds deeper, close to «o»: قَ, طَ. After the others it is a clear «a», not «e».",
            "تُكتب الحركات القصيرة علاماتٍ على الحروف:\n"
            "- **الفتحة** ـَ خط فوق الحرف: بَ؛\n"
            "- **الكسرة** ـِ خط تحت الحرف: بِ؛\n"
            "- **الضمة** ـُ واو صغيرة فوق الحرف: بُ.\n\n"
            "وكل حركة قصيرة مقدارها زمن حركة واحدة، فلا تُمدّ.\n\n"
            "! تُفخَّم الفتحة بعد حروف الاستعلاء (خ ص ض غ ط ق ظ): قَ، طَ، وتُرقَّق بعد غيرها دون إمالة.",
            "Kısa ünlüler işaretlerle yazılır — harekeler (حركات):\n"
            "- **üstün** ـَ — harfin üstünde bir çizgi, «a/e» sesi: بَ;\n"
            "- **esre** ـِ — harfin altında bir çizgi, «i» sesi: بِ;\n"
            "- **ötre** ـُ — harfin üstünde küçük bir vav, «u» sesi: بُ.\n\n"
            "Her hareke kısadır: bir hareke, yani bir kısa ünlünün süresi. Uzatılmaz.\n\n"
            "! Kalın harflerden (خ ص ض غ ط ق ظ) sonra üstün daha derin, «a» gibi okunur: قَ, طَ. Diğerlerinden sonra ince okunur.",
        ),
        how=_t(
            "- Читайте слоги из таблицы по строкам, не растягивая: каждый гласный — один короткий счёт.\n"
            "- Затем прочитайте слова по слогам и слитно.\n"
            "- Возьмите короткую суру и читайте в ней только огласовки первых букв слов.",
            "- Read the syllables in the table row by row without stretching them: each vowel is one short count.\n"
            "- Then read the words syllable by syllable and then smoothly.\n"
            "- Take a short surah and name only the vowel on the first letter of each word.",
            "- اقرأ مقاطع الجدول سطرًا سطرًا دون مدّ، كل حركة بمقدار حركة واحدة.\n"
            "- ثم اقرأ الكلمات مقطعًا مقطعًا، ثم متصلة.\n"
            "- خذ سورة قصيرة وسمِّ حركة أول حرف من كل كلمة فيها.",
            "- Tablodaki heceleri satır satır, uzatmadan okuyun: her ünlü kısa bir vuruştur.\n"
            "- Sonra kelimeleri önce hece hece, sonra bitişik okuyun.\n"
            "- Kısa bir sure alın ve her kelimenin ilk harfinin harekesini söyleyin.",
        ),
        sources=_lines(SOURCE_NURANIYYA),
        tables=(
            Table(
                title=None,
                columns=(
                    _col("Знак", "Sign", "العلامة", "İşaret", arabic=True),
                    _col("Название", "Name", "الاسم", "Adı"),
                    _col("Звук", "Sound", "الصوت", "Ses"),
                    _col("Слоги", "Syllables", "أمثلة", "Heceler", arabic=True),
                ),
                groups=(
                    Group(
                        None,
                        (
                            (
                                "ـَ",
                                _t("Фатха", "Fatha", "فتحة", "Üstün"),
                                _t("а", "a", "فتح", "a / e"),
                                "بَ تَ قَ",
                            ),
                            (
                                "ـِ",
                                _t("Кясра", "Kasra", "كسرة", "Esre"),
                                _t("и", "i", "كسر", "i"),
                                "بِ تِ قِ",
                            ),
                            (
                                "ـُ",
                                _t("Дамма", "Damma", "ضمة", "Ötre"),
                                _t("у", "u", "ضم", "u"),
                                "بُ تُ قُ",
                            ),
                        ),
                    ),
                ),
            ),
            Table(
                title=_t("Прочитайте", "Read", "اقرأ", "Okuyun"),
                columns=(
                    _col("Слово", "Word", "الكلمة", "Kelime", arabic=True),
                    _col("По слогам", "Syllable by syllable", "مقطعًا مقطعًا", "Hece hece"),
                ),
                groups=(
                    Group(
                        None,
                        (
                            ("كَتَبَ", _t("ка-та-ба", "ka-ta-ba", "كَ تَ بَ", "ke-te-be")),
                            ("سَمِعَ", _t("са-ми-‘а", "sa-mi-ʿa", "سَ مِ عَ", "se-mi-a")),
                            ("حَسُنَ", _t("ха-су-на", "ḥa-su-na", "حَ سُ نَ", "ha-su-ne")),
                        ),
                    ),
                ),
            ),
        ),
    ),
    Lesson(
        slug="sukun-tanwin",
        minutes=6,
        title=_t(
            "Сукун, шадда и танвин",
            "Sukoon, shaddah and tanween",
            "السكون والشدة والتنوين",
            "Cezm, şedde ve tenvin",
        ),
        summary=_t(
            "Буква без гласного, удвоенная буква и окончание «-ан, -ин, -ун».",
            "A letter with no vowel, a doubled letter and the endings «-an, -in, -un».",
            "حرف بلا حركة، وحرف مضعّف، ونون التنوين في آخر الكلمة.",
            "Harekesiz harf, iki kez okunan harf ve «-en, -in, -un» sonları.",
        ),
        explanation=_t(
            "**Сукун** ـْ — маленький кружок над буквой: гласного после неё нет, буква закрывает слог: مِنْ «мин», قُلْ «куль». "
            "В Мусхафе сукун похож на маленькую голову буквы ح: ۡ.\n\n"
            "**Шадда** ـّ — буква читается дважды: первая с сукуном, вторая со своей огласовкой: رَبِّ «раб-би».\n\n"
            "**Танвин** — удвоенная огласовка в конце слова. Пишется двумя значками, а читается как огласовка и «н»:\n"
            "- ـً «-ан»: كِتَابًا;\n"
            "- ـٍ «-ин»: كِتَابٍ;\n"
            "- ـٌ «-ун»: كِتَابٌ.\n\n"
            "Танвин фатха обычно пишется с алифом после буквы (كِتَابًا), но при слитном чтении этот алиф не читается.\n\n"
            "! При остановке на слове танвин не читается: на ـٌ и ـٍ останавливаются на сукуне, а ـً превращается в долгое «а» на 2 счёта: كِتَابًا → «китаба». На ة при остановке читают «х» с сукуном.\n\n"
            "В Мусхафе знаки танвина стоят то ровно друг над другом, то сдвинуты «лесенкой». Это подсказка к правилам нуна — о них глава «Нун с сукуном и танвин».",
            "**Sukoon** ـْ is a small circle above the letter: no vowel follows, and the letter closes the syllable: مِنْ «min», قُلْ «qul». "
            "In the Mushaf the sukoon looks like the small head of ح: ۡ.\n\n"
            "**Shaddah** ـّ means the letter is read twice: first with sukoon, then with its vowel: رَبِّ «rab-bi».\n\n"
            "**Tanween** is a doubled vowel sign at the end of a word. It is written as two signs and read as the vowel plus «n»:\n"
            "- ـً «-an»: كِتَابًا;\n"
            "- ـٍ «-in»: كِتَابٍ;\n"
            "- ـٌ «-un»: كِتَابٌ.\n\n"
            "A fatha tanween is usually written with an alif after the letter (كِتَابًا), but in continuous reading that alif is not read.\n\n"
            "! When you stop on a word, the tanween is not read: on ـٌ and ـٍ you stop with sukoon, and ـً becomes a long «a» of 2 counts: كِتَابًا → «kitaba». On ة you stop with «h» and sukoon.\n\n"
            "In the Mushaf the tanween signs sit either straight above each other or shifted like steps. That is a hint for the noon rules — see the chapter «Noon with sukun and tanween».",
            "**السكون** ـْ دائرة صغيرة فوق الحرف، ومعناه أن الحرف بلا حركة يُغلق المقطع: مِنْ، قُلْ. "
            "ويُرسم في المصحف كرأس حاء صغيرة: ۡ.\n\n"
            "**الشدة** ـّ حرفان أولهما ساكن والثاني متحرك: رَبِّ.\n\n"
            "**التنوين** نون ساكنة زائدة في آخر الاسم تُلفظ ولا تُكتب، وعلامته تكرار الحركة:\n"
            "- ـً تنوين الفتح: كِتَابًا؛\n"
            "- ـٍ تنوين الكسر: كِتَابٍ؛\n"
            "- ـٌ تنوين الضم: كِتَابٌ.\n\n"
            "ويُكتب تنوين الفتح غالبًا بألف بعد الحرف (كِتَابًا)، ولا تُلفظ هذه الألف في الوصل.\n\n"
            "! عند الوقف يُحذف التنوين: يُوقف على المضموم والمكسور بالسكون، ويُبدل تنوين الفتح ألفًا تُمدّ حركتين: كِتَابًا ← كِتَابَا. ويُوقف على التاء المربوطة ة هاءً ساكنة.\n\n"
            "وتُرسم علامتا التنوين في المصحف متراكبتين أو متتابعتين، وفي ذلك إشارة إلى أحكام النون، وهي في باب «أحكام النون الساكنة والتنوين».",
            "**Cezm (sükûn)** ـْ harfin üstünde küçük bir halkadır: ardından ünlü gelmez, harf heceyi kapatır: مِنْ «min», قُلْ «kul». "
            "Mushaf'ta cezm, küçük bir ح başına benzer: ۡ.\n\n"
            "**Şedde** ـّ harfin iki kez okunduğunu gösterir: önce sükûnla, sonra kendi harekesiyle: رَبِّ «rab-bi».\n\n"
            "**Tenvin**, kelime sonunda iki kez yazılan harekedir. İki işaretle yazılır, hareke ve «n» olarak okunur:\n"
            "- ـً «-en/-an»: كِتَابًا;\n"
            "- ـٍ «-in»: كِتَابٍ;\n"
            "- ـٌ «-un»: كِتَابٌ.\n\n"
            "İki üstün çoğunlukla harften sonra bir elifle yazılır (كِتَابًا), ama vasıl hâlinde bu elif okunmaz.\n\n"
            "! Kelimede durunca tenvin okunmaz: ـٌ ve ـٍ üzerinde sükûnla durulur, ـً ise 2 hareke uzun «a» olur: كِتَابًا → «kitâbâ». ة üzerinde sâkin «h» ile durulur.\n\n"
            "Mushaf'ta tenvin işaretleri ya tam üst üste ya da merdiven gibi kaydırılmış durur. Bu, nûn kurallarına bir ipucudur — «Sakin nûn ve tenvin» bölümüne bakın.",
        ),
        how=_t(
            "- Читайте пары: بَ — بَبْ, затем بًا — بٍ — بٌ.\n"
            "- Слова с шаддой читайте медленно, задерживаясь на удвоенной букве: رَبِّ, كَلَّا.\n"
            "- Прочитайте كِتَابًا, كِتَابٍ, كِتَابٌ слитно, а затем — с остановкой на каждом.",
            "- Read the pairs: بَ — بَبْ, then بًا — بٍ — بٌ.\n"
            "- Read words with shaddah slowly, resting on the doubled letter: رَبِّ, كَلَّا.\n"
            "- Read كِتَابًا, كِتَابٍ, كِتَابٌ joined to what follows, then stopping on each.",
            "- اقرأ الأزواج: بَ — بَبْ، ثم بًا — بٍ — بٌ.\n"
            "- اقرأ الكلمات المشددة بتأنٍّ مع إظهار التضعيف: رَبِّ، كَلَّا.\n"
            "- اقرأ كِتَابًا، كِتَابٍ، كِتَابٌ وصلًا، ثم بالوقف على كل منها.",
            "- Çiftleri okuyun: بَ — بَبْ, sonra بًا — بٍ — بٌ.\n"
            "- Şeddeli kelimeleri, iki kez okunan harfte durarak yavaşça okuyun: رَبِّ, كَلَّا.\n"
            "- كِتَابًا, كِتَابٍ, كِتَابٌ kelimelerini önce vasılla, sonra her birinde durarak okuyun.",
        ),
        sources=_lines(SOURCE_NURANIYYA),
        tables=(
            Table(
                title=None,
                columns=(
                    _col("Знак", "Sign", "العلامة", "İşaret", arabic=True),
                    _col("Название", "Name", "الاسم", "Adı"),
                    _col("Как читается", "How it is read", "كيف تُقرأ", "Nasıl okunur"),
                    _col("Пример", "Example", "مثال", "Örnek", arabic=True),
                ),
                groups=(
                    Group(
                        None,
                        (
                            (
                                "ـْ",
                                _t("Сукун", "Sukoon", "سكون", "Cezm"),
                                _t("гласного нет", "no vowel", "لا حركة", "ünlü yok"),
                                "مِنْ",
                            ),
                            (
                                "ـّ",
                                _t("Шадда", "Shaddah", "شدة", "Şedde"),
                                _t("буква дважды", "the letter twice", "حرفان", "harf iki kez"),
                                "رَبِّ",
                            ),
                            (
                                "ـً",
                                _t("Танвин фатха", "Fatha tanween", "تنوين الفتح", "İki üstün"),
                                _t("«-ан»", "«-an»", "ـَنْ", "«-en/-an»"),
                                "كِتَابًا",
                            ),
                            (
                                "ـٍ",
                                _t("Танвин кясра", "Kasra tanween", "تنوين الكسر", "İki esre"),
                                _t("«-ин»", "«-in»", "ـِنْ", "«-in»"),
                                "كِتَابٍ",
                            ),
                            (
                                "ـٌ",
                                _t("Танвин дамма", "Damma tanween", "تنوين الضم", "İki ötre"),
                                _t("«-ун»", "«-un»", "ـُنْ", "«-un»"),
                                "كِتَابٌ",
                            ),
                        ),
                    ),
                ),
            ),
        ),
    ),
    Lesson(
        slug="long-vowels",
        minutes=5,
        title=_t("Долгие гласные", "Long vowels", "حروف المد", "Uzun ünlüler"),
        summary=_t(
            "Три буквы, которые тянут гласный на 2 счёта, и почему длина важна.",
            "The three letters that hold a vowel for 2 counts, and why length matters.",
            "حروف المد الثلاثة التي تمدّ الصوت حركتين، ولماذا يهمّ طول الصوت.",
            "Ünlüyü 2 hareke uzatan üç harf ve uzunluğun neden önemli olduğu.",
        ),
        explanation=_t(
            "Долгий гласный длится **2 счёта** — вдвое дольше короткого. Его дают три буквы мадда:\n"
            "- ا после фатхи: بَا «ба-а»;\n"
            "- و с сукуном после даммы: بُو «бу-у»;\n"
            "- ي с сукуном после кясры: بِي «би-и».\n\n"
            "Ту же роль играют малые знаки: маленький алиф над буквой ـٰ (ٱلرَّحْمَٰنِ), маленькие вав ۥ и йа ۦ (لَهُۥ, بِهِۦ).\n\n"
            "! Короткий и долгий гласный дают разные слова: قَتَلَ — «убил», قَاتَلَ — «сражался». Не укорачивайте долгие и не тяните короткие.\n\n"
            "Если перед و или ي с сукуном стоит фатха, это не мадд, а мягкий звук «лин»: خَوْف «хауф», بَيْت «байт». В обычном чтении он не тянется.\n\n"
            "Когда после буквы мадда идёт хамза или сукун, гласный тянут дольше — это глава «Мадды».",
            "A long vowel lasts **2 counts** — twice as long as a short one. Three madd letters give it:\n"
            "- ا after a fatha: بَا «baa»;\n"
            "- و with sukoon after a damma: بُو «buu»;\n"
            "- ي with sukoon after a kasra: بِي «bii».\n\n"
            "Small signs do the same: the small alif above a letter ـٰ (ٱلرَّحْمَٰنِ), the small waw ۥ and ya ۦ (لَهُۥ, بِهِۦ).\n\n"
            "! A short and a long vowel make different words: قَتَلَ «he killed», قَاتَلَ «he fought». Do not shorten the long ones or stretch the short ones.\n\n"
            "If a waw or ya with sukoon comes after a fatha, it is not a madd but a soft «leen» sound: خَوْف «khawf», بَيْت «bayt». In ordinary reading it is not held.\n\n"
            "When a hamza or a sukoon comes after a madd letter, the vowel is held longer — see the chapter «Madd».",
            "يُمدّ الصوت في حروف المد **حركتين**، أي ضعف الحركة القصيرة، وحروف المد ثلاثة:\n"
            "- الألف بعد فتح: بَا؛\n"
            "- الواو الساكنة بعد ضم: بُو؛\n"
            "- الياء الساكنة بعد كسر: بِي.\n\n"
            "ويقوم مقامها الألف الصغيرة ـٰ (ٱلرَّحْمَٰنِ)، والواو والياء الصغيرتان ۥ ۦ (لَهُۥ، بِهِۦ).\n\n"
            "! الحركة القصيرة والمد يفرّقان بين الكلمات: قَتَلَ غير قَاتَلَ؛ فلا تقصُر الممدود ولا تمدّ المقصور.\n\n"
            "فإن سكنت الواو أو الياء بعد فتح فهما حرفا لين لا مدّ: خَوْف، بَيْت، ولا يُمدّان في الوصل.\n\n"
            "وإذا جاء بعد حرف المد همز أو سكون زاد المد، وهذا في باب «المدود».",
            "Uzun ünlü **2 hareke** sürer — kısa ünlünün iki katı. Onu üç medd harfi verir:\n"
            "- üstünden sonra ا: بَا «bâ»;\n"
            "- ötreden sonra sakin و: بُو «bû»;\n"
            "- esreden sonra sakin ي: بِي «bî».\n\n"
            "Küçük işaretler de aynı görevi görür: harfin üstündeki küçük elif ـٰ (ٱلرَّحْمَٰنِ), küçük vav ۥ ve ye ۦ (لَهُۥ, بِهِۦ).\n\n"
            "! Kısa ve uzun ünlü farklı kelimeler yapar: قَتَلَ «öldürdü», قَاتَلَ «savaştı». Uzunları kısaltmayın, kısaları uzatmayın.\n\n"
            "Üstünden sonra sakin و veya ي gelirse bu medd değil, yumuşak «lîn» sesidir: خَوْف «havf», بَيْت «beyt». Normal okumada uzatılmaz.\n\n"
            "Medd harfinden sonra hemze veya sükûn gelince ünlü daha uzun tutulur — «Medler» bölümüne bakın.",
        ),
        how=_t(
            "- Загибайте пальцы в спокойном темпе: короткий гласный — один счёт, долгий — два.\n"
            "- Читайте пары из таблицы «Сравните»: меняется только длина, а с ней и слово.\n"
            "- В суре аль-Фатиха найдите все долгие гласные.",
            "- Fold your fingers at a calm pace: a short vowel is one count, a long one two.\n"
            "- Read the pairs in the «Compare» table: only the length changes, and the word with it.\n"
            "- Find every long vowel in Surah al-Fatihah.",
            "- اقبض أصابعك بتأنٍّ: الحركة القصيرة بإصبع، والمد بإصبعين.\n"
            "- اقرأ أزواج جدول «قارن»: لا يتغير إلا الطول، ويتغير معه المعنى.\n"
            "- استخرج حروف المد كلها من سورة الفاتحة.",
            "- Sakin bir tempoda parmak bükün: kısa ünlü bir vuruş, uzun ünlü iki.\n"
            "- «Karşılaştırın» tablosundaki çiftleri okuyun: yalnızca uzunluk değişir, onunla da kelime.\n"
            "- Fâtiha suresindeki bütün uzun ünlüleri bulun.",
        ),
        sources=_lines(SOURCE_NURANIYYA, SOURCE_JAZARI),
        tables=(
            Table(
                title=None,
                columns=(
                    _col("Буква", "Letter", "الحرف", "Harf", arabic=True),
                    _col("Перед ней", "Before it", "قبله", "Önünde"),
                    _col("Пример", "Example", "مثال", "Örnek", arabic=True),
                    _col("Звук", "Sound", "النطق", "Ses"),
                ),
                groups=(
                    Group(
                        None,
                        (
                            (
                                "ا",
                                _t("фатха", "fatha", "فتحة", "üstün"),
                                "بَا",
                                _t("ба-а", "baa", "حركتان", "bâ"),
                            ),
                            (
                                "و",
                                _t("дамма", "damma", "ضمة", "ötre"),
                                "بُو",
                                _t("бу-у", "buu", "حركتان", "bû"),
                            ),
                            (
                                "ي",
                                _t("кясра", "kasra", "كسرة", "esre"),
                                "بِي",
                                _t("би-и", "bii", "حركتان", "bî"),
                            ),
                        ),
                    ),
                ),
            ),
            Table(
                title=_t("Сравните", "Compare", "قارن", "Karşılaştırın"),
                columns=(
                    _col("Коротко", "Short", "قصير", "Kısa", arabic=True),
                    _col("Долго", "Long", "ممدود", "Uzun", arabic=True),
                ),
                groups=(
                    Group(
                        None,
                        (
                            ("بَ", "بَا"),
                            ("بُ", "بُو"),
                            ("بِ", "بِي"),
                            ("قَتَلَ", "قَاتَلَ"),
                        ),
                    ),
                ),
            ),
        ),
    ),
)

LESSONS_BY_SLUG = {lesson.slug: lesson for lesson in LESSONS}


def _cell(value: str | Texts, language: str) -> str:
    return value if isinstance(value, str) else value[language]


def _table(table: Table, language: str) -> dict[str, Any]:
    return {
        "title": table.title[language] if table.title else "",
        "columns": [
            {"label": column.label[language], "arabic": column.arabic} for column in table.columns
        ],
        "groups": [
            {
                "title": group.title[language] if group.title else "",
                "rows": [[_cell(cell, language) for cell in row] for row in group.rows],
            }
            for group in table.groups
        ],
    }


def basics_lesson(lesson: Lesson, language: str) -> dict[str, Any]:
    """One lesson of the chapter in the shape of the course document's lessons."""
    return {
        "slug": lesson.slug,
        "section": SECTION,
        "kind": KIND,
        "target": "",
        "minutes": lesson.minutes,
        "title": lesson.title[language],
        "summary": lesson.summary[language],
        "explanation": plain_markup(lesson.explanation[language]),
        "how": plain_markup(lesson.how[language]),
        "explanation_blocks": parse_notes(lesson.explanation[language]),
        "how_blocks": parse_notes(lesson.how[language]),
        "letters": "",
        "media": [],
        "sources": [line for line in lesson.sources[language].splitlines() if line.strip()],
        "tables": [_table(table, language) for table in lesson.tables],
    }


def basics_section(language: str) -> dict[str, Any]:
    return {
        "slug": SECTION,
        "title": SECTION_TITLE[language],
        "lessons": [lesson.slug for lesson in LESSONS],
        "color": COLOR,
        "glyph": GLYPH,
        "summary": SECTION_SUMMARY[language],
    }


def with_basics(document: Mapping[str, Any]) -> dict[str, Any]:
    """The document with «Alphabet and sounds» as its first chapter.

    A course version that already has a section or lesson with one of these
    slugs keeps its own, and the chapter is not added.
    """
    result = copy.deepcopy(dict(document))
    language = str(result.get("course", {}).get("language", ""))
    sections: Sequence[Mapping[str, Any]] = result.get("sections", [])
    lessons: Sequence[Mapping[str, Any]] = result.get("lessons", [])
    taken = {section.get("slug") for section in sections} | {
        lesson.get("slug") for lesson in lessons
    }
    if language not in LANGUAGES or taken & {SECTION, *LESSONS_BY_SLUG}:
        return result
    result["sections"] = [basics_section(language), *sections]
    result["lessons"] = [basics_lesson(lesson, language) for lesson in LESSONS] + list(lessons)
    return result
