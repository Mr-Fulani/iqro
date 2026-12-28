# Quran audio API and publication contract

Модуль `audio` хранит каталог чтецов, версии чтения, логические `AudioTrack` с проверенными
таймкодами аятов и физические `AudioRendition` economy/standard/high. Django никогда не
проксирует аудиобайты: клиенты получают CDN URL и читают/скачивают файл напрямую.

Для внешних Quran.Foundation assets API возвращает исходный HTTPS URL напрямую. Такие
renditions всегда имеют `offline_download_allowed=false`, `immutable=false`,
`range_supported=false`, а `sha256` и `etag` равны `null`: backend не должен заявлять
гарантии собственного object storage для файла провайдера.

## Публичные endpoints

Все endpoints доступны без авторизации, используют cursor pagination для списков и
возвращают `ETag` вместе с
`Cache-Control: public, max-age=300, stale-while-revalidate=86400`.
В публичный каталог и playback endpoints попадают декламации с полным набором из 114
треков уровня суры. Исключение — записи «только для вкладки Аудио»
(`listening_only`): они видны с любым числом сур и остаются в каталоге после смены
активной версии текста Корана. Пилотные и прерванные импорты остаются доступны
оператору в Django Admin, но не создают дубли чтецов и не дают пользователю выбрать
неработающий каталог `1/114`.

- `GET /api/v1/reciters`
- `GET /api/v1/reciters/{uuid}` (`full_support: true`, если запись чтеца играет ещё в Мусхафе и Заучивании)
- `GET /api/v1/recitations?reciter_id={uuid}&quran_edition=madani-hafs&style=murattal`
- `GET /api/v1/recitations/{uuid}`
- `GET /api/v1/recitations/{uuid}/tracks?scope=surah`
- `GET /api/v1/recitations/{uuid}/surahs/{surah}`
- `GET /api/v1/recitations/{uuid}/ayahs/{surah}/{ayah}`
- `GET /api/v1/recitations/{uuid}/offline-manifest`
- `GET /api/v1/player-backgrounds`
- `GET /api/v1/variants/{variant_id}/surahs/{surah}`
- `GET /api/v1/variants/{variant_id}/surahs/{surah}/ayahs/{ayah}`
- `GET /api/v1/quran-foundation/ayah-recitations`
- `GET /api/v1/quran-foundation/ayah-recitations/{source_id}/surahs/{surah}`

## Recitation roles and coverage

`RecitationEdition.id` is the stable identifier of a concrete audio variant. A
`Reciter` is only the person profile; clients must persist and send the variant
ID when selecting playback.

The provider-neutral variant resolver accepts the native UUID directly and uses a
namespaced ID for ayah-by-ayah providers:

```text
<recitation-edition-uuid>
qf-ayah:<environment>:<source_id>:<quran-edition-version-uuid>
```

Both generic variant endpoints return the same typed delivery contract. A surah
track may have one full-file URL plus optional timed ayah ranges; an ayah-by-ayah
variant returns one external URL per ayah with `start_ms` and `end_ms` set to
`null`. Untimed and partial variants remain resolvable for ordinary listening
when a track exists, but the role-aware resolver rejects them for ayah playback
and memorization unless the advertised capability is available.

The recitation catalog is additive and returns role capabilities alongside the
legacy `timings` fields:

```json
{
  "id": "019c...",
  "coverage": {
    "track_count": 114,
    "surah_count": 114,
    "expected_ayahs": 6236,
    "timed_ayahs": 6236,
    "complete": true,
    "timings_complete": true,
    "surah_numbers": [1, 2, "…", 114],
    "untimed_surah_numbers": []
  },
  "timings": {
    "available": true,
    "segment_count": 6236,
    "complete": true
  },
  "capabilities": {
    "listen": true,
    "ayah_playback": true,
    "memorization": true,
    "offline": false
  },
  "teaching_default": false
}
```

