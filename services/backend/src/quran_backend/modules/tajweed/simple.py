# ruff: noqa: RUF001
"""Tajweed for beginners: rule families and plain-language texts.

A family is what the reader does with the letters, and it follows the colours
of the QCF V4 tajweed Mushaf: warm colours lengthen, green goes through the
nose, blue bounces, grey is not pronounced. So the colour of a letter on the
page, of a chip and of a card always tell the same thing.

Every rule and variant of `rules.py` has a plain name and one plain «how to
read» line here. Texts await the owner's and a tajweed teacher's review:
docs/tajweed/rules-review.md.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True, slots=True)
class TajweedFamily:
    code: str
    color: str
    name: dict[str, str]
    summary: dict[str, str]

    def as_dict(self) -> dict[str, Any]:
        return {
            "code": self.code,
            "color": self.color,
            "name": self.name,
            "summary": self.summary,
        }


# Legend order: what a beginner meets most often comes first.
TAJWEED_FAMILIES: tuple[TajweedFamily, ...] = (
    TajweedFamily(
        code="madd",
        color="#FF7B00",
        name={"ru": "Удлинения", "en": "Lengthening", "ar": "المدود", "tr": "Uzatmalar"},
        summary={
            "ru": "тянуть звук",
            "en": "hold the sound",
            "ar": "أطِل الصوت",
            "tr": "sesi uzatın",
        },
    ),
    TajweedFamily(
        code="nasal",
        color="#09B000",
        name={"ru": "Носовой звук", "en": "Nasal sound", "ar": "الغنّة", "tr": "Genizden ses"},
        summary={
            "ru": "звук идёт через нос",
            "en": "the sound goes through the nose",
            "ar": "صوت يخرج من الأنف",
            "tr": "ses genizden gelir",
        },
    ),
    TajweedFamily(
        code="qalqalah",
        color="#2FADFF",
        name={"ru": "Отскок", "en": "Bounce", "ar": "القلقلة", "tr": "Yankılı harf"},
        summary={
            "ru": "буква с лёгким эхом",
            "en": "the letter ends with a light echo",
            "ar": "نبرة خفيفة في آخر الحرف",
            "tr": "harf hafif bir yankıyla okunur",
        },
    ),
    TajweedFamily(
        code="silent",
        color="#A3A5A5",
        name={"ru": "Не читается", "en": "Not pronounced", "ar": "لا يُنطق", "tr": "Okunmaz"},
        summary={
            "ru": "букву пропускаем",
            "en": "skip the letter",
            "ar": "تجاوز الحرف",
            "tr": "harfi atlayın",
        },
    ),
)

FAMILIES_BY_CODE = {family.code: family for family in TAJWEED_FAMILIES}

RULE_FAMILY: dict[str, str] = {
    "madda_normal": "madd",
    "madda_permissible": "madd",
    "madda_obligatory": "madd",
    "madda_necessary": "madd",
    "ghunnah": "nasal",
    "ikhafa": "nasal",
    "idgham_ghunnah": "nasal",
    "iqlab": "nasal",
    "ikhafa_shafawi": "nasal",
    "idgham_shafawi": "nasal",
    "qalaqah": "qalqalah",
    "idgham_wo_ghunnah": "silent",
    "idgham_mutajanisayn": "silent",
    "idgham_mutaqaribayn": "silent",
    "laam_shamsiyah": "silent",
    "ham_wasl": "silent",
    "slnt": "silent",
}

# How many counts a lengthening is held: the duration dots of its card.
RULE_COUNTS: dict[str, tuple[int, ...]] = {
    "madda_normal": (2,),
    "madda_permissible": (2, 4, 6),
    "madda_obligatory": (4, 5),
    "madda_necessary": (6,),
}

# Rules inside a family, shortest and simplest first.
FAMILY_RULE_ORDER: tuple[str, ...] = tuple(RULE_FAMILY)


@dataclass(frozen=True, slots=True)
class SimpleText:
    name: dict[str, str]
    how: dict[str, str]


# Keys: a rule code, or "rule/variant".
SIMPLE_TEXTS: dict[str, SimpleText] = {
    "madda_normal": SimpleText(
        name={
            "ru": "Короткое удлинение",
            "en": "Short lengthening",
            "ar": "مدّ قصير",
            "tr": "Kısa uzatma",
        },
        how={
            "ru": "Тяните гласный на 2 счёта.",
            "en": "Hold the vowel for 2 counts.",
            "ar": "مُدَّ الصوت حركتين.",
            "tr": "Sesi 2 hareke uzatın.",
        },
    ),
    "madda_normal/silah_sughra": SimpleText(
        name={
            "ru": "Короткое удлинение в окончании",
            "en": "Short lengthening of the ending",
            "ar": "مدّ قصير في هاء الضمير",
            "tr": "Zamirde kısa uzatma",
        },
        how={
            "ru": "Читаете дальше — тяните окончание на 2 счёта. Останавливаетесь — не тяните.",
            "en": "Reading on, hold the ending for 2 counts. When you stop here, do not hold it.",
            "ar": "عند الوصل مُدَّ الهاء حركتين، وعند الوقف لا تمدّ.",
            "tr": "Devam ederken sonu 2 hareke uzatın. Burada durursanız uzatmayın.",
        },
    ),
    "madda_permissible": SimpleText(
        name={
            "ru": "Удлинение при остановке",
            "en": "Lengthening at a stop",
            "ar": "مدّ عند الوقف",
            "tr": "Dururken uzatma",
        },
        how={
            "ru": "Останавливаетесь на этом слове — тяните на 2, 4 или 6 счётов.",
            "en": "When you stop on this word, hold for 2, 4 or 6 counts.",
            "ar": "إذا وقفت على هذه الكلمة فمُدَّ حركتين أو أربعًا أو ستًّا.",
            "tr": "Bu kelimede durursanız 2, 4 veya 6 hareke uzatın.",
        },
    ),
    "madda_obligatory": SimpleText(
        name={
            "ru": "Долгое удлинение",
            "en": "Long lengthening",
            "ar": "مدّ طويل",
            "tr": "Uzun uzatma",
        },
        how={
            "ru": "Тяните гласный на 4–5 счётов.",
            "en": "Hold the vowel for 4–5 counts.",
            "ar": "مُدَّ الصوت أربع حركات أو خمسًا.",
            "tr": "Sesi 4–5 hareke uzatın.",
        },
    ),
    "madda_obligatory/silah_kubra": SimpleText(
        name={
            "ru": "Долгое удлинение в окончании",
            "en": "Long lengthening of the ending",
            "ar": "مدّ طويل في هاء الضمير",
            "tr": "Zamirde uzun uzatma",
        },
        how={
            "ru": "Читаете дальше — тяните окончание на 4–5 счётов. Останавливаетесь — не тяните.",
            "en": "Reading on, hold the ending for 4–5 counts. When you stop here, do not hold it.",
            "ar": "عند الوصل مُدَّ الهاء أربع حركات أو خمسًا، وعند الوقف لا تمدّ.",
            "tr": "Devam ederken sonu 4–5 hareke uzatın. Burada durursanız uzatmayın.",
        },
    ),
    "madda_necessary": SimpleText(
        name={
            "ru": "Самое долгое удлинение",
            "en": "Longest lengthening",
            "ar": "أطول المدود",
            "tr": "En uzun uzatma",
        },
        how={
            "ru": "Всегда тяните на 6 счётов.",
            "en": "Always hold for 6 counts.",
            "ar": "مُدَّ ستّ حركات دائمًا.",
            "tr": "Her zaman 6 hareke uzatın.",
        },
    ),
    "ghunnah": SimpleText(
        name={
            "ru": "Удвоенные нун и мим",
            "en": "Doubled noon and meem",
            "ar": "نون وميم مشدّدتان",
            "tr": "Şeddeli nûn ve mîm",
        },
        how={
            "ru": "Задержите звук в носу на 2 счёта.",
            "en": "Hold the sound in the nose for 2 counts.",
            "ar": "أبقِ الصوت في الأنف حركتين.",
            "tr": "Sesi genizde 2 hareke tutun.",
        },
    ),
    "ikhafa": SimpleText(
        name={
            "ru": "Скрытый нун",
            "en": "Hidden noon",
            "ar": "نون مخفاة",
            "tr": "Gizli nûn",
        },
        how={
            "ru": "Не договаривайте нун: звук идёт через нос 2 счёта.",
            "en": "Do not finish the noon: the sound goes through the nose for 2 counts.",
            "ar": "لا تُظهر النون: يخرج الصوت من الأنف حركتين.",
            "tr": "Nûnu tam söylemeyin: ses 2 hareke genizden gelir.",
        },
    ),
    "idgham_ghunnah": SimpleText(
        name={
            "ru": "Нун сливается, звук через нос",
            "en": "Noon merges, with a nasal sound",
            "ar": "نون تُدغم مع غنّة",
            "tr": "Nûn katılır, ses genizden",
        },
        how={
            "ru": "Слейте нун со следующей буквой и держите звук в носу 2 счёта.",
            "en": "Merge the noon into the next letter and hold the sound in the nose "
            "for 2 counts.",
            "ar": "أدخِل النون في الحرف التالي وأبقِ الصوت في الأنف حركتين.",
            "tr": "Nûnu sonraki harfe katın ve sesi genizde 2 hareke tutun.",
        },
    ),
    "iqlab": SimpleText(
        name={
            "ru": "Нун читается как мим",
            "en": "Noon read as meem",
            "ar": "نون تُقرأ ميمًا",
            "tr": "Nûn mîm gibi okunur",
        },
        how={
            "ru": "Вместо нун произнесите мим через нос, 2 счёта, затем ب.",
            "en": "Say a meem through the nose instead of the noon, for 2 counts, then ب.",
            "ar": "انطق ميمًا من الأنف بدل النون حركتين، ثم الباء.",
            "tr": "Nûn yerine genizden mîm okuyun, 2 hareke, sonra ب.",
        },
    ),
    "ikhafa_shafawi": SimpleText(
        name={
            "ru": "Мягкий мим перед ب",
            "en": "Soft meem before ب",
            "ar": "ميم خفيفة قبل الباء",
            "tr": "ب'den önce yumuşak mîm",
        },
        how={
            "ru": "Сомкните губы мягко: мим звучит через нос 2 счёта, затем ب.",
            "en": "Close the lips lightly: the meem sounds through the nose for 2 counts, then ب.",
            "ar": "أطبق الشفتين برفق: تخرج الميم من الأنف حركتين، ثم الباء.",
            "tr": "Dudakları hafifçe kapatın: mîm 2 hareke genizden gelir, sonra ب.",
        },
    ),
    "idgham_shafawi": SimpleText(
        name={
            "ru": "Два мима сливаются",
            "en": "Two meems merge",
            "ar": "ميمان تُدغمان",
            "tr": "İki mîm birleşir",
        },
        how={
            "ru": "Читайте один долгий мим через нос, 2 счёта.",
            "en": "Read one long meem through the nose, for 2 counts.",
            "ar": "اقرأ ميمًا واحدة طويلة من الأنف حركتين.",
            "tr": "Genizden tek ve uzun bir mîm okuyun, 2 hareke.",
        },
    ),
    "qalaqah": SimpleText(
        name={"ru": "Отскок", "en": "Bounce", "ar": "نبرة القلقلة", "tr": "Yankı"},
        how={
            "ru": "Произнесите букву с коротким отскоком, не добавляя гласный.",
            "en": "Say the letter with a short bounce, without adding a vowel.",
            "ar": "انطق الحرف بنبرة خفيفة دون أن تزيد حركة.",
            "tr": "Harfi ünlü eklemeden kısa bir yankıyla okuyun.",
        },
    ),
    "qalaqah/stop": SimpleText(
        name={
            "ru": "Отскок при остановке",
            "en": "Bounce at a stop",
            "ar": "قلقلة عند الوقف",
            "tr": "Dururken yankı",
        },
        how={
            "ru": "Останавливаетесь здесь — сделайте отскок отчётливым. "
            "Читаете дальше — читайте как написано.",
            "en": "When you stop here, make the bounce clear. Reading on, read it as written.",
            "ar": "إذا وقفت هنا فأظهِر القلقلة، وإذا وصلت فاقرأ الحركة كما هي.",
            "tr": "Burada durursanız yankıyı belirgin yapın. Devam ederken yazıldığı gibi okuyun.",
        },
    ),
    "idgham_wo_ghunnah": SimpleText(
        name={
            "ru": "Нун не читается",
            "en": "Noon is not read",
            "ar": "نون لا تُنطق",
            "tr": "Nûn okunmaz",
        },
        how={
            "ru": "Пропустите нун и сразу читайте удвоенную ل или ر, без звука в нос.",
            "en": "Skip the noon and go straight to a doubled ل or ر, with no nasal sound.",
            "ar": "تجاوز النون واقرأ اللام أو الراء مشدّدة بلا غنّة.",
            "tr": "Nûnu atlayın ve genizden ses vermeden şeddeli ل veya ر okuyun.",
        },
    ),
    "idgham_mutajanisayn": SimpleText(
        name={
            "ru": "Родственные буквы сливаются",
            "en": "Kindred letters merge",
            "ar": "حرفان متجانسان يُدغمان",
            "tr": "Aynı mahreçli harfler birleşir",
        },
        how={
            "ru": "Первую букву не читайте, вторую читайте удвоенной.",
            "en": "Do not read the first letter; read the second one doubled.",
            "ar": "لا تنطق الحرف الأول، واقرأ الثاني مشدّدًا.",
            "tr": "İlk harfi okumayın, ikinciyi şeddeli okuyun.",
        },
    ),
    "idgham_mutaqaribayn": SimpleText(
        name={
            "ru": "Близкие буквы сливаются",
            "en": "Close letters merge",
            "ar": "حرفان متقاربان يُدغمان",
            "tr": "Yakın mahreçli harfler birleşir",
        },
        how={
            "ru": "Первую букву не читайте, вторую читайте удвоенной.",
            "en": "Do not read the first letter; read the second one doubled.",
            "ar": "لا تنطق الحرف الأول، واقرأ الثاني مشدّدًا.",
            "tr": "İlk harfi okumayın, ikinciyi şeddeli okuyun.",
        },
    ),
    "laam_shamsiyah": SimpleText(
        name={
            "ru": "Лям не читается",
            "en": "Lam is not read",
            "ar": "لام لا تُنطق",
            "tr": "Lâm okunmaz",
        },
        how={
            "ru": "Пропустите лям и читайте следующую букву удвоенной.",
            "en": "Skip the lam and read the next letter doubled.",
            "ar": "تجاوز اللام واقرأ الحرف التالي مشدّدًا.",
            "tr": "Lâmı atlayın ve sonraki harfi şeddeli okuyun.",
        },
    ),
    "ham_wasl": SimpleText(
        name={
            "ru": "Соединительный алиф",
            "en": "Connecting alif",
            "ar": "ألف الوصل",
            "tr": "Bağlama elifi",
        },
        how={
            "ru": "Читаете подряд — не произносите его. Начинаете с этого слова — произнесите.",
            "en": "Reading on, do not pronounce it. Starting from this word, pronounce it.",
            "ar": "عند الوصل لا تنطقها، وعند الابتداء بهذه الكلمة انطقها.",
            "tr": "Bağlayarak okurken okumayın. Bu kelimeyle başlarsanız okuyun.",
        },
    ),
    "slnt": SimpleText(
        name={
            "ru": "Буква не читается",
            "en": "Silent letter",
            "ar": "حرف لا يُنطق",
            "tr": "Okunmayan harf",
        },
        how={
            "ru": "Пропустите эту букву.",
            "en": "Skip this letter.",
            "ar": "تجاوز هذا الحرف.",
            "tr": "Bu harfi atlayın.",
        },
    ),
}


def simple_fields(code: str, variant: str | None = None) -> dict[str, Any]:
    """`simple_name` and `simple_how` of a rule or of its variant."""
    text = SIMPLE_TEXTS[code if variant is None else f"{code}/{variant}"]
    return {"simple_name": text.name, "simple_how": text.how}
