# ruff: noqa: RUF001
"""The tajweed course for beginners: chapters and plain lesson texts.

The course document is compiled at publication; this is added to it when it is
served, so the look of the course changes without a new course version
(docs/tajweed/course.md, «Главы и простые тексты»).

A lesson whose target is a rule of the coloured Mushaf takes its plain name,
its «what to do» line, its family and its counts from `simple.py`: the course
and the Mushaf cards say the same thing in the same words. Only what the
Mushaf cards do not have is written here: chapters, «when» and «what to listen
for» of every lesson, and the three «clear reading» lessons, which have no
colour in the Mushaf.
"""

from __future__ import annotations

import copy
from collections.abc import Mapping
from dataclasses import dataclass
from typing import Any

from quran_backend.modules.tajweed.course_markers import DERIVED_TARGETS
from quran_backend.modules.tajweed.simple import (
    FAMILIES_BY_CODE,
    RULE_COUNTS,
    RULE_FAMILY,
    SIMPLE_TEXTS,
)

Texts = dict[str, str]

# What the reader does in the lessons the Mushaf does not colour: reads the
# letter as written. The colour is the one these targets already have in the
# course, and no letter of the Mushaf has it.
CLEAR_FAMILY = "clear"
CLEAR_COLOR = "#7B5EA7"


def _family_color(code: str) -> str:
    return CLEAR_COLOR if code == CLEAR_FAMILY else FAMILIES_BY_CODE[code].color


@dataclass(frozen=True, slots=True)
class Chapter:
    """How a section of the course looks on its home.

    `family` is what the reader does in most of its lessons, and gives the
    colour: a chapter is never tinted with a colour that means something else
    in the Mushaf. `glyph` is its icon: the letter or sign the chapter is about.
    """

    family: str
    glyph: str
    summary: Texts


CHAPTERS: dict[str, Chapter] = {
    "noon-sakinah": Chapter(
        family="nasal",
        glyph="نْ",
        summary={
            "ru": "Как звучит «н» перед разными буквами",
            "en": "How «n» sounds before different letters",
            "tr": "«N» sesi farklı harflerden önce nasıl okunur",
            "ar": "كيف تُنطق النون الساكنة والتنوين قبل الحروف",
        },
    ),
    "meem-sakinah": Chapter(
        family="nasal",
        glyph="مْ",
        summary={
            "ru": "Как звучит «м» перед разными буквами",
            "en": "How «m» sounds before different letters",
            "tr": "«M» sesi farklı harflerden önce nasıl okunur",
            "ar": "كيف تُنطق الميم الساكنة قبل الحروف",
        },
    ),
    "ghunnah": Chapter(
        family="nasal",
        glyph="نّ",
        summary={
            "ru": "Удвоенные нун и мим: звук через нос",
            "en": "Doubled noon and meem: the sound goes through the nose",
            "tr": "Şeddeli nûn ve mîm: ses genizden gelir",
            "ar": "النون والميم المشدّدتان: صوت من الأنف",
        },
    ),
    "qalqalah": Chapter(
        family="qalqalah",
        glyph="قْ",
        summary={
            "ru": "Пять букв, которые читаются с отскоком",
            "en": "Five letters that are read with a bounce",
            "tr": "Yankıyla okunan beş harf",
            "ar": "خمسة أحرف تُقرأ بنبرة",
        },
    ),
    "madd": Chapter(
        family="madd",
        glyph="آ",
        summary={
            "ru": "Когда и на сколько тянуть гласный",
            "en": "When to hold a vowel, and for how long",
            "tr": "Ünlü ne zaman ve ne kadar uzatılır",
            "ar": "متى يُمدّ الصوت وكم يُمدّ",
        },
    ),
    "similar-letters": Chapter(
        family="silent",
        glyph="تّ",
        summary={
            "ru": "Когда две соседние буквы читаются как одна",
            "en": "When two neighbouring letters are read as one",
            "tr": "Yan yana iki harf ne zaman tek harf gibi okunur",
            "ar": "متى يُقرأ الحرفان المتجاوران حرفًا واحدًا",
        },
    ),
    "hamzat-wasl": Chapter(
        family="silent",
        glyph="ٱ",
        summary={
            "ru": "Алиф в начале слова: когда читать, а когда нет",
            "en": "The alif at the start of a word: when to read it and when not",
            "tr": "Kelime başındaki elif: ne zaman okunur, ne zaman okunmaz",
            "ar": "الألف في أول الكلمة: متى تُنطق ومتى لا تُنطق",
        },
    ),
    "lam": Chapter(
        family=CLEAR_FAMILY,
        glyph="ال",
        summary={
            "ru": "Когда лям в «аль» читается, а когда нет",
            "en": "When the lam of «al» is read and when it is not",
            "tr": "«El» takısındaki lâm ne zaman okunur, ne zaman okunmaz",
            "ar": "متى تُنطق لام «ال» ومتى لا تُنطق",
        },
    ),
    "silent-letters": Chapter(
        family="silent",
        glyph="ا۟",
        summary={
            "ru": "Буквы, которые пишутся, но не читаются",
            "en": "Letters that are written but not read",
            "tr": "Yazılan ama okunmayan harfler",
            "ar": "حروف تُكتب ولا تُنطق",
        },
    ),
}