`teaching_default` marks the one recitation the Mushaf reader, Memorization and
the salah and tajweed courses play until the user picks a reciter: the admin's
choice in «Аудио → Учебный чтец» (`AudioCatalogSettings`), else the newest
published recitation whose code is `QURAN_TEACHING_RECITATION_CODE` (al-Husary's
muallim recording, `qf-12-muallim-01a15bc65dc9`, by default). It is `true` for at
most one recitation and only while that recitation is published, not
listening-only and has verified timings; when none carries it, clients keep
their own fallback rules. The listening player ignores it. The flag is read with
the catalog, so a change reaches the site within the API's 5-minute cache and
the app within its 12-hour catalog cache.

`listen` describes a streamable surah catalog. `ayah_playback` and
`memorization` require verified ayah timings (`selectors.ayah_roles_available`)
and are always `false` for a `listening_only` recitation, even a timed one. Since
December 2026 a timed recitation may leave single surahs untimed:
`coverage.untimed_surah_numbers` lists them. Clients play such a surah whole when an
ayah is asked for, say so («играет вся сура»), and refuse memorization there; the
surah playback endpoint returns it with `segments: []`. `coverage.surah_numbers` lists the surahs a recitation holds, so
clients offer only those surahs and skip the gaps of a partial listening
recording; clients treat a missing list as all 114. `offline` reflects the redistribution right and does not imply
that a client has downloaded the package. Older clients may continue using
`timings.available`; new clients must use capabilities and coverage to avoid
offering partial or untimed variants in Mushaf and Memorization.

The Memorization plan endpoint accepts a `recitation_id` only when the variant
is public, streamable, belongs to the same Quran edition as the selected ayahs,
and has verified timing segments for the complete requested range. A source
without timing tags remains valid for ordinary listening but is rejected for a
timed memorization plan.

Ответ трека содержит продолжительность, право офлайн-загрузки и asset contract:

```json
{
  "id": "019c...",
  "recitation_id": "019c...",
  "scope": "surah",
  "surah_number": 1,
  "juz_number": null,
  "duration_ms": 91342,
  "timing_version": {
    "version": "1.0.0",
    "source_name": "verified-source",
    "source_checksum_sha256": "...",
    "verified_at": "2026-08-09T00:00:00Z"
  },
  "asset": {
    "url": "https://cdn.example/audio/reader/v1/001-standard.mp3",
    "content_type": "audio/mpeg",
    "codec": "mp3",
    "bitrate_kbps": 128,
    "bytes": 1462272,
    "sha256": "...",
    "etag": "\"edge-observed-value\"",
    "range_supported": true,
    "immutable": true
  },
  "renditions": [
    {
      "id": "019c...",
      "quality": "standard",
      "is_default": true,
      "asset": {
        "url": "https://cdn.example/audio/reader/v1/001-standard.mp3",
        "content_type": "audio/mpeg",
        "codec": "mp3",
        "bitrate_kbps": 128,
        "bytes": 1462272,
        "sha256": "...",
        "etag": "\"edge-observed-value\"",
        "range_supported": true,
        "immutable": true
      }
    }
  ],
  "offline_download_allowed": true
}
```

`asset` всегда повторяет rendition с `is_default=true` и сохраняет совместимость старых
клиентов. Новые Flutter/web/Telegram Mini App клиенты выбирают элемент `renditions` по quality,
сети и настройке пользователя; таймлайн и segment IDs при этом не дублируются.

Endpoint суры возвращает один трек и все его сегменты в порядке воспроизведения. Endpoint
аята возвращает тот же asset и один диапазон `start_ms`/`end_ms`; отдельный файл аята не
создаётся. Отсутствие проверенного тайминга даёт `404`, но не мешает воспроизвести всю суру.

Поля AR/EN/RU/TR возвращаются одновременно. Выбор локали выполняет клиент, поэтому
`Accept-Language` не фрагментирует публичный cache и offline-каталог.

## Публикация

### Портреты и локализованные биографии чтецов

В Django Admin у чтеца используется поле «Загрузить новый портрет». Оператор выбирает
WebP, JPEG или PNG размером до 50 МБ; backend проверяет фактическую сигнатуру файла,
вычисляет SHA-256, создаёт immutable object key и загружает изображение в настроенное
`MEDIA_OBJECT_STORAGE_*` хранилище. Вводить URL или object key вручную не требуется.

