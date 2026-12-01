# Промо-ролик IQRO для iPhone (30.11.2026)

Тот же анимационный ролик, что для Google Play ([animation/](../play-store-video/animation/README.md)),
но про iPhone: для Reels, Shorts, сторис и YouTube. Это **не** превью для страницы App Store (там
Apple разрешает только запись экрана, 15–30 с) — превью владелец решил пока не делать.

Языки и форматы — по ответу владельца 30.11.2026: русский и английский, 9:16 и 16:9.

## Что отличается от ролика для Google Play

- **Телефон** в сцене «А ещё» — официальная рамка Apple **iPhone 18 Pro Max, Black** (Product Bezels с
  developer.apple.com/design/resources, лицензию Apple Design Resources владелец принял 30.11.2026).
  Экран рамки — 1320×2868, ровно размер наших снимков, поэтому снимки встают без масштабирования.
  В телефоне три экрана iOS из [снимков App Store](../app-store-screenshots/README.md):
  Мусхаф с таджвидом (`5-mushaf-tajweed.jpg`), чтение с переводом (`6-reader.jpg`),
  все чтецы (`4-reciters.jpg`).
- **Уведомление** о намазе — в виде iOS: заголовок и «сейчас» справа, текст ниже.
- **Финал** — «Скачайте в App Store» и официальный чёрный значок Apple «Загрузите в App Store» /
  «Download on the App Store» (`services/web/public/images/store/app-store-{ru,en}.svg`, из Apple
  Marketing Toolbox, см. [app-store-badge.md](../../app-store-badge.md)) и строка о товарных знаках.

## Правила Apple, которые соблюдены

