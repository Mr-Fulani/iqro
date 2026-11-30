"""App Store product page header for IQRO: PNG 3840×1646, no alpha, four languages.

    python3 docs/release/app-store-header/make.py          # <language>.png and overview.jpg here
    python3 docs/release/app-store-header/make.py --out <folder>

The design the owner chose on 30.11.2026 ("live check"): the dusk prayer sky of the home
screen and Al-Fatiha 1:2 as IQRO follows it — words already read in green, the current word
on a gold plate, the rest dim — with a short line on four languages.

Apple (creative assets specifications, checked 30.11.2026): product page header 21:9,
3840×1646 px, .png, no alpha; art safe area 1646×661 px at x 1097, y 493. Everything that
must be read stays inside the safe area; the sky and the arc may be cropped. overview.jpg
shows the four languages with the safe area outlined. Needs Pillow, the Python package
`playwright` and an installed Chrome.
"""

import argparse
import base64
import io
import random
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
W, H = 3840, 1646
SAFE = (1097, 493, 1646, 661)  # x, y, width, height
LANGUAGES = ("ru", "en", "ar", "tr")
FONT = '-apple-system, "SF Pro Display", "SF Arabic", "Geeza Pro", "Helvetica Neue", Arial, sans-serif'
# Al-Fatiha 1:2, the same Uthmani text the app shows.
AYAH = ("ٱلْحَمْدُ", "لِلَّهِ", "رَبِّ", "ٱلْعَٰلَمِينَ")
TEXT = {
    "ru": ("Читайте Коран вслух — IQRO слушает", "Проверка в реальном времени · курс таджвида · более 200 чтецов"),
    "en": ("Read the Quran aloud — IQRO listens", "Live recitation check · tajweed course · 200+ reciters"),
    "ar": ("اقرأ القرآن بصوتك، ويستمع إليك IQRO", "تصحيح لحظة بلحظة · دورة التجويد · أكثر من 200 قارئ"),
    "tr": ("Kur’an’ı sesli okuyun — IQRO dinler", "Anında kontrol · tecvid kursu · 200’den fazla kâri"),
}
AMIRI = "data:font/ttf;base64," + base64.b64encode(
    (ROOT / "clients/iqro_mobile/assets/fonts/AmiriQuran-Regular.ttf").read_bytes()).decode()


def stars() -> str:
    rnd = random.Random(11)
    dots = []
    for _ in range(120):
        x, y = rnd.uniform(0, W), rnd.uniform(0, 700)
        r, a = rnd.choice((2.5, 3, 3.5, 4.5, 6)), rnd.uniform(.25, .85)
        dots.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="#fff" opacity="{a:.2f}"/>')
    return "".join(dots)


def sky_arc(horizon: int = 1480, peak: int = 300, stroke: str = "rgba(255,255,255,.30)") -> str:
    """The dashed path of the sun from the home screen, with the prayer dots on the horizon."""
    dots = "".join(
        f'<circle cx="{x}" cy="{horizon}" r="15" fill="none" stroke="{stroke}" stroke-width="5"/>'
        for x in (420, 1180, 1920, 2660, 3420)
    )
    return (f'<path d="M 120 {horizon} Q 1920 {2 * peak - horizon} 3720 {horizon}" fill="none" stroke="{stroke}" '
            f'stroke-width="6" stroke-dasharray="22 26" stroke-linecap="round"/>'
            f'<line x1="0" y1="{horizon}" x2="{W}" y2="{horizon}" stroke="{stroke}" stroke-width="4"/>{dots}')


MIC = """<svg width="150" height="150" viewBox="0 0 150 150" style="flex:none">
<circle cx="75" cy="75" r="73" fill="rgba(255,255,255,.14)"/><circle cx="75" cy="75" r="56" fill="#0F5C46"/>
<rect x="62" y="38" width="26" height="46" rx="13" fill="#fff"/>
<path d="M50 72 a25 25 0 0 0 50 0 M75 97 v14 M62 111 h26" stroke="#fff" stroke-width="7" fill="none" stroke-linecap="round"/></svg>"""


def header(lang: str, safe_area: bool) -> str:
    title, sub = TEXT[lang]
    direction, rtl = ("rtl", True) if lang == "ar" else ("ltr", False)
    done = '<span style="color:#7CF0B9">{}</span>'
    now = ('<span style="color:#2a1606;background:#FFD55E;border-radius:44px;padding:0 34px;'
           'box-shadow:0 0 60px rgba(255,213,94,.75)">{}</span>')
    rest = '<span style="color:rgba(255,255,255,.55)">{}</span>'
    ayah = " ".join((done.format(AYAH[0]), done.format(AYAH[1]), now.format(AYAH[2]), rest.format(AYAH[3])))
    x, y, w, h = SAFE
    guide = (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;'
             f'outline:6px dashed #ff2d55"></div>') if safe_area else ""
    return f"""<html><head><style>
@font-face {{ font-family: AmiriQuran; src: url({AMIRI}); }}
body {{ margin: 0; }}
#c {{ font-family: {FONT}; }}
</style></head><body>
<div id="c" style="width:{W}px;height:{H}px;position:relative;overflow:hidden;
background:linear-gradient(180deg,#2B2A62 0%,#3B3974 30%,#C7607A 72%,#F6B067 100%)">
<svg width="{W}" height="{H}" style="position:absolute;inset:0"><defs>
<radialGradient id="sun" cx="50%" cy="100%" r="60%"><stop offset="0" stop-color="#FFD9A0" stop-opacity=".55"/>
<stop offset="1" stop-color="#FFD9A0" stop-opacity="0"/></radialGradient></defs>
<rect width="{W}" height="{H}" fill="url(#sun)"/>{stars()}{sky_arc()}</svg>
<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;display:flex;flex-direction:column;
align-items:center;justify-content:center;gap:56px;color:#fff;text-align:center">
<div dir="{direction}" style="font-size:{92 if rtl else 84}px;line-height:1.1;font-weight:800">{title}</div>
<div style="display:flex;align-items:center;gap:56px">{MIC}
<div dir="rtl" style="margin-top:30px;font-family:AmiriQuran;font-size:140px;line-height:1.75;white-space:nowrap;
text-shadow:0 6px 24px rgba(40,10,40,.35)">{ayah}</div></div>
<div dir="{direction}" style="font-size:{54 if rtl else 48}px;font-weight:600;color:#FFF1D6">{sub}</div>
</div>{guide}</div></body></html>"""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=HERE)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    overview = Image.new("RGB", (2 * 1280 + 20, 2 * 549 + 20), "white")
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome")
        page = browser.new_page(viewport={"width": W, "height": H})
        for index, lang in enumerate(LANGUAGES):
            for safe_area in (False, True):
                page.set_content(header(lang, safe_area))
                page.evaluate("document.fonts.ready")
                # No alpha channel: Apple refuses images with transparency.
                image = Image.open(io.BytesIO(page.locator("#c").screenshot())).convert("RGB")
                if safe_area:
                    overview.paste(image.resize((1280, 549)), ((index % 2) * 1300, (index // 2) * 569))
                else:
                    image.save(args.out / f"{lang}.png", optimize=True)
                    print(args.out / f"{lang}.png")
        browser.close()
    overview.save(args.out / "overview.jpg", quality=85)


if __name__ == "__main__":
    main()