@dataclass(frozen=True, slots=True)
class LessonTexts:
    """What a lesson says to a beginner, by its target.

    `name` and `do` are written only where `simple.py` has no rule to take
    them from; a target of the Mushaf never gets a second wording.
    """

    when: Texts
    listen: Texts
    name: Texts | None = None
    do: Texts | None = None


LESSON_TEXTS: dict[str, LessonTexts] = {
    "izhar": LessonTexts(
        name={"ru": "Ясный нун", "en": "Clear noon", "tr": "Açık nûn", "ar": "نون ظاهرة"},
        do={
            "ru": "Произнесите нун ясно и коротко, без звука в нос.",
            "en": "Say the noon clearly and briefly, with no nasal sound.",
            "tr": "Nûnu açık ve kısa okuyun, genizden ses vermeyin.",
            "ar": "انطق النون واضحة قصيرة بلا غنّة.",
        },
        when={
            "ru": "Нун с сукуном или танвин, а сразу за ним — одна из шести горловых букв.",
            "en": "A noon with sukoon or a tanween, followed right away by one of the six "
            "throat letters.",
            "tr": "Sâkin nûn veya tenvin, hemen ardından altı boğaz harfinden biri.",
            "ar": "نون ساكنة أو تنوين، وبعدها مباشرة أحد حروف الحلق الستة.",
        },
        listen={
            "ru": "Нун звучит коротко и чётко, в носу звук не задерживается.",
            "en": "The noon is short and crisp; the sound does not linger in the nose.",
            "tr": "Nûn kısa ve net duyulur; ses genizde kalmaz.",
            "ar": "النون قصيرة واضحة، ولا يبقى الصوت في الأنف.",
        },
    ),
    "idgham_ghunnah": LessonTexts(
        when={
            "ru": "Слово кончается на нун с сукуном или танвин, а следующее начинается "
            "с ي, ن, م или و.",
            "en": "A word ends in a noon with sukoon or a tanween, and the next one begins "
            "with ي, ن, م or و.",
            "tr": "Kelime sâkin nûn veya tenvinle biter, sonraki kelime ي, ن, م veya و ile başlar.",
            "ar": "كلمة تنتهي بنون ساكنة أو تنوين، والتي بعدها تبدأ بـ ي أو ن أو م أو و.",
        },
        listen={
            "ru": "Отдельного «н» не слышно: носовой звук держится на следующей букве.",
            "en": "No separate «n» is heard: the nasal sound is held on the next letter.",
            "tr": "Ayrı bir «n» duyulmaz: genizden ses sonraki harfte tutulur.",
            "ar": "لا تُسمع نون مستقلة: الغنّة تكون على الحرف التالي.",
        },
    ),
    "idgham_wo_ghunnah": LessonTexts(
        when={
            "ru": "Слово кончается на нун с сукуном или танвин, а следующее начинается с ل или ر.",
            "en": "A word ends in a noon with sukoon or a tanween, and the next one begins "
            "with ل or ر.",
            "tr": "Kelime sâkin nûn veya tenvinle biter, sonraki kelime ل veya ر ile başlar.",
            "ar": "كلمة تنتهي بنون ساكنة أو تنوين، والتي بعدها تبدأ بلام أو راء.",
        },
        listen={
            "ru": "Нуна и носового звука нет вовсе: сразу слышна удвоенная ل или ر.",
            "en": "There is no noon and no nasal sound at all: a doubled ل or ر comes at once.",
            "tr": "Nûn da genizden ses de yoktur: hemen şeddeli ل veya ر duyulur.",
            "ar": "لا نون ولا غنّة: تُسمع اللام أو الراء مشدّدة مباشرة.",
        },
    ),
    "iqlab": LessonTexts(
        when={
            "ru": "Нун с сукуном или танвин, а сразу за ним — буква ب.",
            "en": "A noon with sukoon or a tanween, followed right away by ب.",
            "tr": "Sâkin nûn veya tenvin, hemen ardından ب.",
            "ar": "نون ساكنة أو تنوين، وبعدها مباشرة باء.",
        },
        listen={
            "ru": "Вместо «н» слышен мягкий «м» через нос, потом ب.",
            "en": "A soft «m» through the nose is heard instead of «n», then ب.",
            "tr": "«N» yerine genizden yumuşak bir «m» duyulur, sonra ب.",
            "ar": "تُسمع ميم خفيفة من الأنف بدل النون، ثم الباء.",
        },
    ),
    "ikhafa": LessonTexts(
        when={
            "ru": "Нун с сукуном или танвин, а сразу за ним — одна из этих 15 букв.",
            "en": "A noon with sukoon or a tanween, followed right away by one of these "
            "15 letters.",
            "tr": "Sâkin nûn veya tenvin, hemen ardından bu 15 harften biri.",
            "ar": "نون ساكنة أو تنوين، وبعدها مباشرة أحد هذه الحروف الخمسة عشر.",
        },
        listen={
            "ru": "Чистого «н» нет: звук идёт через нос и уже похож на следующую букву.",
            "en": "There is no clear «n»: the sound goes through the nose and already leans "
            "towards the next letter.",
            "tr": "Net bir «n» yoktur: ses genizden gelir ve sonraki harfe yaklaşır.",
            "ar": "لا تُسمع نون صريحة: يخرج الصوت من الأنف قريبًا من الحرف التالي.",
        },
    ),
    "ikhafa_shafawi": LessonTexts(
        when={
            "ru": "Мим с сукуном, а сразу за ним — буква ب.",
            "en": "A meem with sukoon, followed right away by ب.",
            "tr": "Sâkin mîm, hemen ardından ب.",
            "ar": "ميم ساكنة، وبعدها مباشرة باء.",
        },
        listen={
            "ru": "Мим мягкий и тянется через нос, губы не сжаты с силой.",
            "en": "The meem is soft and held through the nose; the lips are not pressed hard.",
            "tr": "Mîm yumuşaktır ve genizden uzar; dudaklar sıkılmaz.",
            "ar": "الميم خفيفة ممتدّة من الأنف، والشفتان غير مضغوطتين.",
        },
    ),
    "idgham_shafawi": LessonTexts(
        when={
            "ru": "Мим с сукуном, а сразу за ним — ещё один мим.",
            "en": "A meem with sukoon, followed right away by another meem.",
            "tr": "Sâkin mîm, hemen ardından bir mîm daha.",
            "ar": "ميم ساكنة، وبعدها مباشرة ميم أخرى.",
        },
        listen={
            "ru": "Слышен один долгий «м» через нос, без паузы между словами.",
            "en": "One long «m» through the nose is heard, with no pause between the words.",
            "tr": "Genizden tek ve uzun bir «m» duyulur; kelimeler arasında durak yoktur.",
            "ar": "تُسمع ميم واحدة طويلة من الأنف، بلا سكت بين الكلمتين.",
        },
    ),
    "izhar_shafawi": LessonTexts(
        name={"ru": "Ясный мим", "en": "Clear meem", "tr": "Açık mîm", "ar": "ميم ظاهرة"},
        do={
            "ru": "Произнесите мим ясно и коротко, без звука в нос.",
            "en": "Say the meem clearly and briefly, with no nasal sound.",
            "tr": "Mîmi açık ve kısa okuyun, genizden ses vermeyin.",
            "ar": "انطق الميم واضحة قصيرة بلا غنّة.",
        },
        when={
            "ru": "Мим с сукуном, а сразу за ним — любая буква, кроме م и ب.",
            "en": "A meem with sukoon, followed right away by any letter except م and ب.",
            "tr": "Sâkin mîm, hemen ardından م ve ب dışında herhangi bir harf.",
            "ar": "ميم ساكنة، وبعدها مباشرة أيّ حرف غير الميم والباء.",
        },
        listen={
            "ru": "Мим короткий: губы сомкнулись и сразу раскрылись.",
            "en": "The meem is short: the lips close and open at once.",
            "tr": "Mîm kısadır: dudaklar kapanır ve hemen açılır.",
            "ar": "الميم قصيرة: تنطبق الشفتان وتنفتحان فورًا.",
        },
    ),
    "ghunnah": LessonTexts(
        when={
            "ru": "Нун или мим со знаком шадды ـّ.",
            "en": "A noon or a meem with a shaddah ـّ.",
            "tr": "Şeddeli ـّ nûn veya mîm.",
            "ar": "نون أو ميم عليها شدّة ـّ.",
        },
        listen={
            "ru": "Звук задерживается в носу на 2 счёта, и только потом идёт гласный.",
            "en": "The sound stays in the nose for 2 counts, and only then comes the vowel.",
            "tr": "Ses 2 hareke genizde kalır, ünlü ancak sonra gelir.",
            "ar": "يبقى الصوت في الأنف حركتين، ثم تأتي الحركة.",
        },
    ),
    "qalaqah": LessonTexts(
        when={
            "ru": "Одна из этих пяти букв с сукуном — в середине слова или при остановке на ней.",
            "en": "One of these five letters with sukoon — inside a word or when you stop on it.",
            "tr": "Bu beş harften biri sâkin olduğunda — kelime içinde veya üzerinde durulduğunda.",
            "ar": "أحد هذه الحروف الخمسة ساكنًا، في وسط الكلمة أو عند الوقف عليه.",
        },
        listen={
            "ru": "После буквы слышно короткое эхо, но это не гласный.",
            "en": "A short echo follows the letter, but it is not a vowel.",
            "tr": "Harften sonra kısa bir yankı duyulur, ama bu bir ünlü değildir.",
            "ar": "تُسمع بعد الحرف نبرة قصيرة، وليست حركة.",
        },
    ),
    "madda_normal": LessonTexts(
        when={
            "ru": "Буква удлинения ا, و или ي, а после неё нет ни хамзы, ни сукуна.",
            "en": "A lengthening letter ا, و or ي, with no hamzah and no sukoon after it.",
            "tr": "Uzatma harfi ا, و veya ي; ardından hemze de sükûn da gelmez.",
            "ar": "حرف مدّ (ا أو و أو ي) ليس بعده همزة ولا سكون.",
        },
        listen={
            "ru": "Гласный вдвое длиннее короткого, не больше.",
            "en": "The vowel is twice as long as a short one, no more.",
            "tr": "Ünlü, kısa ünlünün iki katı kadardır, daha fazla değil.",
            "ar": "الصوت بمقدار حركتين، لا أكثر.",
        },
    ),
    "madd_muttasil": LessonTexts(
        name={
            "ru": "Долгое удлинение в одном слове",
            "en": "Long lengthening inside a word",
            "tr": "Kelime içinde uzun uzatma",
            "ar": "مدّ طويل في كلمة واحدة",
        },
        when={
            "ru": "Буква удлинения, а сразу за ней в том же слове — хамза ء.",
            "en": "A lengthening letter, followed by a hamzah ء in the same word.",
            "tr": "Uzatma harfi, hemen ardından aynı kelimede hemze ء.",
            "ar": "حرف مدّ بعده همزة في الكلمة نفسها.",
        },
        listen={
            "ru": "Гласный тянется заметно дольше обычного, 4–5 счётов, и переходит в хамзу.",
            "en": "The vowel is held clearly longer than usual, 4–5 counts, and then goes "
            "into the hamzah.",
            "tr": "Ünlü normalden belirgin şekilde uzun, 4–5 hareke tutulur ve hemzeye geçer.",
            "ar": "يطول الصوت أربع حركات أو خمسًا ثم تأتي الهمزة.",
        },
    ),
    "madd_munfasil": LessonTexts(
        name={
            "ru": "Долгое удлинение между словами",
            "en": "Long lengthening between words",
            "tr": "İki kelime arasında uzun uzatma",
            "ar": "مدّ طويل بين كلمتين",
        },
        when={
            "ru": "Слово кончается буквой удлинения, а следующее начинается с хамзы.",
            "en": "A word ends in a lengthening letter, and the next one begins with a hamzah.",
            "tr": "Kelime uzatma harfiyle biter, sonraki kelime hemzeyle başlar.",
            "ar": "كلمة تنتهي بحرف مدّ، والتي بعدها تبدأ بهمزة.",
        },
        listen={
            "ru": "Долгий гласный в конце слова тянется 4–5 счётов и без паузы переходит "
            "в хамзу следующего слова.",
            "en": "The long vowel at the end of the word is held for 4–5 counts and goes into "
            "the hamzah of the next word without a pause.",
            "tr": "Kelime sonundaki uzun ünlü 4–5 hareke tutulur ve durmadan sonraki "
            "kelimenin hemzesine geçer.",
            "ar": "يطول الصوت في آخر الكلمة أربع حركات أو خمسًا، ثم تأتي همزة الكلمة "
            "التالية بلا سكت.",
        },
    ),
    "madda_necessary": LessonTexts(
        when={
            "ru": "Буква удлинения, а сразу за ней — буква с шаддой или с постоянным сукуном.",
            "en": "A lengthening letter, followed by a letter with a shaddah or a permanent "
            "sukoon.",
            "tr": "Uzatma harfi, hemen ardından şeddeli veya sürekli sâkin bir harf.",
            "ar": "حرف مدّ بعده حرف مشدّد أو ساكن سكونًا لازمًا.",
        },
        listen={
            "ru": "Самый долгий гласный, 6 счётов: ровный до самой шадды.",
            "en": "The longest vowel, 6 counts: even all the way to the shaddah.",
            "tr": "En uzun ünlü, 6 hareke: şeddeye kadar düzgün.",
            "ar": "أطول مدّ، ستّ حركات: صوت ثابت حتى الحرف المشدّد.",
        },
    ),
    "madda_permissible": LessonTexts(
        when={
            "ru": "Вы останавливаетесь на слове, в котором перед последней буквой стоит "
            "буква удлинения.",
            "en": "You stop on a word that has a lengthening letter before its last letter.",
            "tr": "Son harfinden önce uzatma harfi bulunan bir kelimede durursunuz.",
            "ar": "تقف على كلمة قبل حرفها الأخير حرف مدّ.",
        },
        listen={
            "ru": "В конце аята чтец тянет гласный перед последней буквой.",
            "en": "At the end of the ayah the reciter holds the vowel before the last letter.",
            "tr": "Âyetin sonunda kâri, son harften önceki ünlüyü uzatır.",
            "ar": "في آخر الآية يمدّ القارئ الصوت قبل الحرف الأخير.",
        },
    ),
    "idgham_mutajanisayn": LessonTexts(
        when={
            "ru": "Две буквы с одним местом выхода стоят рядом, и первая — с сукуном.",
            "en": "Two letters from the same place of articulation stand side by side, and "
            "the first has a sukoon.",
            "tr": "Mahreci aynı iki harf yan yana gelir ve ilki sâkindir.",
            "ar": "حرفان من مخرج واحد متجاوران، والأول ساكن.",
        },
        listen={
            "ru": "Первой буквы не слышно — звучит только удвоенная вторая.",
            "en": "The first letter is not heard — only the doubled second one sounds.",
            "tr": "İlk harf duyulmaz — yalnızca şeddeli ikinci harf okunur.",
            "ar": "لا يُسمع الحرف الأول، ويُسمع الثاني مشدّدًا.",
        },
    ),
    "idgham_mutaqaribayn": LessonTexts(
        when={
            "ru": "Две буквы с близкими местами выхода стоят рядом, и первая — с сукуном: "
            "ل перед ر, ق перед ك.",
            "en": "Two letters from close places of articulation stand side by side, and the "
            "first has a sukoon: ل before ر, ق before ك.",
            "tr": "Mahreci yakın iki harf yan yana gelir ve ilki sâkindir: ر'dan önce ل, "
            "ك'den önce ق.",
            "ar": "حرفان متقاربان في المخرج متجاوران، والأول ساكن: اللام قبل الراء، "
            "والقاف قبل الكاف.",
        },
        listen={
            "ru": "Первой буквы не слышно — звучит удвоенная ر или ك.",
            "en": "The first letter is not heard — a doubled ر or ك sounds.",
            "tr": "İlk harf duyulmaz — şeddeli ر veya ك okunur.",
            "ar": "لا يُسمع الحرف الأول، وتُسمع الراء أو الكاف مشدّدة.",
        },
    ),
    "ham_wasl": LessonTexts(
        when={
            "ru": "В начале слова стоит алиф со значком ٱ.",
            "en": "A word begins with an alif that carries the sign ٱ.",
            "tr": "Kelimenin başında ٱ işaretli bir elif bulunur.",
            "ar": "كلمة تبدأ بألف عليها علامة الوصل ٱ.",
        },
        listen={
            "ru": "При слитном чтении алифа не слышно: предыдущее слово сразу переходит "
            "в следующую букву.",
            "en": "In connected reading the alif is not heard: the previous word runs "
            "straight into the next letter.",
            "tr": "Bağlayarak okurken elif duyulmaz: önceki kelime doğrudan sonraki harfe geçer.",
            "ar": "عند الوصل لا تُسمع الألف: تتّصل الكلمة السابقة بالحرف التالي مباشرة.",
        },
    ),
    "laam_qamariyah": LessonTexts(
        name={"ru": "Лям читается", "en": "Lam is read", "tr": "Lâm okunur", "ar": "لام تُنطق"},
        do={
            "ru": "Произнесите лям ясно и коротко, следующую букву не удваивайте.",
            "en": "Say the lam clearly and briefly; do not double the next letter.",
            "tr": "Lâmı açık ve kısa okuyun; sonraki harfi şeddelemeyin.",
            "ar": "انطق اللام واضحة قصيرة، ولا تشدّد الحرف التالي.",
        },
        when={
            "ru": "После ال стоит одна из 14 «лунных» букв; над лямом — знак сукуна.",
            "en": "ال is followed by one of the 14 «moon» letters; the lam carries a sukoon.",
            "tr": "ال'dan sonra 14 «kamerî» harften biri gelir; lâmın üzerinde sükûn vardır.",
            "ar": "بعد «ال» أحد الحروف القمرية الأربعة عشر، وعلى اللام سكون.",
        },
        listen={
            "ru": "Слышно «аль»: лям звучит перед следующей буквой.",
            "en": "You hear «al»: the lam sounds before the next letter.",
            "tr": "«El» duyulur: lâm sonraki harften önce okunur.",
            "ar": "تُسمع اللام واضحة قبل الحرف التالي.",
        },
    ),
    "laam_shamsiyah": LessonTexts(
        when={
            "ru": "После ال стоит одна из 14 «солнечных» букв; на ней — шадда, а над лямом "
            "знака нет.",
            "en": "ال is followed by one of the 14 «sun» letters; it carries a shaddah, and "
            "the lam has no sign.",
            "tr": "ال'dan sonra 14 «şemsî» harften biri gelir; üzerinde şedde vardır, lâmda "
            "işaret yoktur.",
            "ar": "بعد «ال» أحد الحروف الشمسية الأربعة عشر وعليه شدّة، واللام بلا علامة.",
        },
        listen={
            "ru": "Ляма не слышно: сразу звучит удвоенная буква.",
            "en": "The lam is not heard: the doubled letter sounds at once.",
            "tr": "Lâm duyulmaz: hemen şeddeli harf okunur.",
            "ar": "لا تُسمع اللام: يُسمع الحرف التالي مشدّدًا مباشرة.",
        },
    ),
    "slnt": LessonTexts(
        when={
            "ru": "Над буквой стоит маленький кружок ۟.",
            "en": "The letter carries a small circle ۟.",
            "tr": "Harfin üzerinde küçük bir halka ۟ bulunur.",
            "ar": "فوق الحرف دائرة صغيرة ۟.",
        },
        listen={
            "ru": "Буквы не слышно: قَالُوا۟ кончается долгим «у».",
            "en": "The letter is not heard: قَالُوا۟ ends in a long «u».",
            "tr": "Harf duyulmaz: قَالُوا۟ uzun «û» ile biter.",
            "ar": "لا يُسمع الحرف: تنتهي قَالُوا۟ بواو مدّ.",
        },
    ),
}