Текущий портрет показывается прямо в форме. Служебный адрес файла доступен только для
чтения в свёрнутом разделе. Замена портрета создаёт новый versioned key и немедленно
отправляет web-событие инвалидации кэша.

Вместе с исходником backend сохраняет две уменьшенные WebP-копии
(`audio/portrait_upload.py`, ffmpeg): 640 px и 320 px по короткой стороне, пропорции
сохраняются, маленький исходник не увеличивается. Если копия не меньше исходника по весу,
отдаётся исходник. Исходный файл не меняется и остаётся в хранилище, админка ссылается на него.
API строит адреса от `PUBLIC_AUDIO_BASE_URL`:

- `portrait_url` — копия 640 px для обложки плеера и экрана блокировки;
- `portrait_thumbnail_url` — копия 320 px для аватаров в списках и карточках (на сайте они
  не больше 112 CSS px).

Пока копий нет, оба поля отдают исходник, поэтому старые версии приложения продолжают
работать. Для портретов, загруженных до появления копий, копии создаёт команда
`generate_reciter_portrait_variants` (см. [docs/operations.md](../../../docs/operations.md),
«Уменьшенные копии портретов чтецов»): без `--apply` она только показывает список.

Имя и биография поддерживаются отдельно на арабском, английском, русском и турецком.
Клиенты используют английский текст как fallback, если турецкий вариант ещё не заполнен.

Кураторский каталог содержит профили всех 18 подключённых Quran.Foundation записей
(16 уникальных чтецов: варианты `murattal`/`mujawwad`/`muallim` используют один профиль).
Для каждого профиля заполнены четыре локали, ISO-код страны, публичный URL источника и дата
его проверки. Биографии написаны для IQRO как короткие самостоятельные резюме фактов, а не
скопированы из источников. Миграция дополняет существующий каталог, а QF importer применяет
тот же профиль при развёртывании новой базы данных.

Контент сначала создаётся как `draft`. До перевода в `published` оператор обязан:

1. привязать recitation к конкретной активной опубликованной `QuranEditionVersion`;
2. выбрать стиль (`murattal`, `mujawwad` или `muallim`) и заполнить источник, версию,
   SHA-256, правообладателя, лицензию и публичные URL при их наличии;
3. явно зафиксировать решения по streaming и offline redistribution;
4. создать логические треки и для каждого хотя бы одну rendition с безопасным относительным
   object key либо внешним URL, размером, codec/bitrate и SHA-256 для managed asset; ровно одна
   rendition должна быть default; модель разрешает операторский пилот от одной суры, но
   публичная выдача требует все 114 уникальных треков уровня суры;
5. managed rendition загрузить create-only командой `upload_audio_rendition`, затем прогнать
   public CDN contract для всех `MEDIA_CDN_REQUIRED_ORIGINS` и импортировать report командой
   `record_audio_media_contract`; origin ETag и public edge ETag сохраняются раздельно;
6. для выделения аятов создать проверенную `AudioTimingVersion` и непересекающиеся сегменты;
7. проверить реальное соответствие аудио каноническому тексту и правам распространения.

### Записи только для прослушивания (Django Admin)

Чтец → «Добавить запись для прослушивания» открывает форму с включённым флагом
«Только для вкладки «Аудио»», подставленным чтецом и изданием `madani-hafs`; код и
версия записи заполняются сами. После сохранения черновика блок «Суры» принимает
несколько MP3 сразу: номер суры берётся из начала имени файла, каждый файл уходит
отдельным запросом (до 512 МБ). Сервер сам измеряет длительность и битрейт (ffprobe),
считает SHA-256, загружает файл create-only под неизменяемым ключом
`audio/recitations/<code>/<version>/surah-NNN-<sha>.mp3`, проверяет публичный URL
(`200`, размер, `audio/mpeg`, strong ETag, годовой `immutable`-кэш) и только потом
создаёт трек. Статус «Опубликовано» ставит дату публикации сам; публиковать можно с
одной сурой. Поля источника и прав необязательны и свёрнуты: воспроизведение включено
по умолчанию, скачивание выключено. В опубликованную запись «только для Аудио» можно докладывать новые суры,
уже загруженные не меняются. Такая запись никогда не попадает в Мусхаф и Заучивание.
Офлайн-пакет по-прежнему требует все 114 сур и полный contract report.

