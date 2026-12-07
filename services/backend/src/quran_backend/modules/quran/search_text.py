"""Search forms of the Quran's text and of its translations.

The Mushaf writes words otherwise than a keyboard does: vowel marks, one of
several alifs and hamza seats, and letters written small that everyday
spelling writes in full («ٱلْكِتَٰبُ» is typed «الكتاب») or leaves out
(«ٱلرَّحْمَٰنِ» is typed «الرحمن»). A word therefore has several search forms,
one for each way of reading its small letters, and a query matches the word
when it is part of any of them.
"""

from __future__ import annotations

import re
import unicodedata
from itertools import product

SMALL_ALIF = "ٰ"
SMALL_WAW = "ۥ"
SMALL_YAS = "\u06e6\u06e7"
BARE_HAMZA = "\u0621"
SMALL_NUN = "ۨ"
TATWEEL = "ـ"
HAMZA_ABOVE = "ٔ"
FATHA_MARKS = "ًَ"
DAMMA_MARKS = "ٌُ"
KASRA_MARKS = "ٍِ"
_VOWELS = FATHA_MARKS + DAMMA_MARKS + KASRA_MARKS

_LETTERS = {
    "آ": "ا",
    "أ": "ا",
    "إ": "ا",
    "ٱ": "ا",
    "ؤ": "و",
    "ئ": "ي",
    "ى": "ي",
    "ة": "ه",
    # Persian and Urdu keyboards.
    "ک": "ك",
    "ی": "ي",
    "ە": "ه",
    "ہ": "ه",
}
_ARABIC_LETTER = re.compile("[ء-يٱکیەہ]")
# Everyday spelling doubles the lam of «الليل», «اللاتي», «اللذان»; the Mushaf writes one.
_SINGLE_LAM = re.compile("ٱل[\u064e\u0651]*(?=ي\u0652ل|\u0670|ذ\u064e(?:ا|ي\u0652)ن\u0650)")
# More small letters than this in one word: only "all read" and "none read".
_MAX_OPTIONAL = 3
_APOSTROPHES = "'’‘ʻʼ`´"

MIN_TOKEN_LENGTH = 2
MAX_TOKENS = 6

Range = tuple[int, int]


def is_arabic_query(query: str) -> bool:
    return _ARABIC_LETTER.search(query) is not None


def _is_base_letter(char: str) -> bool:
    return "ء" <= char <= "ي" or char == "ٱ"


def _next_base(word: str, index: int) -> str:
    for char in word[index + 1 :]:
        if _is_base_letter(char):
            return char
    return ""


def _seatless(word: str, index: int) -> bool:
    """Whether the hamza mark at [index] sits on a tatweel and not on a letter."""
    for char in reversed(word[:index]):
        if char == TATWEEL:
            return True
        if char not in _VOWELS:
            return False
    return False


def _word_segments(word: str) -> list[str | tuple[str, str]]:  # noqa: PLR0912
    """Letters of [word]: plain strings, and pairs for a letter that may be left out."""
    word = _SINGLE_LAM.sub("ٱلل", word)
    segments: list[str | tuple[str, str]] = []
    previous = ""  # the previous character as written, marks included
    previous_letter = ""
    for index, char in enumerate(word):
        if char == SMALL_ALIF:
            if previous == "ى" and segments and segments[-1] == "ي":
                # «مُوسَىٰ» keeps its ya; inside a word («هَدَىٰهُمْ») it is an alif.
                if _next_base(word, index):
                    segments[-1] = "ا"
            elif previous == "و" and segments and segments[-1] == "و":
                segments[-1] = "ا"  # «ٱلصَّلَوٰةَ»
            elif previous_letter != "ا":
                segments.append(("ا", ""))
        elif char == SMALL_WAW:
            segments.append(("و", ""))
        elif char in SMALL_YAS:
            segments.append(("ي", ""))
        elif char == BARE_HAMZA:
            # «إِسْرَٰٓءِيلَ» is typed «إسرائيل», «رَءُوفٌ» also «رؤوف».
            vowel = word[index + 1 : index + 2]
            following = _next_base(word, index)
            if vowel == "\u0650" and following:
                segments.append(("ي", ""))
            elif vowel == "\u064f" and following == "و":
                segments.append(("و", ""))
        elif char == SMALL_NUN:
            segments.append("ن")
        elif char == HAMZA_ABOVE and _seatless(word, index):
            # A hamza without a seat: everyday spelling gives it one. Its vowel
            # is written after it or, in composed text, before it.
            vowel = word[index + 1 : index + 2]
            if not vowel or vowel not in _VOWELS:
                vowel = previous
            if previous_letter == "ي" or (vowel and vowel in KASRA_MARKS):
                seat = "ي"
            elif vowel and vowel in DAMMA_MARKS:
                seat = "و"
            elif vowel and vowel in FATHA_MARKS and _next_base(word, index) != "ا":
                seat = "ا"
            else:
                seat = ""
            if seat:
                segments.append(seat)
                previous_letter = seat
        elif char in _LETTERS:
            segments.append(_LETTERS[char])
            previous_letter = _LETTERS[char]
        elif "آ" <= char <= "ي" and char != TATWEEL:
            segments.append(char)
            previous_letter = char
        # Everything else — vowel and pause marks, the bare hamza, tatweel — is not typed.
        previous = char
    return segments


