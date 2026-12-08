# IQRO на iPhone: инструкция владельцу

Что сделать, чтобы IQRO вышло в App Store: вступить в программу Apple, подготовить подпись,
получить первую сборку на свой iPhone через TestFlight и заполнить анкеты. Xcode на Mac не
нужен: сборка идёт в GitHub.

- Что проверить на iPhone — [ios-testflight-checklist.md](ios-testflight-checklist.md).
- Тексты страницы App Store — [app-store-listing.md](app-store-listing.md).
- Android — [google-play.md](google-play.md).

Сверено 27.11.2026: сайты Apple (developer.apple.com, справка App Store Connect, App Review
Guidelines в редакции 16.10.2026) и код `main` `a1c7b7ce`. Разделы 9–11 обновлены 30.11.2026 по
коду `main` `15c636c3`. Состояние выпуска, решения и «Что мешает выпуску» — на 08.12.2026: в App
Store вышла 1.0.23 (12), на проверке Apple 1.0.24 (13) из `main` `1ac12a54`.

Как читать:

- **жирным** — кнопки и поля. На сайтах Apple и в приложении Apple Developer — по-английски
  (если сайт у вас по-русски, названия другие, порядок тот же); на iPhone, в TestFlight и
  на Mac — по-русски;
- 🔶 — нужно ваше решение;
- «сессии» — сессии Claude, которые сейчас правят код для iPhone.

## Ваши шаги по порядку