Через gateway этот путь принимает тело до 520 МБ без буферизации и ждёт ответа до
10 минут; бэкенд кладёт тело запроса во временный том `backend-uploads`
(`TMPDIR=/var/tmp/iqro-uploads`), а не в 64 МБ `/tmp` в памяти. TLS-proxy перед
gateway должен пропускать такие запросы (Cloudflare proxy на тарифах Free/Pro режет
тело запроса на 100 МБ).

Пример операторского flow для уже созданной draft rendition:

```bash
python manage.py upload_audio_rendition <rendition-uuid> /data/audio/surah-001-standard.mp3
python3 ../../ops/media/contract.py \
  --manifest /data/reports/audio-release-manifest.json \
  --json-report /data/reports/audio-release-contract.json
python manage.py record_audio_media_contract /data/reports/audio-release-contract.json
```

В contract manifest поле `name` имеет формат `audio-rendition:<rendition-uuid>`, а URL должен
совпадать с `PUBLIC_AUDIO_BASE_URL` и object key. Managed публикация без обоих этапов блокируется.

После публикации метаданные, timing version, треки, renditions и сегменты неизменяемы. Исправление
оформляется новой версией с новым object key. Единственное исключение — таймкоды для сур,
у которых их ещё нет (см. «Таймкоды аятов из MP3Quran»): трек один раз получает проверенную
timing version, звук и сами треки не меняются, а записанные сегменты дальше неизменяемы. Разрешён только переход
`published → withdrawn`; withdrawn и неразрешённый для streaming контент перестают
выдаваться origin API. Обычный withdrawal учитывает публичный cache и не является
механизмом мгновенного отзыва. Критическая ошибка или юридический takedown требуют
одновременно запретить asset на origin/CDN, выполнить purge каталога и выпустить безопасную
замену. До появления автоматизированного revocation workflow нельзя публиковать лицензию,
которая требует гарантированного мгновенного отзыва уже выданного публичного URL.

Реальные записи нельзя загружать или публиковать без документированного права на выбранный
режим. Для стандартного first-party streaming Quran.Foundation таким документом являются их
актуальные Developer Terms; отдельное письмо не требуется. Эти Terms не разрешают нашему
импортёру rehosting или offline redistribution, поэтому QF rendition всегда сохраняется как
внешний streaming URL с `offline_download_allowed=false`. Автотесты используют только
синтетические метаданные.

### Таймкоды аятов из MP3Quran

Запись звучит в Мусхафе и Заучивании, когда у неё есть проверенные таймкоды аятов; суры из
`coverage.untimed_surah_numbers` там играют целиком (см. «Суры без таймкодов у чтецов
MP3Quran»). Если файлы сур взяты из папки MP3Quran, таймкоды можно
подтянуть из публичного API MP3Quran (`/api/v3/ayat_timing`, около 115 чтецов).

Как владельцу подключить таймкоды:

1. В записи чтеца откройте «Источник и права». В поле «Адрес источника» должна стоять папка
   MP3Quran, например `https://cdn.mp3quran.net/audio/idrees-abkar/r1/`. Это адрес из
   `folder_url` в списке `https://www.mp3quran.net/api/v3/ayat_timing/reads`, и по нему ищется
   чтец. Адрес задаётся до публикации: у опубликованной записи его уже не изменить.
2. Файлы сур должны быть ровно теми, что лежат в этой папке (`001.mp3` … `114.mp3`), без
   перекодирования и обрезки.
3. В блоке «Суры» в поле «Таймкоды аятов» нажмите «Подтянуть таймкоды из MP3Quran». Кнопка
   видна, когда у MP3Quran есть таймкоды для этой папки и хотя бы у одной суры записи их нет.
   Проверка идёт до минуты.