def arabic_word_forms(word: str) -> tuple[str, ...]:
    """Every search form of one written word, the barest first."""
    segments = _word_segments(word)
    optional = [index for index, segment in enumerate(segments) if isinstance(segment, tuple)]
    if not optional:
        form = "".join(segment for segment in segments if isinstance(segment, str))
        return (form,) if form else ()
    if len(optional) > _MAX_OPTIONAL:
        choices: list[tuple[int, ...]] = [(1,) * len(optional), (0,) * len(optional)]
    else:
        choices = sorted(product((0, 1), repeat=len(optional)), key=lambda item: -sum(item))
    forms: list[str] = []
    for choice in choices:
        picked = dict(zip(optional, choice, strict=True))
        form = "".join(
            segment if isinstance(segment, str) else segment[picked[index]]
            for index, segment in enumerate(segments)
        )
        if form and form not in forms:
            forms.append(form)
    return tuple(forms)


def ayah_own_text(surah: int, ayah: int, text: str) -> str:
    """The ayah without the basmala the source writes before most first ayahs."""
    if ayah != 1 or surah in (1, 9):
        return text
    words = text.split(" ")
    if len(words) > 4 and arabic_word_forms(words[0]) == ("بسم",):
        return " ".join(words[4:])
    return text


def arabic_search_text(text: str) -> str:
    """The stored search column of an ayah: every form of every word."""
    return " ".join(form for word in text.split() for form in arabic_word_forms(word))


def arabic_query_tokens(query: str) -> list[str]:
    tokens = [forms[0] for word in query.split() if (forms := arabic_word_forms(word))]
    return _bounded(tokens)


def arabic_highlights(text: str, tokens: list[str]) -> list[Range]:
    """Whole written words that hold a token: a part of a word cannot be marked apart."""
    ranges: list[Range] = []
    for match in re.finditer(r"\S+", text):
        forms = arabic_word_forms(match.group())
        # Two letters are part of too many words to mark each: «لا» marks itself.
        if any(
            token == form if len(token) <= MIN_TOKEN_LENGTH else token in form
            for token in tokens
            for form in forms
        ):
            ranges.append((_utf16(text, match.start()), _utf16(text, match.end())))
    return ranges


def _plain_char(char: str) -> str:
    lowered = char.lower()
    if "Ѐ" <= char <= "ӿ":
        # «й» is its own letter; only «ё» is written both ways.
        return lowered.replace("ё", "е")
    plain = "".join(
        part for part in unicodedata.normalize("NFD", lowered) if not unicodedata.combining(part)
    )
    return plain.replace("ı", "i")


def _translation_words(text: str) -> list[tuple[str, int, int]]:
    """Words of a translation in their search form, with their place in [text]."""
    words: list[tuple[str, int, int]] = []
    letters: list[str] = []
    start = 0
    for index, char in enumerate(text):
        if char.isalnum():
            if not letters:
                start = index
            letters.append(_plain_char(char))
        elif letters and (char in _APOSTROPHES or unicodedata.combining(char)):
            continue  # «Qur'an» is one word
        elif letters:
            words.append(("".join(letters), start, index))
            letters = []
    if letters:
        words.append(("".join(letters), start, len(text)))
    return words


def translation_search_text(text: str) -> str:
    """The stored search column of a translated ayah: a space before every word."""
    return "".join(f" {word}" for word, _start, _end in _translation_words(text))


def translation_query_tokens(query: str) -> list[str]:
    return _bounded([word for word, _start, _end in _translation_words(query)])


def translation_highlights(text: str, tokens: list[str]) -> list[Range]:
    return [
        (_utf16(text, start), _utf16(text, _trim_end(text, start, end)))
        for word, start, end in _translation_words(text)
        if any(word.startswith(token) for token in tokens)
    ]


def _trim_end(text: str, start: int, end: int) -> int:
    while end > start and not text[end - 1].isalnum():
        end -= 1
    return end


def _bounded(tokens: list[str]) -> list[str]:
    unique: list[str] = []
    for token in tokens:
        if len(token) >= MIN_TOKEN_LENGTH and token not in unique:
            unique.append(token)
    return unique[:MAX_TOKENS]


def _utf16(text: str, index: int) -> int:
    """Clients (Dart, JavaScript) count UTF-16 units, Python counts characters."""
    return index + sum(1 for char in text[:index] if ord(char) > 0xFFFF)