| Шаг | Что | Время | Раздел |
|---|---|---|---|
| 1 | Вступить в Apple Developer Program, 99 $ в год | 20 мин и ожидание Apple, обычно до суток | [1](#1-вступить-в-apple-developer-program) |
| 2 | Прислать Team ID в чат и попросить доступ к ключам API | 5 мин и ожидание Apple | [2](#2-team-id--прислать-в-чат) |
| 3 | Группа и два App ID с возможностями | 15 мин | [3](#3-группа-и-два-app-id) |
| 4 | Сертификат и два профиля | 30 мин | [4](#4-сертификат-и-два-профиля) |
| 5 | Ключ App Store Connect API | 10 мин | [5](#5-ключ-app-store-connect-api) |
| 6 | Запись приложения в App Store Connect | 10 мин | [6](#6-приложение-в-app-store-connect) |
| 7 | 8 значений в GitHub | 15 мин | [7](#7-восемь-значений-в-github) |
| 8 | Первая сборка и TestFlight на iPhone | 30 мин и 1,5–2 ч проверки | [8](#8-первая-сборка-и-testflight) |
| 9 | Анкеты App Store Connect | около 1 ч | [9](#9-анкеты-app-store-connect) |
| 10 | Цена, страны и устройства | 10 мин | [10](#10-цена-страны-и-устройства) |
| 11 | Снимки и отправка на проверку | 30 мин и 1–2 дня Apple | [11](#11-снимки-и-отправка-на-проверку) |

Шаги 1–11 **сделаны**: IQRO в App Store с 07.12.2026 (1.0.23 (12)). Для каждого следующего
выпуска нужны только разделы 11 (страница версии и отправка) и 13 (порядок выпуска).

Файлы, которые вы скачаете в шагах 4–5 (`.p12` с паролем, два профиля, `.p8`), положите
в заблокированную заметку «IQRO Apple», как ключ загрузки Google Play. В git и в чат они
не попадают.

## Ваши решения

| # | Вопрос | Рекомендация | Когда нужно |
|---|---|---|---|
| Р1 | iPad: только iPhone или iPhone и iPad | **решено 27.11.2026: только iPhone** — ваш ответ. iPad можно добавить позже, убрать нельзя (раздел 10) | — |
| Р2 | Самая старая iOS, на которой работает IQRO | **решено 27.11.2026: остаётся 15.0** (iPhone 6s и новее), чтобы IQRO работал на любых iPhone. iOS 15 на устройстве не проверить: TestFlight требует iOS 16 | — |
| Р3 | Азан сквозь «Не беспокоить», «Сон» и другие режимы фокусирования (Time Sensitive, в русской iOS — «неотложные уведомления») | **решено 27.11.2026: да**, только для азана ко времени намаза; возможность у App ID — в разделе 3, до профилей. На Android азан в «Не беспокоить» тоже молчит, так что это сверх Android | — |
| Р4 | США: оставлять ли витрину | **решено 30.11.2026: убрать пока** — снять **United States** в списке стран (раздел 10). Кода проверки возраста (Declared Age Range) нет; вернуть США можно позже без новой сборки, когда код появится | — |
| Р5 | ЕС: «трейдер» или «не трейдер» | **решено 30.11.2026: не трейдер** — **This is not a trader account** (раздел 10). Контакты на странице не публикуются | — |
| Р6 | Sentry (отчёты об ошибках) | **решено 30.11.2026: нет**, на iPhone и Android. Секрет `MOBILE_SENTRY_DSN` не задаём; в App Privacy **Crash Data** не отмечать. Падения видно в TestFlight, если тестировщик отправит отчёт (раздел 12) | — |
| Р7 | Номер версии iOS | как у Android; в App Store **1.0.23 (12)**, на проверке **1.0.24 (13)**. Номер сборки в скобках у iPhone свой | — |
| Р8 | Mac и Apple Vision Pro | **не выпускать**: там IQRO не проверяли (раздел 10) | до отправки |
| Р9 | Объявления в приложении на iPhone | просмотреть ленту в админке, снять отметку iPhone у новостей Android | до раздачи сборки |
| Р10 | 🔶 App Privacy: отмечать ли «Sensitive Info» (у Apple сюда входят и религиозные убеждения) | **не отмечать**: о вере приложение не спрашивает, а закладки, план и прогресс уже указаны как данные пользователя (раздел 9) | до отправки |
| Р11 | 🔶 Кто запускает сборку и сколько кругов TestFlight | Claude запускает по вашему «собирай»; одна сборка-кандидат и не больше одного круга исправлений (раздел 13) | до первой сборки |

## Что мешает выпуску

На 08.12.2026.

| Версия | Android | iPhone |
|---|---|---|
| 1.0.23 | 1.0.23 (25) в Google Play с 06.12.2026 | 1.0.23 (12) в App Store с 07.12.2026, **Ready for Distribution** (`READY_FOR_SALE`) |
| 1.0.24 | 1.0.24 (26) загружена в рабочую версию, полное внедрение, отправлена на проверку 08.12.2026 | 1.0.24 (13) отправлена на проверку 08.12.2026, **Waiting for Review** |

1.0.24 собрана из `main` `1ac12a54` (PR #397–#407), «Что нового» — [notes-1.0.24.md](notes-1.0.24.md).
iPhone 1.0.24 (13) собрал workflow `ios-release.yml` (запуск 48094604266). В App Store Connect
создана версия 1.0.24, «Что нового» на ru, en-US, ar-SA и tr, выбрана сборка 13, выпуск —
вручную (**Manually release this version**). Страницы App Store Connect 08.12.2026 отвечали
ошибкой 500, поэтому заявка отправлена через API (раздел 11, «Если App Store Connect не
открывается»). Сервер iqro.forum обновлён до `1ac12a54` 08.12.2026, после резервной копии вне
сервера.

Осталось:

| # | Что | Кто | Нужно для | Статус |
|---|---|---|---|---|
| 1 | Одобрение Google | Google | Android 1.0.24 | ждёт проверки. Управляемая публикация выключена: после одобрения Google опубликует выпуск сам |
| 2 | Одобрение Apple | Apple | iPhone 1.0.24 | **Waiting for Review**. После одобрения статус — **Pending Developer Release**, дальше **Release This Version** (раздел 11) |
| 3 | Админка «Объявления → Последняя версия приложения»: Android — 26, iPhone — 13 | владелец | плашка обновления | после одобрения; iPhone — только когда у 1.0.24 статус **Ready for Distribution** (раздел 13). Сейчас `api/v1/app/release` отдаёт 25 / 0 |
| 4 | Проверка чтения вслух на телефоне: исправление зависания из сборки 37 (#405) | владелец | — | не проверено: телефон был выключен. Известно: после двух ошибок подряд плашка может стоять около 20 с; обойти — коснуться слова |

Всё идёт одним выпуском: iPhone вместе с Android (раздел 13).

## Что уже готово

| Что | Состояние |
|---|---|
| Сборка в GitHub | обычная проверка собирает iOS без подписи на образе `xcode-27` с Xcode 27.2 (iOS SDK 27.2: Apple требует iOS 27 SDK с апреля 2027) и гоняет 2 нативных теста. Последний прогон на `main` зелёный (26.11). Идёт только при изменениях в приложении |
| Подпись и загрузка | workflow **iOS release** и ручная подпись Release работают: им собраны все сборки в TestFlight и App Store, последняя — 1.0.24 (13), запуск 48094604266 |
| Идентификаторы | `forum.iqro.app`, виджеты `forum.iqro.app.PrayerTimesHomeWidget`, группа `group.forum.iqro.app.widgets` — в проекте и в коде одинаковые |
| Значок и заставка | полный набор значков, 1024×1024 без прозрачности; заставка с печатью на бежевом фоне |
| Разрешения | строки геопозиции («Всегда» не спрашиваем), микрофона, распознавания речи и «Фото» на 4 языках |
| Уведомления | учтён предел iOS — 64 запланированных уведомления, это около 8 дней вперёд; push не нужен |
| Звук в фоне | режим `audio`: чтение идёт с погашенным экраном. Режим `fetch` объявлен, но задача пустая — решает сессия ios-audio-adhan |
| Шифрование | `ITSAppUsesNonExemptEncryption = false`: только HTTPS. В Release нет исключений ATS |
| Манифесты приватности | у приложения и у виджета; окончательно их проверит первая загрузка (письмо Apple ITMS-91053, если чего-то не хватит) |
| Виджеты | время намаза и план чтения с пальмой; Swift собирается в CI, на iPhone не запускался |
| Ссылки | схема `iqro://` и `applinks:iqro.forum` в проекте; на сайте пути `/dua`, `/salah`, `/courses` готовы, не хватает Team ID (пункт 24) |
| Firebase | включается только с согласия, без рекламного идентификатора: окно «Разрешить отслеживание» (ATT) не нужно. Обезличенные дневные суммы для статистики уходят на сервер IQRO всегда (раздел 9) |
| Вход | только по коду из письма; кнопка Google на iPhone скрыта, поэтому «Войти с Apple» не нужен (правило 4.8, раздел 14) |
| Удаление аккаунта | в приложении, с 7 днями на отмену (правило 5.1.1(v)) |
| Пожертвования | сбор показывается только на сайте (правило 3.2.2) |
| Звуки азана | Мекка 13,8 с и Медина 20,4 с — короче предела iOS в 30 с |
| Будущее требование iOS 27 SDK | переход на сцены (UIScene) уже сделан |
| Сайт | политика конфиденциальности, контакты и источники на 4 языках |
| Тексты страницы App Store | обновлены 30.11.2026 под 1.0.20, в лимитах Apple на 4 языках, без Android и Google; «Что нового» каждой версии — в `notes-<версия>.md` |
| Проверка чтения вслух | с 1.0.20 на iPhone — модель в телефоне (слова, буквы, огласовки), распознавание Apple — запасной путь (PR #358) |
| Снимки App Store | 9 экранов × 4 языка, впереди проверка чтения вслух, курс таджвида и чтецы, 1320×2868, сняты 30.11.2026 на `main` `15c636c3` |

## 1. Вступить в Apple Developer Program

Если ещё не вступили. Проще всего — с iPhone, в приложении Apple Developer. Ему нужна
iOS 26 или новее; если на iPhone iOS старше, вступайте на сайте
https://developer.apple.com/programs/enroll/ — там платят своей картой.

Заранее, в «Настройках» iPhone → ваше имя:

- включена двухфакторная защита;
- имя и фамилия — настоящие, как в паспорте. Псевдоним нельзя: это имя будет видно
  в App Store как продавец;
- в «Оплата и доставка» есть карта на ваше имя.

Шаги. Русского языка в приложении нет, кнопки по-английски.

1. App Store → поставьте и откройте приложение **Apple Developer**.
2. Вкладка **Account** → войдите своим Apple Account. Если попросит — **Agree**.
3. **Enroll Now** → **Continue**.
4. Имя, фамилия и телефон, если спросит. Сфотографируйте паспорт: Apple считает с него
   имя и адрес и сверит их. Адрес — настоящий, без абонентского ящика.
5. **Continue** → тип **Individual** (физлицо) → соглашение программы → **Agree**.
6. **Subscribe** — **99 $ в год**, в местной валюте, где можно, иногда с налогом. Подписка
   продлевается сама. Баланс Apple Account и подарочные карты не принимаются.
7. Ждите письма о вступлении. Если через 24 часа после оплаты его нет — не платите второй
   раз, напишите в поддержку https://developer.apple.com/contact/ и укажите номер заявки
   (Enrollment ID).

Если подписку не продлить, IQRO нельзя будет скачать и обновить. У тех, кто уже поставил,
приложение продолжит работать. После продления бесплатное приложение вернётся в течение
суток.

Когда Apple обновляет соглашение, его принимаете вы — там, куда ведёт баннер: на
https://developer.apple.com/account или в App Store Connect → **Business** → **Agreements**.
Иначе пропадёт доступ к App Store Connect и не создать приложение. Налоги, банк и Paid Apps
для бесплатного приложения не нужны: они только для продаж. Статус трейдера ЕС — в том же
разделе **Business**, см. раздел 10.

## 2. Team ID — прислать в чат

1. https://developer.apple.com/account → **Membership details**.
2. **Team ID** — 10 знаков, латиница и цифры.
3. Пришлите его в чат. Он не секретный.

По нему Claude по вашему «да» задаст в GitHub переменную `APPLE_TEAM_ID` и подготовит файл
связи сайта с приложением: тогда ссылки iqro.forum будут открывать IQRO. Выкладка на
сервер — по вашему слову.

Сразу же попросите доступ к ключам API (раздел 5, шаг 2): Apple одобряет его не мгновенно.

## 3. Группа и два App ID

https://developer.apple.com/account/resources/identifiers

Имя `group.forum.iqro.app` у Apple оказалось недоступно, поэтому группа называется
`group.forum.iqro.app.widgets` (зарегистрирована 28.11.2026).

1. **+** → **App Groups** → **Continue**.
   - Description: `IQRO widgets`
   - Identifier: `group.forum.iqro.app.widgets` — приставку `group.` поле подставляет само,
     вводить нужно только `forum.iqro.app.widgets`

   **Continue** → **Register**.
2. **+** → **App IDs** → **Continue** → **App** → **Continue**.
   - Description: `IQRO`
   - Bundle ID: **Explicit**, `forum.iqro.app`
   - В **Capabilities** отметьте три:
     - **App Groups** — виджеты берут данные у приложения;
     - **Associated Domains** — ссылки iqro.forum открывают приложение;
     - **Time Sensitive Notifications** — азан ко времени намаза проходит сквозь «Не
       беспокоить», «Сон» и другие режимы фокусирования (но не сквозь беззвучный режим).
       Решено 27.11.2026 (Р3).

   **Continue** → **Register**.
3. **+** → **App IDs** → **Continue** → **App** → **Continue**.
   - Description: `IQRO widgets`
   - Bundle ID: **Explicit**, `forum.iqro.app.PrayerTimesHomeWidget`
   - В **Capabilities** — только **App Groups**.

   **Continue** → **Register**.
4. Привяжите группу к обоим App ID — это можно только после регистрации. В списке
   **Identifiers** нажмите `forum.iqro.app` → у **App Groups** кнопка **Configure** →
   отметьте `group.forum.iqro.app.widgets` → **Continue** → **Assign** → **Done** → **Save**
   (если спросит — **Confirm**). То же для `forum.iqro.app.PrayerTimesHomeWidget`.

Больше ничего не включайте: push, «Войти с Apple» и остальное не нужны. Исключение — если
по Р4 оставляете США с проверкой возраста: тогда спросите в чате до шага 4, какую ещё
возможность отметить (Declared Age Range).

Все три возможности отметьте до шага 4: профиль без Time Sensitive Notifications не подпишет
сборку, в которой есть это право. Любое изменение App ID, в том числе новая возможность,
делает его профили из шага 4 недействительными — их перевыпускают и заново кладут в GitHub,
около 15 минут.

## 4. Сертификат и два профиля

Сертификат делается на Mac, в «Связке ключей». Xcode не нужен. Пункты 1–6 ниже делайте на
одном и том же Mac: секретная половина ключа остаётся в его «Связке ключей».

**Запрос сертификата**

1. ⌘ + пробел → «Связка ключей» → Return. (В «Утилитах» её на macOS 26 нет.)
2. Меню **Связка ключей** → **Ассистент сертификации** → **Запросить сертификат у бюро
   сертификации…**
3. **E-mail пользователя** — почта вашего Apple Account, **Общее имя** — `IQRO`,
   **Адрес e-mail БС** оставьте пустым, **Запрос** — **Сохранен на диске** →
   **Продолжить** → сохраните на Рабочий стол.

**Сертификат**

4. https://developer.apple.com/account/resources/certificates → **+** → **Apple
   Distribution** → **Continue** → **Choose File** → файл с Рабочего стола → **Continue** →
   **Download**.
5. Дважды щёлкните скачанный `distribution.cer`: он встанет в «Связку ключей».
6. «Связка ключей» → вверху **Мои сертификаты** → выделите «Apple Distribution: <ваше
   имя> (<Team ID>)» → меню **Файл** → **Экспортировать объекты…** → имя
   `iqro-distribution`, место — Рабочий стол, **Формат файла** — **Обмен персональной
   информацией (.p12)** → **Сохранить** → придумайте пароль. Mac может спросить свой
   пароль — это нормально. Файл и пароль — в заметку «IQRO Apple».

**Два профиля**

7. https://developer.apple.com/account/resources/profiles → **+** → в разделе
   **Distribution** выберите **App Store Connect** → **Continue** → App ID `forum.iqro.app` →
   **Continue** → ваш сертификат → **Continue** → Provisioning Profile Name:
   `IQRO App Store` → **Generate** → **Download**.
8. Ещё раз то же для `forum.iqro.app.PrayerTimesHomeWidget`, имя `IQRO Widget App Store`.

Имена профилей вводите точно так, с пробелами: по ним их ищет проект.

Сертификат и профили действуют около года; точная дата видна в портале у каждого —
запишите её в заметку и поставьте напоминание за месяц. Сертификат не продлевается:
за месяц до срока сделайте новый (пункты 1–6), затем у каждого профиля **Edit** → отметьте
новый сертификат → **Save** (у уже недействительного профиля — **Generate**) → **Download**. В GitHub замените четыре значения:
`IOS_DISTRIBUTION_CERT_P12_BASE64`, `IOS_DISTRIBUTION_CERT_PASSWORD`, `IOS_PROFILE_APP_BASE64`,
`IOS_PROFILE_WIDGET_BASE64`. Приложение в App Store от истечения не страдает, но новую
сборку без действующих сертификата и профилей не загрузить.

## 5. Ключ App Store Connect API

С ним GitHub загружает сборку в App Store Connect.

1. https://appstoreconnect.apple.com → **Users and Access** → вкладка **Integrations**
   (откроется **App Store Connect API**).
2. Первый раз — **Request Access** → отметьте согласие с условиями → **Submit**. Apple
   рассматривает заявку не сразу и сроков не называет, поэтому сделайте это сразу после
   вступления (раздел 2). Дальше — когда доступ одобрят.
3. Вкладка **Team Keys** → **Generate API Key** (для первого ключа; потом — **+**):
   - имя: `IQRO CI`;
   - **Access**: **Admin**.

   **Generate**. Имя и роль потом не поменять — только сделать новый ключ.
4. **Download API Key** — файл `AuthKey_<Key ID>.p8`. Скачать можно **только один раз**,
   у Apple копии нет. Сразу в заметку «IQRO Apple».
5. **Key ID** — в строке ключа (наведите → **Copy Key ID**). **Issuer ID** — вверху
   страницы (**Copy**).

Почему Admin. По таблице ролей Apple загружать сборки без условий может только Admin.
App Manager — лишь с доступом к сертификатам, а у физлица такой доступ есть только у
владельца аккаунта. Справка «Upload builds» App Manager разрешает, но страницы Apple
противоречат друг другу, а Admin загрузит точно.

Ключ Admin сильный: им можно менять пользователей, сертификаты и приложения. Он лежит
только в секретах GitHub и в заблокированной заметке. Если он утёк: **Team Keys** → **Edit** → отметьте ключ →
**Revoke Key** → **Revoke**. Он сразу перестанет работать; сделайте новый и замените
в GitHub все три значения ключа.

## 6. Приложение в App Store Connect

https://appstoreconnect.apple.com → **Apps** → **+** → **New App**:

| Поле | Что вписать |
|---|---|
| Platforms | **iOS** |
| Name | `IQRO — Коран, аудио и намаз` (если занято — `IQRO: Коран, аудио и намаз`) |
| Primary Language | **Russian** |
| Bundle ID | `forum.iqro.app` из списка |
| SKU | `iqro-ios` |
| User Access | **Full Access** |

**Create**. Если Apple выпустила новое соглашение, приложение не создать, пока вы его не
примете: App Store Connect → **Business** → **Agreements** (обычно туда ведёт баннер вверху).
SKU потом не поменять; имя — до первой отправки свободно.

## 7. Восемь значений в GitHub

Workflow сборки сначала проверяет, что все 8 значений есть. Если чего-то нет, он сразу
останавливается и пишет короткие имена — они в последнем столбце. Если в сообщении
написано «section 4», значения описаны здесь, в разделе 7 (ссылку в workflow поправит
сессия ios-native).

| Имя | Что | Откуда | В сообщении об ошибке |
|---|---|---|---|
| `APPLE_TEAM_ID` | Team ID, переменная (не секрет) | шаг 2; может задать Claude | `APPLE_TEAM_ID` |
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID | шаг 5 | `API_KEY_ID` |
| `APP_STORE_CONNECT_API_ISSUER_ID` | Issuer ID | шаг 5 | `API_ISSUER_ID` |
| `APP_STORE_CONNECT_API_KEY_P8` | текст файла `AuthKey_….p8` целиком, **не** base64 | шаг 5 | `API_KEY_P8` |
| `IOS_DISTRIBUTION_CERT_P12_BASE64` | файл `iqro-distribution.p12`, в base64 | шаг 4 | `CERT_P12` |
| `IOS_DISTRIBUTION_CERT_PASSWORD` | пароль от `.p12` | шаг 4 | `CERT_PASSWORD` |
| `IOS_PROFILE_APP_BASE64` | профиль `IQRO App Store`, в base64 | шаг 4 | `PROFILE_APP` |
| `IOS_PROFILE_WIDGET_BASE64` | профиль `IQRO Widget App Store`, в base64 | шаг 4 | `PROFILE_WIDGET` |

Необязательное девятое — `MOBILE_SENTRY_DSN` — не задаём: Sentry не включаем (Р6, 30.11.2026).

Команды для Терминала на Mac (⌘ + пробел → «Терминал»): `gh` на этом Mac уже вошёл в ваш
GitHub. Значения на экран не выводятся. В первой команде `ABCDE12345` замените своим Team ID
(или пришлите его — задаст Claude). Имена файлов поправьте под свои — посмотрите их
в «Загрузках»: в именах профилей обычно подчёркивания вместо пробелов.

```bash
gh variable set APPLE_TEAM_ID --repo Mr-Fulani/iqro --body ABCDE12345
```

```bash
gh secret set APP_STORE_CONNECT_API_KEY_ID --repo Mr-Fulani/iqro
```

```bash
gh secret set APP_STORE_CONNECT_API_ISSUER_ID --repo Mr-Fulani/iqro
```

```bash
gh secret set APP_STORE_CONNECT_API_KEY_P8 --repo Mr-Fulani/iqro < ~/Downloads/AuthKey_XXXXXXXXXX.p8
```

```bash
base64 -i ~/Desktop/iqro-distribution.p12 | gh secret set IOS_DISTRIBUTION_CERT_P12_BASE64 --repo Mr-Fulani/iqro
```

```bash
gh secret set IOS_DISTRIBUTION_CERT_PASSWORD --repo Mr-Fulani/iqro
```

```bash
base64 -i ~/Downloads/IQRO_App_Store.mobileprovision | gh secret set IOS_PROFILE_APP_BASE64 --repo Mr-Fulani/iqro
```

```bash
base64 -i ~/Downloads/IQRO_Widget_App_Store.mobileprovision | gh secret set IOS_PROFILE_WIDGET_BASE64 --repo Mr-Fulani/iqro
```

Команды без файла (Key ID, Issuer ID, пароль) попросят вставить значение — вставьте и
нажмите Enter. Проверка — должно быть 7 имён и одна переменная:

```bash
gh secret list --repo Mr-Fulani/iqro
```

```bash
gh variable list --repo Mr-Fulani/iqro
```

Когда всё задано, удалите файлы `AuthKey_….p8`, `.mobileprovision`, `iqro-distribution.p12`
и запрос сертификата из «Загрузок» и с Рабочего стола: копии уже в заметке «IQRO Apple».
Удаляйте мимо Корзины: выделите файл в Finder и нажмите ⌥⌘⌫.

Можно и через сайт: GitHub → репозиторий → **Settings** → **Secrets and variables** →
**Actions**:

- `APPLE_TEAM_ID` — вкладка **Variables** → **New repository variable**. Если завести его
  секретом, workflow его не увидит;
- остальные 7 — вкладка **Secrets** → **New repository secret**. Для `.p12` и двух
  профилей сначала скопируйте base64 командой вида
  `base64 -i ~/Downloads/IQRO_App_Store.mobileprovision | pbcopy` и вставьте в поле. Для
  `.p8` скопируйте сам текст файла, без base64: `pbcopy < ~/Downloads/AuthKey_XXXXXXXXXX.p8`.

## 8. Первая сборка и TestFlight

Сборку запускают, когда в `main` слиты все правки для iPhone и вы сказали «собирай».
Обычно запускает Claude по вашему слову; можно и самому:

1. GitHub → **Actions** → **iOS release** → **Run workflow** → ветка `main`. Два поля:
   - **build_name** — версия для людей, как у следующего Android, например `1.0.17` (Р7);
   - **build_number** — номер сборки; внутри одной версии каждый следующий больше.
     Значение подскажет Claude.

   → **Run workflow**. (Поле **build_name** добавляет сессия ios-native; до её правки
   сборка ушла бы с версией 1.0.10.)
2. Сборка идёт 15–25 минут. Подписанная сборка ещё ни разу не запускалась, поэтому первый
   запуск может потребовать одной-двух правок. Если она упала, пришлите в чат ссылку на
   запуск.
3. App Store Connect → **Apps** → IQRO → вкладка **TestFlight** → **Build Uploads**. Сначала
   у загрузки статус **Processing**, потом **Complete**; о каждом шаге Apple пишет письмо.
   Сроков Apple не называет; если **Processing** дольше суток — скажите в чат.
4. Один раз создайте группу внутреннего теста: там же **+** рядом с **Internal Testing** →
   имя `IQRO` → отметьте **Enable automatic distribution** (новые сборки будут приходить
   сами) → **Create**. Затем в группе **Invite Testers** → отметьте себя → **Add**. Проверка
   Apple для внутреннего теста не нужна; в группе может быть до 100 человек из вашей
   команды App Store Connect.
5. Если сборки нет в группе, добавьте вручную: группа → **Add Builds** → сборка → **Next** →
   **Add**. Готовая к тесту сборка — в статусе **Ready to Submit** или **Testing**.
6. На iPhone поставьте из App Store приложение **TestFlight** — ему нужна iOS 16 или новее
   (так на его странице в App Store и на testflight.apple.com, проверено 27.11.2026). Откройте
   письмо-приглашение на этом iPhone → **Просмотреть в TestFlight** (в английском письме —
   View in TestFlight) → **Принять** → **Установить**. Режим разработчика не нужен.
7. Пройдите [список проверки](ios-testflight-checklist.md).

Если после загрузки придёт письмо Apple с кодом вида ITMS-91053 (не хватает строки
в манифесте приватности), перешлите его в чат и посмотрите статус в **Build Uploads**:
**Failed** или сборки нет в TestFlight — нужна новая сборка с исправленным манифестом (после
**Failed** номер сборки можно взять тот же); **Complete** — тестировать можно, манифест
исправим к следующей.

Сборка в TestFlight живёт 90 дней. Это та же сборка, что уйдёт на проверку в App Store:
пересобирать её после проверки не нужно.

**Внешний тест — по желанию**, например чтобы IQRO проверил кто-то с iPad: до 10 000 человек
по почте или общей ссылке. Нужно заполнить **TestFlight** → **Test Information**: описание
беты (**Beta App Description**), почту для отзывов (**Feedback Email**) и вход для
проверяющего, как в разделе 9. Первая сборка для внешних тестировщиков проходит проверку
Apple.

## 9. Анкеты App Store Connect

Все анкеты — в App Store Connect → **Apps** → IQRO.

### App Information

| Поле | Что выбрать |
|---|---|
| Subtitle | из [app-store-listing.md](app-store-listing.md), на каждом языке |
| Category | Primary **Reference**, Secondary **Education** |
| Content Rights | приложение показывает чужой контент — **Yes**, права есть — **Yes** |
| Age Rating | анкета ниже |

Если App Store Connect покажет анкету **Digital Goods and Services**, пришлите в чат снимок
вопроса до ответа: покупок в IQRO нет, но для ЕС выбор фиксируется на 12 месяцев.

### App Privacy

**App Privacy** → **Privacy Policy** → **Edit** → `https://iqro.forum/ru/privacy` → **Save**.
Потом **Get Started** → **Yes, we collect data from this app** → **Next** → отметьте типы
из таблицы → по каждому ответьте на вопросы → **Publish**. Отслеживание (Tracking) — **No**
у всех типов: рекламы и рекламного идентификатора нет. Ответы можно поменять позже без новой
сборки.

| Тип данных Apple | Зачем (Purpose) | Связаны с человеком (Linked) | Когда |
|---|---|---|---|
| Contact Info → Email Address | App Functionality | Yes | при входе и в обращении в поддержку |
| Location → Precise Location | App Functionality | No | по разрешению: координаты уходят на сервер только для расчёта времени намаза |
| Location → Coarse Location | Analytics | No | только с согласия на статистику: город по IP в Firebase |
| Identifiers → User ID | App Functionality | Yes | всегда: номер гостевой или полной учётной записи на сервере |
| Identifiers → Device ID | App Functionality, Analytics | Yes | всегда: ключ установки; с согласия — номер экземпляра Firebase |
| Usage Data → Product Interaction | App Functionality, Analytics | Yes | всегда: отметки «прочитано» и «закрыто» у объявлений сохраняются в учётной записи, в том числе гостевой, чтобы не показывать их снова на другом устройстве — поэтому Yes. Для статистики, без аккаунта и без данных устройства, — обезличенные дневные суммы: показы, открытия, нажатия и закрытия объявлений; открытые темы курсов, намаза, таджвида и имён Аллаха, запуск и досмотр видео, «тема изучена», «Полезно» и «Не очень». С согласия на статистику — ещё события Firebase («открыта сура», «включено аудио») |
| User Content → Customer Support | App Functionality | Yes | при обращении в поддержку |
| User Content → Other User Content | App Functionality | Yes | для синхронизации: закладки, заметки, план, прогресс; оценки курсов |
| Diagnostics → Other Diagnostic Data | App Functionality | Yes | версия приложения и iOS в обращении |
| Diagnostics → Crash Data | — | — | **не отмечать**: Sentry не включаем (Р6, 30.11.2026). Performance Data тоже не отмечать |

Не отмечать: финансы, здоровье, контакты, фото и видео, история браузера и поиска, покупки,
чувствительные данные (Sensitive Info, решение Р10), **аудио**. Голос при проверке чтения
на iPhone слушает модель внутри приложения, на самом телефоне: звук не уходит ни на сервер
IQRO, ни куда-либо ещё, и не хранится. Только если модель не запустилась, слушает служба
распознавания речи Apple (тогда iOS спрашивает и это разрешение); на сервер IQRO и тогда не
уходят ни звук, ни распознанный текст. Apple: «You are not responsible for disclosing data
collected by Apple». Сверено с кодом `main` `15c636c3` (`recitation_model/model_listener.dart`,
`reader_flow_screen.dart`) 30.11.2026.

### Age Rating

Рейтинги у Apple теперь 4+, 9+, 13+, 16+ и 18+, а в 2026 году добавились вопросы о соцсетях
(Social Media, обязательны с сентября), об обмене местоположением и знакомствах (Shared
Location, Dating and Relationships, с 16.11.2026). В анкете нового приложения они уже есть.

**General** → **App Information** → **Age Ratings** → **Set Up Age Ratings**:

1. Первый экран — флажки **In-App Controls** и **Capabilities**. Не отмечайте ни одного:
   - Parental Controls, Age Assurance — таких функций нет;
   - Unrestricted Web Access — нет: встроенный браузер открывает только 3D-сцену из самого
     приложения (ответ «да» дал бы 16+);
   - User-Generated Content — нет: заметки личные, оценки курсов видит только админ;
   - Social Media, Messaging and Chat — нет: людей между собой приложение не связывает,
     обращения видит только поддержка;
   - Shared Location — нет: координаты никому не показываются;
   - Advertising — нет.

   **Next**.
2. Разделы о содержании — везде **None** (или «нет»): нецензурная лексика, страх, алкоголь
   и табак, Dating and Relationships, медицина, Health or Wellness, откровенные темы,
   насилие, оружие, Gambling, Simulated Gambling, Loot Boxes.
3. **Contests** — **Infrequent**. Apple относит сюда и достижение личных целей, а в практике
   таджвида есть счёт и серия дней. Рейтинг остаётся 4+; «Frequent» дал бы 13+.
4. **Next** → в **Age Categories and Override** — **Not Applicable** → **Save**.
   **Made for Kids** не выбирайте: это необратимо, и в детской категории нельзя стороннюю
   аналитику (Firebase).

Ожидаемый рейтинг — **4+**. У Quran.com в App Store тоже 4+.

### Шифрование (экспорт)

Ответ уже записан в сборке: несвободного шифрования нет (`ITSAppUsesNonExemptEncryption =
false`), приложение шифрует только соединение HTTPS, а его главная задача — не шифрование.
Поэтому App Store Connect анкету о шифровании не показывает ни при первой сборке, ни потом.

Тонкость. Как типичный пример освобождённого шифрования Apple называет HTTPS средствами
самой iOS. Часть запросов IQRO идёт через стандартную TLS-библиотеку внутри Flutter. Для
такого случая таблица Apple просит французскую декларацию о шифровании, если приложение
продаётся во Франции; годовой отчёт в США для массовых приложений с 2021 года не нужен.
Большинство Flutter-приложений публикуется так же, без деклараций. Если App Store Connect
всё же покажет анкету, ничего не отвечайте — пришлите снимок вопроса в чат.

### App Review Information

На странице версии, внизу.

- **Sign-in required** — отметить. Вход у нас по коду из письма, и Apple требует дать
  проверяющему рабочий вход, который не истекает.
  - имя пользователя — адрес для проверяющего;
  - пароль — шестизначный код для него;
  - в **Notes** код не вставляют: там строка `Sign-in code: the same six digits as in the
    Password field above.` (ниже). Apple просит указать коды входа в Notes, иначе проверка
    может ждать звонка 3–5 рабочих дней; ссылка на поле пароля это закрывает.

  Вход для проверяющего готовит сессия ios-backend-site: для одного адреса сервер принимает
  постоянный шестизначный код и письмо на этот адрес не отправляет; тем же кодом
  подтверждается удаление аккаунта. Адрес и код в чат не пишут:

  1. Выберите отдельный адрес — не ваш рабочий и не адрес админа. Письма на него не придут.
  2. Получите случайный код в Терминале:
     `python3 -c "import secrets; print(f'{secrets.randbelow(10**6):06d}')"`. Если
     выпадет одна цифра шесть раз или ряд подряд вроде `123456` или `987654`, повторите:
     такой код сервер не примет.
  3. Адрес и код — в заметку «IQRO Apple» и сюда, в App Review Information (и в **Beta App
     Review Information**, если будет внешний TestFlight).
  4. На сервер их положит Claude по вашему слову командой, в которую вы сами вставите оба
     значения, — на экран и в чат они не попадут. Подробно — в `docs/app-review-sign-in.md`
     из PR сессии ios-backend-site.

  В этот аккаунт не входите с Android и не храните в нём личного: проверяющий увидит в
  списке устройств «Android», а это против правила 2.3.10.
- **Contact** — ваши имя, почта и телефон с «+» и кодом страны.
- **Notes** — по-английски:

  > IQRO is a free Quran app: Mushaf, recitations, prayer times, courses and du'a. There are
  > no purchases and no ads.
  >
  > Sign-in is optional. It only syncs bookmarks, notes, the reading plan and course progress
  > between devices. To sign in: More → Personal profile → enter the demo email → Send code →
  > type the six-digit code; no email is sent to this address. Sign-in code: the same six
  > digits as in the Password field above. The same code confirms account deletion: More →
  > Personal profile → Danger zone → Delete account.
  >
  > Microphone and speech recognition: Quran → Text → open a surah → swipe an ayah to the
  > right to open the Arabic text → tap the microphone icon in the top bar → read the notice →
  > Continue. The app follows the user's recitation, highlights the word being read and marks
  > a skipped or wrong word in red. The voice is processed on the
  > device by a model inside the app; no audio leaves the device. Only if that model cannot
  > start does Apple's speech recognition service listen instead (and only then is the speech
  > recognition permission asked). IQRO does not store recordings or send audio to its servers.
  >
  > Location (only while the app is in use) calculates local prayer times and the qibla
  > direction. A city can be chosen manually instead.
  >
  > Background audio: start a recitation (Audio → reciter → surah) and lock the screen.
  > Playback continues with lock-screen controls.
  >
  > Notifications: optional prayer reminders with a short adhan (More → Prayer times →
  > Prayer reminders). Home-screen widgets: prayer times and the daily reading plan.

  Notes сверены с кодом `main` `15c636c3` 30.11.2026: вкладки **Home**, **Quran**, **Audio**,
  **More**; на «Quran» переключатель **Text**; в «More» — **Personal profile** и **Prayer times**;
  в профиле — **Send code**, **Danger zone**, **Delete account**; на «Prayer times» — карточка
  **Prayer reminders**. Подсказка на тексте суры: «Swipe right for the Arabic text, left for the
  Mushaf». Перед микрофоном iPhone показывает окно с одной кнопкой **Continue** (правило 5.1.1).

  Если к проверке будет включена кампания приглашений (карточка «Ваши приглашения»
  в кабинете), скажите заранее. Тогда «Поделиться» отправляет события от аккаунта: допишем
  о кампании в Notes и сверим App Privacy и манифест приватности. На 27.11.2026 кампании нет.

### Что пока не нужно

- **App Accessibility** (метки доступности) — Apple пока не требует. Черновик можно
  заполнить заранее, а опубликовать — только после выхода первой версии. Отметим только то,
  что проверено на iPhone. Например, настройку iPhone «Уменьшение движения» приложение пока
  не учитывает, а у видео курсов нет субтитров.

## 10. Цена, страны и устройства

App Store Connect → IQRO → **Monetization** → **Pricing and Availability**:

1. Цена: **Price Schedule** → **Add Pricing** → ваша страна → бесплатная цена (0) →
   **Next** → **Next** → **Confirm**.
2. Страны: **App Availability** → **Set Up Availability** → **Specific Countries or
   Regions** → **Next** → отметьте все, кроме **China mainland** и **United States** (Р4)
   → **Next** → **Confirm**. В материковом Китае нужны номер ICP и отдельное
   разрешение для религиозного содержания — их у проекта нет. Позже страны меняют там же:
   **Manage** → **Manage Availability**. Изменение действует сразу, всем видно в течение
   суток. Галочка внизу списка добавляет будущие страны App Store сама — ставьте по желанию.
3. **США** — **решено 30.11.2026: убрать** (Р4), пока нет кода проверки возраста. Убрать
   один штат нельзя, только страну целиком. Почему так — ниже, на случай возврата.
   - **Оставить.** В Техасе закон SB 2420 действует для новых аккаунтов Apple с 04.06.2026:
     разработчик должен проверять возрастную группу пользователя по данным App Store и
     спрашивать согласие родителей при значимых изменениях. Apple пишет: в таких регионах
     вы обязаны проверять возраст, по закону — к юристу. Проверку приложения в App Store
     это не меняет. Нужен код с Declared Age Range от Apple: около 3–4 дней на iPhone и
     1–2 дня на Android, чтобы было одинаково. Для этого у приложения появится ещё одно
     право (Declared Age Range); вероятно, его придётся отметить и у App ID и перевыпустить
     профили. Юту и Луизиану Apple называет с мая и июля 2026 года; по сведениям юристов,
     их законы перенесены на май и июль 2027-го, а с 01.01.2027 добавляются Калифорния
     и Алабама. Без кода — правовой риск. Android 1.0.16 в Google Play уже в том же
     положении, поэтому решать лучше сразу для обеих платформ.
   - **Убрать.** Кода не нужно: снимите **United States** в списке стран. Вернуть можно
     в любой момент, новая сборка не нужна. Минус: человек с американским Apple Account не
     поставит IQRO. Начать без США проще, чем убрать их потом: кто успел поставить, тот
     продолжит получать обновления.
4. **ЕС, статус трейдера (DSA)** — **решено 30.11.2026: не трейдер** (Р5). Статус один
   на весь аккаунт: App Store Connect →
   **Business** → **Agreements** → раздел **Compliance** → у **Digital Services Act**
   кнопка **Complete Compliance Requirements**. Указать нужно, даже если ЕС убрать; если не
   указать заранее, Apple спросит при отправке приложения.
   - **This is not a trader account** (не трейдер) → **Done**. Контакты не публикуются.
     Покупателям в ЕС сообщат, что права потребителя на договор с вами не
     распространяются. Apple пишет: кто сделал приложение как хобби, без цели заработка,
     может не считаться трейдером, но решает сам разработчик. Признаки трейдера — доход от
     приложения, реклама, работа в рамках бизнеса.
   - **This is a trader account** (трейдер). На странице IQRO во всех 27 странах ЕС будут
     видны ваши адрес, телефон и почта. Apple проверит почту и телефон кодами и попросит
     документ с именем и адресом. Можно указать абонентский ящик, если приложить документ
     о нём (например, счёт).

   Статус потом можно сменить у приложения: IQRO → **General** → **App Compliance** →
   **Digital Services Act** → **Edit**. Без статуса приложение в ЕС не показывается.
5. **Mac и Apple Vision Pro** — там же снимите две отметки и нажмите **Save**:
   - **iPhone and iPad Apps on Apple Silicon Mac** → **Make this app available**;
   - **iPhone and iPad Apps on Apple Vision Pro** → **Make this app available on Apple
     Vision Pro**.

   Иначе Apple может сама выпустить IQRO и там, а там его никто не проверял. Вернуть можно
   позже.
6. **iPad** — решено: **только iPhone** (Р1). Это не переключатель в App Store Connect:
   семейство устройств задаётся в сборке, его меняет сессия ios-native. На iPad IQRO всё
   равно появится как iPhone-приложение (режим совместимости) — это нормально, исключать
   iPad не нужно. iPad можно добавить позже, а убрать нельзя: Apple не примет обновление,
   которое работает на меньшем числе устройств. Снимки iPad 13″ не нужны; на симуляторе
   iPad мы приложение один раз прогоняем, потому что проверяющий может открыть его там.

## 11. Снимки и отправка на проверку

**Снимки.** Хотя бы один, можно до 10. Если для языка своих снимков нет, App Store покажет
снимки основного языка; мы делаем на всех четырёх. Проверено при загрузке 30.11.2026: слот в
App Store Connect — **iPhone с Dynamic Island (средний дисплей)**, он принимает только
1206×2622 (или 1179×2556); наши 1320×2868 JPEG туда не подходят. Загружены те же снимки,
пересохранённые в PNG 1206×2622 (`make.py --png-1206 <папка>`, см. README набора). Снимки iPad 13″
не нужны: выпуск только для iPhone. Снимки Google Play не подходят: другой размер и строка
состояния Android. Набор на 4 языках снят 30.11.2026 на симуляторе с `main` `15c636c3`:
[app-store-screenshots](app-store-screenshots/README.md), обзор — `overview-ru.jpg` и др.;
утверждаете вы.

**Тексты.** Описание, Promotional Text и ключевые слова — из
[app-store-listing.md](app-store-listing.md), обновлены 30.11.2026: новые функции, проверка
чтения моделью в телефоне, и о статистике — как в App Privacy (обезличенные дневные суммы
уходят всегда, события Firebase — только с согласия). У первой версии «What's New» не
заполняется. Для следующих заметки Android берут без того, что есть только на Android.

**Страница версии** (App Store Connect → IQRO → версия iOS):

1. Языки: основной — русский; добавьте **English (U.S.)**, **Arabic** и **Turkish**
   (меню языка вверху справа).
2. На каждом языке вставьте из [app-store-listing.md](app-store-listing.md) описание,
   ключевые слова и Promotional Text; **Support URL** — `https://iqro.forum/ru/contacts`
   (на других языках `/en/`, `/ar/`, `/tr/`), **Marketing URL** — `https://iqro.forum`.
3. Перетащите снимки в слот **iPhone с Dynamic Island (средний дисплей)**: на каждом языке
   9 PNG 1206×2622 по порядку номеров (ru — для русского и т. д.), сделанных из
   `docs/release/app-store-screenshots/<язык>/` командой из README набора.
4. **Copyright** — `2026 Mr.Fulani (Iqro-Forum project)`.

**Отправка:**

1. App Store Connect → IQRO → версия iOS → в **Build** выберите сборку из TestFlight.
2. Проверьте, что заполнены: снимки и тексты на 4 языках, URL, Copyright, App Privacy, Age
   Rating, App Review Information, цена и страны, статус трейдера.
3. В разделе **App Store Version Release** выберите **Manually release this version**: так
   iPhone и Android выйдут в один день.
4. **Add for Review** → **Submit for Review**. Статус станет **In Review**.
5. После одобрения статус — **Pending Developer Release**. В день выпуска: версия →
   **Release This Version** → подтвердить. В App Store она появится в течение суток.

**Если App Store Connect не открывается.** 08.12.2026 страницы App Store Connect отвечали
ошибкой 500, и 1.0.24 отправили через тот же API, которым пользуется сам сайт
(`https://appstoreconnect.apple.com/iris/v1/`, в браузере со своим входом в App Store
Connect). Версия, «Что нового» и сборка уже должны быть на месте. Порядок:

1. `POST reviewSubmissions` — заявка на платформу `IOS` для приложения IQRO;
2. `POST reviewSubmissionItems` — в заявку добавляется версия (`appStoreVersion`);
3. `PATCH reviewSubmissions/<id>` с `submitted = true` — заявка уходит на проверку.

Статус версии после этого — **Waiting for Review**; в App Store Connect он виден, когда сайт
снова откроется.

Apple обычно отвечает за 1–2 дня: половину заявок проверяет меньше чем за сутки, 90 % —
меньше чем за двое. Заложите один-два круга: первые отказы чаще всего по правилу 2.1
(сбои, заглушки, нет входа для проверяющего) и по приватности.

## 12. Отчёт о сбое без Xcode

Если IQRO на iPhone закрылось само:

1. **Сразу в TestFlight.** После сбоя появится окно с предложением отправить отчёт
   разработчику. Нажмите **Поделиться**, напишите, что делали, → **Отправить**. Отчёт придёт в App
   Store Connect → IQRO → **TestFlight** → **Feedback** → **Crashes**. Там запись скачивается
   архивом (значок загрузки справа вверху) в течение 120 дней — пришлите архив в чат. Туда
   попадают только отчёты, которые отправили этой кнопкой.
2. **Если окна не было** — отчёт лежит на самом iPhone: **Настройки** →
   **Конфиденциальность и безопасность** → **Аналитика и улучшения** → **Данные Аналитики**.
   Найдите файл, который начинается с `Runner` и датой сбоя (так в сборке называется IQRO;
   у виджета — `PrayerTimesHomeWidget`, при нехватке памяти — `JetsamEvent`), откройте →
   **Поделиться** → AirDrop на Mac или «Почта». Пришлите файл в чат.
3. **Зависло, но не закрылось** — отчёта о сбое не будет. Сделайте снимок экрана →
   миниатюра слева внизу (если снимок сразу открылся на весь экран, пропустите) → **Готово**
   → **Поделиться отзывом о бета-версии** → опишите → **Отправить**. Или в TestFlight
   откройте IQRO → **Отправить отзыв о бета-версии**.
4. **Живой журнал**, если попрошу: подключите iPhone к Mac кабелем, на iPhone нажмите
   «Доверять», на Mac откройте «Консоль» (Finder → «Переход» → «Утилиты»), слева выберите
   iPhone → **Начать**. Xcode для этого не нужен.

Символы для расшифровки отчётов каждая сборка отправляет в App Store Connect и кладёт
артефактом в GitHub, где он хранится 30 дней. Поэтому файл сбоя с iPhone лучше присылать
сразу.

## 13. Порядок выпуска

Один выпуск, без промежуточных сборок.

1. Сессии доделывают правки для iPhone. Каждую проверяет автопроверка на симуляторах
   iPhone и iPad в GitHub — с видео.
2. Слияние в `main` — по вашему слову. Workflow сборки запускается только из `main`.
3. Вы говорите «собирай»: одна сборка в TestFlight, номер версии как у следующего Android.
4. Вы проходите [список проверки](ios-testflight-checklist.md) и проверку чтения вслух.
5. Если что-то видно только на iPhone — один круг исправлений и одна новая сборка.
6. «Всё хорошо» — эта же сборка уходит на проверку Apple, а Android — в Google Play.
7. После одобрения обеих — выпуск в один день.
8. Когда выпуск появился в App Store (в App Store Connect у версии статус **Ready for
   Distribution**), в админке «Объявления → Последняя версия приложения» поставить в поле
   «Последняя версия iPhone: номер сборки» его номер — число в скобках, например 9 для
   1.0.23 (9). У iPhone этот номер свой, не как у Android. Раньше не ставить: плашка отправит
   людей в App Store, где обновления ещё нет. Без этого шага iPhone о новой версии не узнает.

Если нужна правка после проверки Apple, это новая сборка с новым номером.

## 14. Для разработчика

**Как устроена сборка.** [`.github/workflows/ios-release.yml`](../../.github/workflows/ios-release.yml):
только вручную и только из `main`, образ `xcode-27`, Xcode 27.2 (iOS 27 SDK), Flutter 3.41.4, CocoaPods из
`Gemfile.lock`.

1. Проверяет переменную `APPLE_TEAM_ID` и 7 секретов, иначе останавливается.
2. Кладёт сертификат во временную связку ключей, профили — в папку Xcode, ключ API — во
   временный файл; в конце всё удаляет, даже при ошибке.
3. `flutter build ios --release --config-only` с `APP_ENV=production`,
   `API_BASE_URL=https://iqro.forum`, `config/firebase.json` и, если задан, `SENTRY_DSN`.
4. `xcodebuild archive` с `DEVELOPMENT_TEAM` из `APPLE_TEAM_ID`; Release подписывается
   вручную: `Apple Distribution`, профили `IQRO App Store` и `IQRO Widget App Store`.
5. `xcodebuild -exportArchive` с [`ios/ExportOptions.plist`](../../clients/iqro_mobile/ios/ExportOptions.plist)
   (`app-store-connect`, `destination = upload`) и ключом API: сборка сразу уходит в App Store
   Connect вместе с символами отладки.
6. dSYM — артефактом `iqro-ios-dsyms` на 30 дней. Для сборки, ушедшей в App Store, архив
   сохраняют отдельно и надолго (например, прикладывают к GitHub Release выпуска): у
   публичного репозитория артефакт живёт не больше 90 дней.

На `main` у workflow пока одно поле — `build_number`, а версию он берёт из `pubspec.yaml`
(`1.0.10`). Сессия ios-native добавляет обязательное поле `build_name` (передаётся во
`flutter build ios --build-name`, `pubspec.yaml` не меняется — как у Android). Внутри одной
версии номер сборки должен расти.
Отладочная конфигурация подписывается автоматически, обычный CI собирает Release без подписи.

**Плашка «Доступна новая версия» (с 1.0.23).** App Store ничего не сообщает установленному
приложению, поэтому iPhone сравнивает свой номер сборки (`CFBundleVersion`) с
`ios_build_number` из `GET /api/v1/app/release` — при запуске и при возврате в приложение, не
чаще раза в 30 минут. Если на сервере больше, показывается та же плашка, что на Android
(`lib/features/app_update/`), с кнопкой «Обновить в App Store»: она открывает
`itms-apps://apps.apple.com/app/id6840308908`, а если App Store не открылся — ту же страницу по
https (`lib/core/platform/app_store_update.dart`). «Позже» скрывает версию на 3 дня,
обновление остаётся первой строкой в «Ещё». 0 в админке — не проверять. Сборки до 1.0.23 поле
не читают: впервые плашку увидят на 1.0.23, когда выйдет 1.0.24. Сборка из TestFlight с
номером больше, чем в админке, ничего не показывает.

**Почему ручная подпись.** При ручной подписи облачная подпись Apple не используется, а
автоматическая подпись при архивации берёт профиль разработки, которому нужно
зарегистрированное устройство. Ручная подпись предсказуема. `-allowProvisioningUpdates` при
экспорте всё равно нужен: с ключом API xcodebuild обращается к сайту Apple и при ручной
подписи. fastlane, Xcode Cloud и Codemagic не нужны: раннеры GitHub для публичного
репозитория бесплатны. Если первый запуск упадёт, чаще всего виновато имя профиля или
профиль, созданный с другим сертификатом.

**Time Sensitive.** Ключ `com.apple.developer.usernotifications.time-sensitive` в
`Runner.entitlements` добавляют только после того, как профиль с этой возможностью окажется
в секретах: иначе подписанная сборка упадёт. Имя ключа Apple в справочнике прав не приводит
(его дают Expo и форумы), поэтому сверить его с разделом Enabled Capabilities скачанного
профиля. Уровень уведомлений (`interruptionLevel`) задаёт ios-audio-adhan.

**Вход через Google и правило 4.8.** На iPhone кнопки Google нет, вход — только
собственный, по коду из письма. Правило 4.8 делает исключение для приложений, которые
«exclusively uses your company's own account setup and sign-in systems», поэтому «Войти
с Apple» не нужен. Если включать Google на iOS, понадобятся сразу «Войти с Apple» (сервер,
приложение, сайт), iOS-клиент OAuth в Google Cloud и `GIDClientID` в Info.plist — 3–5 дней
работы плюс шаги владельца у App ID. Кто вошёл через Google на Android или сайте, на iPhone
войдёт кодом на ту же почту и попадёт в тот же аккаунт.

**После первого выпуска.**

- С апреля 2027 Apple принимает только сборки с iOS 27 SDK. Xcode 27 работает на macOS
  26.6+, поэтому CI переходит на образ `xcode-27`. Flutter при этом, судя по его списку
  изменений, придётся поднять минимум до 3.44.8 — это затронет и Android.
- Сборкам с iOS 27.1 SDK и новее с апреля 2027 нужны и снимки iPhone Duo.
- CocoaPods trunk с 02.12.2026 не принимает новые pod; опубликованные остаются, сборки
  не ломаются. Firebase закреплён поэтому.
- Подсказка об обновлении на iPhone и значок App Store на сайте — после выхода.
