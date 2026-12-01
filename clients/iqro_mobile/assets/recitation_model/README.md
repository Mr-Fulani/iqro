# Модель проверки чтения вслух

Что слушает чтеца на Android и iPhone (README приложения, раздел «Проверка чтения вслух»):

- `model-int8.onnx` — модель [Hisnlabs/tajweed-v2](https://huggingface.co/Hisnlabs/tajweed-v2), Apache-2.0
  (`LICENSE-Apache-2.0.txt`), файл `onnx/model-int8.onnx` (sha256
  `79cca1a2fc7ef81e325a3071a5f26cfec69203ef2c63177549065cdc1022c373`) с одной правкой: веса двух свёрток
  (ConvInteger) записаны как uint8, а не int8 (`tool/recitation_model/uint8_conv_weights.py`). Без неё
  ONNX Runtime 1.20, которая стоит на iPhone, модель не открывает, и iPhone слушал распознаванием Apple.
  Правка точная: на Android (1.32) ответы модели те же до бита. Итог — sha256
  `c110085f1d7d5fb7f7e645ace3a954723600ddca1e5bd389c0cf5a013ac07e83`. Что модель открывается в версиях
  ONNX Runtime обоих приложений, проверяет CI (`tool/recitation_model/opens_in_runtime.py`). Построена на
  `tarteel-ai/whisper-base-ar-quran` (Apache-2.0) и разметке `obadx/muaalem-model-v3_2` (MIT).
- `expected.json` — ожидаемые звуки каждого аята (для каждого слова — и при слитном чтении, и при остановке
  на нём; звуки только одного из вариантов помечены необязательными) и места гунны и мадда муттасыль; строится
  `tool/recitation_model/build_table.py` движком правил модели (`imam.py`) и `quran-transcript` (MIT).
  Имала в 11:41 записана так, как её слышит модель (кясра и долгий «и»); протяжный «й» буквы ‘айн в 19:1 и
  42:2 местом гунны не считается (`docs/recitation-on-device-spike/out/12_imala_ayn.txt`).
- `mel_filters.bin` — 80 мел-фильтров Whisper (тот же скрипт).
- `LICENSE-onnxruntime.txt` — лицензия ONNX Runtime (MIT), которая исполняет модель; сама библиотека —
  зависимость Gradle `com.microsoft.onnxruntime:onnxruntime-android`, на iOS — `ios/onnxruntime-c.podspec`.

Лицензии показываются в приложении: «Настройки» → «Лицензии». Совпадение таблицы с текстом на экране по
всем аятам проверяет `test/features/recitation_model_table_test.dart`.