По [App Store Marketing Guidelines](https://developer.apple.com/app-store/marketing/guidelines/):

| Правило | Как сделано |
|---|---|
| Только значок от Apple, локализованный, «App Store» не переводится | значки из Toolbox, ru и en |
| Значок не анимировать, не менять, один на ролик | значок появляется сразу, без масштаба и затухания |
| Свободное место вокруг — четверть высоты значка, значок не главный в кадре | значок 420×140, ближайший текст дальше 35 px, главное — печать и «IQRO» |
| Не рисовать свой iPhone, только рамки Apple последнего поколения | рамка iPhone 18 Pro Max от Apple |
| Рамку не наклонять, не вращать, не анимировать, без теней и отражений | телефон только проявляется на месте, тень убрана; листаются экраны приложения внутри |
| На экране — настоящее приложение, полная строка состояния | снимки App Store: 9:41, полный заряд, Wi‑Fi; Мусхаф — во весь экран, как в приложении |
| В конце ролика — строка о товарных знаках Apple | «Apple, логотип Apple, iPhone и App Store — товарные знаки Apple Inc., зарегистрированные в США и других странах.» (en — по шаблону Apple) |
| «iPhone» — латиницей, с маленькой i, в единственном числе | так в строке; в озвучке слова «iPhone» нет |

**Публиковать ролик — только когда IQRO появится в App Store.** Лицензия Apple на значок — для
приложений, доступных для загрузки; до выхода значок «Загрузите в App Store» ставить нельзя (для
предзаказа у Apple другой значок).

Рамка Apple по лицензии в git не кладётся: она лежит у владельца в
`~/Downloads/Media for IQRO/apple-bezel/` вместе с текстом лицензии. Если папки нет — скачать
`Bezel-iPhone-18.dmg` с developer.apple.com/design/resources (раздел Product Bezels), открыть и
скопировать `PNG/iPhone 18 Pro Max/iPhone 18 Pro Max - Black - Portrait.png`.

## Сверка фраз с iPhone (версия 1.0.20 (5), код `main` `15c636c3`)

Текст озвучки — [сценарий ролика для Google Play](../play-store-video/README.md#сценарий-и-сверка-с-приложением).
На iPhone всё правда, меняется только последняя фраза:

| № | Фраза | На iPhone |
|---|---|---|
| 1–2 | «Вы читаете Коран вслух…», «IQRO слушает ваше чтение…» | да |
| 3 | «…Прямо на телефоне, без интернета.» | **да, с 1.0.20**: PR #358 включил модель в самом приложении и на iPhone (`recitationByModel` = Android или iOS в `recitation_model/model_listener.dart`), модель встроена в сборку. Служба Apple — только запасной путь, если модель не запустилась, — та же оговорка, что на Android. PR #358 вошёл в 1.0.20 (5) |
| 4–5 | план, дневная цель, «Чтение после намаза», напоминания о намазе, прогресс | да: тот же код, уведомления о намазе на iPhone — PR #339 |
| 6 | Мусхаф с цветным таджвидом, перевод, тафсир, чтецы | да, экраны iOS в кадре |
| 7а | 99 имён (колесо), время намаза и кибла | да |
| 7б | курсы намаза и таджвида | да |
| 8 | ~~«IQRO. Скачайте в Google Play.»~~ → **«IQRO. Скачайте в App Store.»** | новая фраза |

Новинки с прошлого ролика (знакомство при первом запуске, 200+ чтецов) в ролик не добавлены, чтобы не
удлинять его: колесо имён уже есть, «любимые чтецы» остаются.

## Озвучка

Владелец 30.11.2026 записал в ElevenLabs только последнюю фразу тем же голосом («Stanislav»,
s65 sim80 v4), текст для синтезатора:

- ru: `اِقْرَأْ. Скачайте в App Store.` → `~/Downloads/Media for IQRO/voice-iphone-final-ru-2026-11-30.mp3`
- en: `IQRO. Download on the App Store.` → `voice-iphone-final-en-2026-11-30.mp3`

Рабочие файлы озвучки — `voice-iphone-{ru,en}-2026-11-30.wav` там же: прежняя озвучка от 22.11.2026
до паузы перед фразой 8 (51,21 с ru, 51,19 с en) и новая фраза следом; громкость новой фразы
подогнана к прежней (ru +0,4 дБ, en −1,1 дБ). Начала фраз не сдвинулись, `cues` — прежние.
Склеить заново:

```bash
M="$HOME/Downloads/Media for IQRO"
ffmpeg -i "$M/voice-2026-11-22T10_28.mp3" -i "$M/voice-iphone-final-ru-2026-11-30.mp3" -filter_complex \
  "[0:a]atrim=end=51.21,asetpts=PTS-STARTPTS[a];[1:a]volume=0.4dB,asetpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=0:a=1[o]" \
  -map "[o]" -ar 44100 -ac 1 "$M/voice-iphone-ru-2026-11-30.wav"
```

## Сборка

```bash
cd docs/release/play-store-video/animation
python3 build.py --timing ../../app-store-video/timing-ru.json --out "$HOME/Downloads/Media for IQRO" --name iqro-iphone-promo
python3 build.py --timing ../../app-store-video/timing-en.json --out "$HOME/Downloads/Media for IQRO" --name iqro-iphone-promo
```

В `timing-ru.json` / `timing-en.json`: `"platform": "ios"` включает режим iPhone в `index.html`,
`bezel` — путь к рамке Apple, `voice` — файл озвучки, `cues` — начала фраз. `voice_cut` (необязательное) —
секунда, на которой голос обрывается: так собирался черновик со старым голосом без «Google Play».

## Готовые ролики (30.11.2026)

В `~/Downloads/Media for IQRO/` (в git не кладутся), около 57 секунд, H.264 30 к/с, звук AAC 48 кГц,
голос −16 LUFS:

- `iqro-iphone-promo-vertical.mp4`, `iqro-iphone-promo-vertical-en.mp4` — 1080×1920, Reels, Shorts, сторис;
- `iqro-iphone-promo-horizontal.mp4`, `iqro-iphone-promo-horizontal-en.mp4` — 1920×1080, YouTube;
- `*-storyboard.jpg` — раскадровки.

Черновики со старым голосом — `iqro-iphone-promo-draft-*`.

## Тексты для соцсетей

Названия, описания и хештеги на русском и английском — [social.md](social.md).