4. Если всё сошлось, появится «Таймкоды MP3Quran добавлены: N сур, M аятов». Через несколько
   минут (кэш каталога 5 минут) запись появится в Мусхафе и Заучивании на сайте и в
   приложении. В приложении — после обновления каталога, то есть в пределах 12 часов.
   Офлайн-пакет записи получит обновление без повторного скачивания звука.

То же из консоли сервера (`--dry-run` только проверяет и ничего не пишет):

```bash
python manage.py import_mp3quran_timings idris-abkar-murattal --dry-run
python manage.py import_mp3quran_timings idris-abkar-murattal
```

Если кодом записано несколько версий, добавьте `--recitation-version <версия>`.

Таймкоды MP3Quran верны только для тех же файлов. Поэтому до записи проверяется каждая
сура, и при любом расхождении ничего не сохраняется, а в админке перечисляются суры
с причинами:

- **файл другой.** Размер нашего файла не равен `Content-Length` файла MP3Quran. Или у обоих
  есть MD5 в ETag (одиночная загрузка в S3/R2, CDN MP3Quran), и он разный. Для внешних
  renditions адрес должен быть ровно `<папка>/NNN.mp3`;
- **таймкоды не от этого файла.** Последний аят у MP3Quran кончается больше чем на 2 с позже
  нашего файла. Небольшой выход до 2 с (бывает у коротких сур) подрезается до конца файла;
- **аяты не совпадают с изданием.** Номера аятов MP3Quran не покрывают все аяты суры нашего
  `madani-hafs` или идут не по порядку;
- **риваят другой.** Риваят MP3Quran (`rewaya`, например «حفص عن عاصم») должен совпадать
  с риваятом издания Корана записи. Чтения «المصحف المجود» считаются Хафсом.

Формат и привязка. MP3Quran отдаёт по каждой суре строки `{ayah, start_time, end_time}` в мс
(и разметку страниц, которую мы не берём). Аяты нумеруются как в Мединском мусхафе: в
аль-Фатихе басмала — аят 1, в других сурах басмала звучит до аята 1 и отдельного аята
не имеет. Мы приводим разметку к виду таймкодов Quran.Foundation:

- аят 1 начинается с 0 мс, поэтому басмала звучит вместе с ним;
- каждый аят длится до начала следующего: паузы MP3Quran около 20 мс закрываются,
  наложения обрезаются;
- хвост файла после последнего аята остаётся без разметки.

Всё сохраняется одной неизменяемой `AudioTimingVersion`:

- `source_name="MP3Quran ayat_timing"`;
- `source_version="api-v3-read-<id>"`;
- версия `mp3quran-<id>`, следующие импорты — `mp3quran-<id>-2`;
- SHA-256 канонической разметки.

Импорт берёт только суры без таймкодов. Когда в запись «только Аудио» докладывают новые суры,
повторный импорт добавит таймкоды только им. Запись «только для вкладки «Аудио»» и с полными
таймкодами в Мусхаф не попадает: для этого снимите этот флаг.

Проверено 25.10.2026 на Идрисе Абкаре (`read=12`). Все 114 файлов на проде совпадают
с MP3Quran по размеру и MD5. Но таймкоды «Ясин» (сура 36) у MP3Quran размечены по другой
записи: последний аят кончается на 1129 с, а файл длится 1060 с. Поэтому импорт для этой
записи сейчас откажет. Тест `test_ya_sin_timed_on_another_recording_stops_the_import`
хранит эти данные.

### Quran.Foundation import and refresh

Credentials хранятся только в backend environment: `QF_CLIENT_ID`, `QF_CLIENT_SECRET`,
`QF_ENV=prelive|production`. Команда ниже получает метаданные и проверенные таймкоды,
привязывает их к активной Quran edition и публикует внешние треки только для streaming:

```bash
python manage.py sync_quran_foundation_audio \
  --reciter-id 6 --reciter-id 7 --reciter-id 12 \
  --all-surahs \
  --content-version 2026.08.21-production \
  --publish
```

Полный каталог совместимых chapter-reciter выбирается автоматически. Команда выполняется
последовательно, проверяет каждую суру и внешний `Content-Length`, не скачивает MP3 и может
безопасно продолжиться после прерывания:

```bash
python manage.py sync_quran_foundation_audio \
  --all-reciters --all-surahs --confirm-full-catalog --resume \
  --edition madani-hafs \
  --content-version 2026.08.25-production \
  --publish
```

На полной production-проверке 25 августа 2026 года опубликованы 18 из 21 chapter-reciter:
2 052 surah tracks и 112 248 ayah segments. Provider resources `161`, `168` и `173` исключены
из-за некорректных диапазонов времени. Команда намеренно завершает такой проход с ненулевым
кодом, но сохраняет все полностью проверенные recitations; повторный запуск с `--resume`
пропускает их. Валидатор не ослабляется из-за upstream-ошибки.

Ayah-by-ayah recitations — отдельный официальный каталог: его IDs нельзя передавать в chapter
endpoints. Iqro хранит все 6 236 URL каждого source, сгруппированные в 114 строк по суре, и
возвращает их отдельным API. Полный sync выполняется одной командой:

```bash
python manage.py sync_quran_foundation_ayah_audio --edition madani-hafs
```

Production-проверка синхронизировала 12/12 resources: 1 368 chapter groups и 74 832 ayah audio
URL. Для каждого source проверены первый и последний MP3 через bounded `HEAD` — 24/24 успешно.
Разрешены только HTTPS origins `verses.quran.foundation` и `mirrors.quranicaudio.com`, реально
возвращённые production API. Файлы не проксируются, не копируются и не разрешены для offline.

`--surah` можно повторять; `--all-surahs` импортирует все 114 сур. Если оба параметра
отсутствуют, пилот импортирует только суру 1 и не показывается публичным клиентам.
Параметры `--surah` и `--all-surahs` взаимоисключающие.
Каждая повторная ручная публикация должна получать новую immutable `--content-version`.
Перед сохранением внешнего track importer всегда сверяет `Content-Length` обычным bounded
`HEAD` на allowlisted Quran.Foundation audio host. Наблюдаемый размер имеет приоритет над
`file_size` metadata: реальный staging probe обнаружил такое расхождение для source reciter `7`.

После полного импорта включите автоматическую проверку в backend environment:

```dotenv
QF_AUDIO_SYNC_ENABLED=true
QF_AYAH_AUDIO_SYNC_ENABLED=true
QF_AYAH_AUDIO_EDITION=madani-hafs
QF_AUDIO_REFRESH_DAYS=5
```

Celery Beat ежедневно запускает `audio.sync_quran_foundation`. Свежие каталоги
пропускаются, но успешная проверка каждого опубликованного QF-чтеца выполняется не реже
заданного интервала (допустимо 1–6 дней). Для доступных ресурсов используется официальный
QF Content Sync с сохранённым checkpoint; для chapter-reciter, которому не соответствует
Content Sync resource, выполняется полная сверка 114 сур. При изменении создаётся новая
immutable-версия, а прежняя атомарно переводится в `withdrawn`.

Отдельная задача `audio.sync_quran_foundation_ayah_catalog` раз в семь дней повторно получает
12 полных списков, проверяет точное множество verse keys активной Hafs edition и CDN samples,
а затем атомарно заменяет только изменившиеся source. Некорректный или неполный source сразу
становится недоступен публичному API.

Ручная проверка тем же механизмом:

```bash
python manage.py refresh_quran_foundation_audio --force
```

Согласно Developer Terms, сохранённые QF metadata необходимо обновлять не реже одного
раза в семь дней, если не используется отдельное разрешение или Content Sync. Ошибка
обновления не публикует частичный каталог: задача повторяется с exponential backoff, а
счётчик и безопасный код последней ошибки доступны в Django Admin.

#### Таймкоды должны подходить к файлу

