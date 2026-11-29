# Фото для знакомства IQRO (вариант B)
Нужно сгенерировать 10 фото. Ещё 4 экрана берут фото, которые уже есть в проекте.
К каждому запросу приложите его файл-референс из папки `refs/` как образец стиля и света.

## 1. Приветствие, светлая тема
- Где: Первый экран: «Добро пожаловать в IQRO» и выбор языка. Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/01-privetstvie-svetlaya-ref.jpg`. Взять свет, небо и белую мечеть. Нужен вертикальный кадр, где мечеть стоит в верхней половине.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. A white mosque with two slender minarets at dawn, seen from a quiet empty courtyard, pale blue sky with thin golden clouds, the mosque fills the upper half of the frame, low garden and stone floor in shadow below, no people. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 2. Приветствие, тёмная тема
- Где: Тот же первый экран в тёмной теме. Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: уже есть в проекте
- Референс: `refs/02-privetstvie-tyomnaya-ref.jpg`. Это фото уже есть в приложении (фон плеера) и подходит как есть. Запрос ниже на случай, если захотите резче и крупнее.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. Desert dunes at night under a deep blue starry sky, a thin crescent moon in the upper third, soft moonlight along the dune ridges, no people. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 3. Тур: «Коран и Мусхаф»
- Где: Первый слайд тура. Фото во весь экран, заголовок и три строки текста внизу.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/03-tur-koran-ref.jpg`. Та же сцена, что на обложке курса таджвида, но вертикально: Мусхаф и руки в верхней половине кадра.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. Over-the-shoulder view of a man's hands holding an open Mushaf on a carved wooden stand inside a mosque, warm sun rays through arched windows, the book is in the upper half of the frame, the page text is blurred and unreadable, dark red carpet below, shallow depth of field. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 4. Тур: «Аудио и чтецы»
- Где: Второй слайд тура. Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/04-tur-audio-ref.jpg`. Взять только свет и настроение мечети. Сам сюжет другой: закрытый Мусхаф и наушники.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. A closed Mushaf with a dark green and gold cover lying on a low wooden table next to wireless headphones, morning light from an arched window, soft long shadows, the objects are in the upper half of the frame, dark wooden surface and carpet below, no people. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 5. Тур: «Учёба шаг за шагом»
- Где: Третий слайд тура. Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/05-tur-uchyoba-ref.jpg`. Взять зал, свет из окон и вид со спины. Вместо намаза человек сидит за низким столиком.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. A student seen from behind sitting on a carpet at a low wooden desk with an open Mushaf and a notebook, quiet mosque hall with arches, warm side light from tall windows, the figure is in the upper half of the frame, dark carpet below, the page text is unreadable. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 6. Тур: «На каждый день»
- Где: Четвёртый слайд тура: время намаза, кибла, ду‘а. Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/06-tur-na-kazhdyj-den-ref.jpg`. Та же сцена, что на обложке курса намаза, но вертикально: человек и михраб в верхней половине.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. A man in light clothes standing in prayer on a prayer rug, seen from behind, mosque interior with a softly lit mihrab, sun rays through tall arched windows, the figure is in the upper half of the frame, dark green carpet below. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```

## 7. Цель: «Ежедневное чтение»
- Где: Экран «Ваша цель». Фото полосой сверху, меняется при выборе цели.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: уже есть в проекте
- Референс: Подходит обложка курса таджвида как есть. Генерировать не нужно.

## 8. Цель: «Заучивание»
- Где: Экран «Ваша цель», когда выбрано «Заучивание». Фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: нужно сгенерировать
- Референс: `refs/08-cel-zauchivanie-ref.jpg`. Взять крупный план рук и тёплый свет. Вместо чёток закрытый Мусхаф, прижатый к груди.

Запрос:

```text
Photorealistic horizontal photo, 16:9, at least 1920x1080. Close-up of a man's hands holding a closed Mushaf against his chest, eyes not visible, he is reciting from memory in a quiet mosque, warm sun rays through arched windows in the blurred background, shallow depth of field. The main subject sits in the middle horizontal band of the frame, the top and bottom edges are calm and can be cropped. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium look, same warm mood as the reference image.
```

## 9. Цель: «Поддержка намаза»
- Где: Экран «Ваша цель», когда выбран намаз. Фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: уже есть в проекте
- Референс: Подходит обложка курса намаза как есть. Генерировать не нужно.

## 10. Цель: «Ду’а»
- Где: Экран «Ваша цель», когда выбрано «Ду’а». Фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: нужно сгенерировать
- Референс: `refs/10-cel-dua-ref.jpg`. Взять тот же ракурс из-за плеча и свет. Вместо чёток раскрытые ладони, поднятые в ду‘а.

Запрос:

```text
Photorealistic horizontal photo, 16:9, at least 1920x1080. Open raised hands in supplication seen from behind the shoulder, sleeves of light clothes, quiet mosque interior at dusk with warm lamps in the blurred background, shallow depth of field. The main subject sits in the middle horizontal band of the frame, the top and bottom edges are calm and can be cropped. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium look, same warm mood as the reference image.
```

## 11. Время намаза
- Где: Экран выбора города и расчёта времени намаза. Фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: нужно сгенерировать
- Референс: `refs/11-vremya-namaza-ref.jpg`. Взять небо и свет заката. Нужна одна мечеть без узнаваемых святынь и без людей.

Запрос:

```text
Photorealistic horizontal photo, 16:9, at least 1920x1080. A mosque with a dome and a single minaret against a wide sunset sky, soft pink and gold clouds, the sun low near the horizon, empty stone courtyard, no people. The main subject sits in the middle horizontal band of the frame, the top and bottom edges are calm and can be cropped. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium look, same warm mood as the reference image.
```

## 12. Напоминания (и экраны «Минута в минуту», «Звук азана»)
- Где: Три экрана про уведомления используют одно фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: нужно сгенерировать
- Референс: `refs/12-napominaniya-ref.jpg`. Взять цвета неба: бирюзовый верх и тёплый горизонт. Сюжет: силуэт минарета в час азана.

Запрос:

```text
Photorealistic horizontal photo, 16:9, at least 1920x1080. Silhouette of a minaret with a small balcony against a teal and orange twilight sky, a few early stars, palm tree silhouettes at the sides, calm evening at the time of the call to prayer, no people. The main subject sits in the middle horizontal band of the frame, the top and bottom edges are calm and can be cropped. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium look, same warm mood as the reference image.
```

## 13. Статистика
- Где: Экран согласия на обезличенную статистику. Фото полосой сверху.
- Формат: горизонтально 16:9, от 1920×1080
- Статус: уже есть в проекте
- Референс: Подходит спокойное фото моря на рассвете, оно уже есть в приложении. Генерировать не нужно.

## 14. «Всё готово»
- Где: Последний экран с итогом и кнопкой «Начать». Фото во весь экран.
- Формат: вертикально 9:16, от 1080×1920
- Статус: нужно сгенерировать
- Референс: `refs/14-vsyo-gotovo-ref.jpg`. Взять мягкие цвета и спокойный горизонт. Добавить восходящее солнце и одну пальму сбоку.

Запрос:

```text
Photorealistic vertical photo, 9:16, at least 1080x1920. Sunrise over a calm sea, the sun just above the horizon in the upper third of the frame, soft pastel sky, a single date palm silhouette at the right edge, wide quiet water, no people, no boats. The lower half of the frame is calm, dark and uncluttered, because white text will be placed there. No text, no letters, no logos, no watermarks, no faces. Soft natural light, premium travel-magazine look, same warm emerald-and-gold mood as the reference image.
```
