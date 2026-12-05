# Выпуск IQRO Mobile

## Инварианты

- Сборка всегда привязана к конкретному Git commit и версии, заданной ключами
  `--build-name`/`--build-number` (строка `version` в `pubspec.yaml` при выпуске не меняется).
- Local debug и production используют один код без flavors, но разные обязательные
  compile-time значения.
- Keystore, пароли и `android/key.properties` не хранятся в Git и не копируются на
  backend-сервер.
- Apple certificates, provisioning profiles и App Store Connect credentials также не
  хранятся в Git.
- Перед публикацией обязательны `make mobile-check` и production release compile
  соответствующей платформы.

## Local debug APK

```bash
make mobile-check
cd clients/iqro_mobile
adb reverse tcp:8000 tcp:8000
flutter build apk --debug \
  --dart-define=APP_ENV=local \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Результат: `clients/iqro_mobile/build/app/outputs/flutter-apk/app-debug.apk`.
Debug APK предназначен только для ручной проверки на устройстве и обращается к
локальному backend.

## Android signing

Upload keystore хранится вне репозитория. Локальный файл
`clients/iqro_mobile/android/key.properties` содержит четыре ссылки на секреты:

```properties
storeFile=/absolute/protected/path/iqro-upload.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Gradle прерывает конфигурацию, если файл существует, но поле пустое или keystore не
найден. Значения нельзя печатать в CI log. Для Google Play предпочтителен Play App
Signing: IQRO хранит upload key, а ключ подписи приложения защищает Google.

## Production AAB

```bash
make mobile-check
make mobile-android-production
```

Результат: `clients/iqro_mobile/build/app/outputs/bundle/release/app-release.aab`.
Команда явно закрепляет `APP_ENV=production`, API `https://iqro.forum` и публичную
страницу загрузки. Release без этих значений не получает рабочую конфигурацию.
Идентификаторы Firebase для статистики берутся из `config/firebase.json`
(`--dart-define-from-file`, см. `docs/analytics.md`); сборка без них не спрашивает
согласие и ничего не отправляет.

Перед загрузкой в Play Console:

1. убедиться, что Git-дерево чистое и записать commit SHA;
2. взять следующую версию и код сборки и передать их ключами `--build-name=<версия>
   --build-number=<код>` (`make mobile-android-production` их не задаёт — команда с ключами
   есть в `docs/release/google-play.md`, раздел 3);
3. пройти сценарии первого запуска, чтения, аудио, offline, аккаунта и напоминаний на
   тестовой сборке;
4. выполнить production compile и сохранить mapping/symbol artifacts рядом с релизом;
5. проверить подпись AAB в защищённом release-контуре;
6. выпустить сначала во internal testing, затем staged rollout;
7. откатывать публикацию через Play Console или новым build number — уже опубликованный
   version code повторно использовать нельзя.

## CI

`.github/workflows/mobile.yml` использует Flutter 3.41.4 и Java 17. Он проверяет:

- неизменяемый `pubspec.lock`;
- Dart format и сгенерированные RU/EN/AR/TR локализации;
- `flutter analyze` и все unit-тесты;
- Gradle wrapper JAR и distribution SHA-256;
- arm64 debug APK (`APP_ENV=local`);
- production release AAB compile без доступа к release secrets.

Подписанная iOS-публикация — отдельный ручной workflow `.github/workflows/ios-release.yml`;
для Android такого workflow нет, AAB собирается и подписывается локально.

## iPhone и iPad compile-check

```bash
make mobile-ios-config-check
make mobile-ios-production
```

Target поддерживает iOS/iPadOS 15+ (этого требует Firebase) и bundle ID `forum.iqro.app`. Команда собирает
неподписанное приложение для проверки кода, CocoaPods, background modes и production
API. Для установки на устройство потребуется полный Xcode, Apple Developer Team и
development provisioning profile.

CI использует образ GitHub `xcode-27`, Xcode 27.2 и iOS 27 SDK: с апреля 2027 года Apple
принимает новые iOS/iPadOS-сборки только из Xcode 27+ с iOS/iPadOS 27 SDK (предупреждение
ITMS-90725). Локальный compile на более старом Xcode не доказывает готовность к App Store.

## Подписанный Apple-релиз

Порядок — в [`docs/release/app-store.md`](../../../docs/release/app-store.md): шаги
в Apple Developer и App Store Connect (разделы 1–6), значения для GitHub (раздел 7), сборка
и TestFlight (раздел 8), выпуск вместе с Android (раздел 13), устройство workflow (раздел 14).
Проверка на iPhone — по [`docs/release/ios-testflight-checklist.md`](../../../docs/release/ios-testflight-checklist.md).

Xcode на Mac не нужен: ручной workflow `iOS release` из `main` подставляет Team ID из
переменной `APPLE_TEAM_ID`, подписывает Release вручную и загружает сборку в App Store
Connect. Сборка из TestFlight и уходит на проверку Apple. dSYM — артефакт запуска на 30 дней.

Signing assets передаются только через protected CI secrets/keychain. Обычный Mobile CI
никогда не подписывает и не загружает приложение.