Импорт и refresh читают реальную длину каждого MP3 по первым кадрам (два bounded `Range`
запроса: ID3-заголовок, затем Xing/Info/VBRI или CBR-расчёт), а не по metadata QF.
Последний аят может закончиться не позже чем через 3 с после конца файла (паддинг
энкодера), а неразмеченный хвост файла — не длиннее 120 с (тишина, дуа). Иначе таймкоды
относятся к другой записи суры: воспроизведение аята начнётся с середины и уйдёт в соседний
аят. Такая recitation не импортируется (`QuranFoundationTimelineMismatchError`).
Ежедневный refresh в этом случае оставляет опубликованную версию, пишет предупреждение
`quran_foundation_timeline_mismatch` в лог и код `timeline_mismatch` в состояние sync —
это не считается сбоем и не откатывает исправленные таймкоды.

Декабрь 2026: QF Content API отдаёт таймкоды старой записи для chapter-reciter `174`
(Ясир ад-Дусари: конец разметки на 3–8 с позже файла, 3:17 = 366.7–381.2 с вместо
363.5–379.4 с) и `158` (Али Джабер: таймкоды Саада аль-Гамиди). Публичный API quran.com
для тех же файлов отдаёт правильные таймкоды — все 114 сур проходят проверку длины. Новая
версия с ними публикуется командой (старая переводится в `withdrawn`):

```bash
python manage.py retime_quran_foundation_recitation --reciter-id 174 --reciter-id 158
```

Метаданные, URL и размер файла по-прежнему берутся из QF Content API; из quran.com
берутся только `timestamps`, и только если там тот же `audio_url`. `AudioTimingVersion`
такой версии называется `Quran.com chapter audio timestamps`. Приложение и сайт берут
новую версию через каталог (кэш приложения — 1 ч), сегменты старой версии не переиспользуются.

У других QF-чтецов часть сур размечена не по своему файлу. Длина ловит грубые случаи
(сура 4 у ас-Судайса, 2 у Абдул-Басита, 74 у аль-Аджми, 10/17/59 у аш-Шатри); остальные
найдены проверкой по звуку: начало аята должно попадать в паузу чтеца (окно ±5 с, RMS по
25 мс, пауза ≥150 мс; промах — дальше 0,8 с от паузы). У quran.com там те же данные. Такие
суры берутся у MP3Quran — у того же чтеца, файл вместе со своей разметкой
(`--mp3quran-surah RECITER:SURAH[,SURAH...]:READ`, только чтения Хафс с
`cdn.mp3quran.net`). Сура заменяется, только если у QF не меньше 3 промахов из 15 точек, а у
MP3Quran — не больше 1 (или на 3 меньше, чем у QF). В коротких сурах 78–114 чтецы часто
соединяют аяты без паузы, и обе разметки дают одинаковые «промахи» — их не трогаем.
Новая версия переносит планы заучивания со старой (`revision + 1`), чтобы установленные
приложения не просили выбрать чтеца заново.

Декабрь 2026, полный список (QF-чтец → суры → чтение MP3Quran). Все пары проверены
по звуку и проходят проверку длины:

```bash
python manage.py retime_quran_foundation_recitation \
  --reciter-id 174 --reciter-id 158 \
  --mp3quran-surah 3:3,4,5,28,29,86:54 \
  --mp3quran-surah 2:2:53 \
  --mp3quran-surah 19:47,74:5 \
  --mp3quran-surah 4:10,17,59:4 \
  --mp3quran-surah 7:37,78,82:123 \
  --mp3quran-surah 9:13:112 \
  --mp3quran-surah 10:92:31 \
  --mp3quran-surah 5:3,4,6,7,8,9,10,11,12,13,14,15,16,17,19,20,21,22,23,25,27,29,30,33,34,35,36,37,38,40,41,42,43,44,45,46,47,51,52,53,54,55,56,68,69,70,74,75,77,79,83:89
```

У ар-Рифаи (`5`) разметка QF систематически начинается примерно на 1 с раньше паузы,
поэтому заменены 51 сура. У аль-Хусари, муаллим (`12`), сура 67 уходит на 1–1,6 с, но
у MP3Quran нет муаллима — оставлено. Чтецы MP3Quran со сломанными сурами без другого
источника исправляются так, как описано ниже: в таких сурах играется сура целиком.

#### Суры без таймкодов у чтецов MP3Quran