def target_rule(target: str) -> str | None:
    """The rule of the Mushaf a target reads as; None for «clear reading»."""
    return DERIVED_TARGETS.get(target, target) if target in LESSON_TEXTS else None


def lesson_simple(target: str, language: str) -> dict[str, Any] | None:
    """`lessons[].simple` of a lesson with this target; None for a target without texts."""
    texts = LESSON_TEXTS.get(target)
    if texts is None:
        return None
    rule = target_rule(target)
    mushaf = SIMPLE_TEXTS.get(rule) if rule else None
    name = texts.name or (mushaf.name if mushaf else None)
    do = texts.do or (mushaf.how if mushaf else None)
    if name is None or do is None:
        return None
    return {
        "family": RULE_FAMILY.get(rule or "", CLEAR_FAMILY),
        "name": name[language],
        "do": do[language],
        "when": texts.when[language],
        "listen": texts.listen[language],
        "counts": list(RULE_COUNTS.get(rule or "", ())),
    }


def with_beginner_view(document: Mapping[str, Any]) -> dict[str, Any]:
    """The stored course document with chapters and plain lesson texts added.

    A section or a lesson the texts do not know is left as it is: clients draw
    it the old way.
    """
    result = copy.deepcopy(dict(document))
    language = str(result.get("course", {}).get("language", ""))
    for section in result.get("sections", []):
        chapter = CHAPTERS.get(section.get("slug"))
        if chapter is None or language not in chapter.summary:
            continue
        section["color"] = _family_color(chapter.family)
        section["glyph"] = chapter.glyph
        section["summary"] = chapter.summary[language]
    for lesson in result.get("lessons", []):
        texts = LESSON_TEXTS.get(lesson.get("target"))
        if texts is None or language not in texts.when:
            continue
        simple = lesson_simple(lesson["target"], language)
        if simple is not None:
            lesson["simple"] = simple
    return result