`mp3quran_timings.WITHHELD_SURAHS` — папка MP3Quran → суры, где таймкоды MP3Quran от другой
записи (аудит декабря 2026): разметка выходит за файл или оставляет минуты без аятов, либо
начала аятов не попадают в паузы чтеца. Другого источника нет, поэтому импорт таймкодов
эти суры пропускает, а уже опубликованные записи перевыпускаются без них:

```bash
python manage.py withhold_mp3quran_surah_timings          # что изменится
python manage.py withhold_mp3quran_surah_timings --apply  # новая версия, старая — withdrawn
```

Новая версия (`<дата>-untimed`) копирует треки, файлы и остальные таймкоды; планы
заучивания переходят на неё. Записи с файлами в нашем бакете команда не трогает
(ключи объектов уникальны). Список в декабре 2026: аль-Муса 17; ан-Нуфайс 2; Давуд Хамза 5;
Хасан Салих 23, 24, 42–44, 55–58, 62, 66; аль-Асири 9, 10; Сананкуа 12; Халид аль-Мухана 3,
67; аль-Банна 6; аз-Замиль 3, 31; Абдулкарим 4, 41; ат-Таблави 39; Мустафа Исмаил 7, 16, 69;
Юсуф бин Нух 3, 4.

2 декабря 2026 владелец решил убрать эти 13 записей из Мусхафа и Заучивания целиком: после
`--apply` им включено «только Аудио» (`listening_only`, то же, что галочка в админке; вернуть
можно там же). Во вкладке «Аудио» они звучат как раньше. Поэтому сейчас ни у одной записи с
аятами нет сур из `coverage.untimed_surah_numbers`, и подсказка «играет вся сура» нигде не
появляется; механизм остаётся для будущих случаев.

## CDN contract

Значение `PUBLIC_AUDIO_BASE_URL` указывает на origin/CDN. Для production CDN обязан
быть явно задан HTTPS URL и поддерживать:

- `GET`, `HEAD`, `Accept-Ranges: bytes`;
- `206 Content-Range` и `416` для некорректного диапазона;
- фактически наблюдаемый strong `ETag`, сохранённый отдельно от SHA-256, а также
  `Last-Modified`, `Content-Length` и сохранённый в rendition audio MIME;
- `Cache-Control: public, max-age=31536000, immutable` для versioned assets;
- CORS для web origins и expose headers `Accept-Ranges`, `Content-Length`,
  `Content-Range`, `ETag`, `Last-Modified`;
- `Content-Disposition: inline` и `X-Content-Type-Options: nosniff`.

API-флаги `range_supported` и `immutable` описывают обязательный delivery contract, а не
результат runtime-пробы CDN. `ops/media/contract.py` отдельно проверяет этот contract в staging
перед публикацией и фиксирует наблюдаемый ETag в JSON evidence.

## Офлайн-загрузка клиента

Если `offline_download_allowed=true`, клиент:

1. скачивает во временный файл и возобновляет через `Range` + `If-Range`;
2. при смене ETag удаляет несовместимую частичную загрузку;
3. после завершения проверяет `bytes` и SHA-256;
4. атомарно переименовывает файл только после полной проверки;
5. никогда не отмечает повреждённый или усечённый файл как установленный.

Общий каталог `download-packages` с отзывом, зависимостями и пакетами full/juz будет
следующим отдельным модулем. Текущий срез уже позволяет безопасно скачать конкретную суру и отдаёт офлайн-манифест
декламации (`/recitations/{uuid}/offline-manifest`).

Web-клиент строит repeat/range queue по проверенным сегментам, поддерживает учебные паузы,
скорость, sleep timer, сохраняет текущий курсор при browser pause/waiting и использует Media
Session API в пределах возможностей браузера. Это не является гарантией OS background
playback: после закрытия вкладки или приложения воспроизведение может остановиться.

Flutter отдельно отвечает за background playback, media notification, lock screen controls,
native audio focus/interruption handling и восстановление очереди. Telegram Mini App
гарантирует только foreground playback, пока жив WebView; backend не обещает воспроизведение
после закрытия Telegram.
