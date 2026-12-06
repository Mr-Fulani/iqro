# IQRO 1.0.23: «Что нового» для Google Play и App Store

Android — код сборки 25, iPhone — сборка 12 (обе из main `174932f8`, 06.12.2026). Один выпуск для двух магазинов. Вошли PR #384–#390, #392–#396.

Сборка iPhone сделана на Xcode 27 с iOS 27 SDK: этого Apple требует с апреля 2027 (предупреждение ITMS-90725). Минимальная iOS по-прежнему 15.

Перед сборкой новые экраны проверены на эмуляторе Android; на Redmi и iPhone не проверялись (телефон не был подключён). Владелец 06.12.2026 сказал собирать и отправлять.

## Google Play

Вставляется в поле «Примечания к выпуску» Play Console целиком, с языковыми метками (не больше 500 знаков на язык).

```
<ru-RU>
• Курс таджвида: главы и короткие объяснения простыми словами
• Карточки таджвида в Мусхафе: понятные названия и цвета
• Проверка чтения: повтор слова и возврат на пару слов назад — не ошибка
• «Коран»: название суры открывает «Быстрый переход» — к аяту, джузу, хизбу или странице
• Время намаза: метод Диянет (Турция); метод по умолчанию — по стране
• «Поделиться» аятом или дуа: арабский текст, смысл и ссылка
• Небо на главной: на закате и рассвете — солнце, луна ночью
</ru-RU>
<en-US>
• Tajweed course: chapters and short explanations in plain words
• Tajweed cards in the Mushaf: clear names and colours
• Recitation check: repeating a word or going a few words back is not a mistake
• Quran: tap the surah name for "Quick jump" to an ayah, juz, hizb or page
• Prayer times: Diyanet (Türkiye) method; the default method follows your country
• Sharing an ayah or dua: Arabic text, meaning and a link
• Home sky: the sun at sunset and dawn, the moon at night
</en-US>
<ar>
• دورة التجويد: فصول وشروح قصيرة بكلمات بسيطة
• بطاقات التجويد في المصحف: أسماء وألوان واضحة
• التحقق من التلاوة: تكرار الكلمة أو الرجوع بضع كلمات ليس خطأ
• «القرآن»: اسم السورة يفتح «انتقال سريع» إلى آية أو جزء أو حزب أو صفحة
• مواقيت الصلاة: طريقة ديانت (تركيا)، والطريقة الافتراضية بحسب البلد
• مشاركة آية أو دعاء: النص العربي والمعنى والرابط
• سماء الصفحة الرئيسية: الشمس عند الغروب والفجر، والقمر ليلًا
</ar>
<tr-TR>
• Tecvid kursu: bölümler ve sade sözlerle kısa açıklamalar
• Mushaf'ta tecvid kartları: anlaşılır adlar ve renkler
• Okuma kontrolü: kelimeyi tekrarlamak veya birkaç kelime geri dönmek hata sayılmaz
• «Kur'an»: sure adı «Hızlı geçiş»i açar — ayete, cüze, hizbe veya sayfaya
• Namaz vakitleri: Diyanet (Türkiye) yöntemi; varsayılan yöntem ülkeye göre
• Ayet veya dua paylaşımı: Arapça metin, anlam ve bağlantı
• Ana ekrandaki gökyüzü: gün batımında ve şafakta güneş, gece ay
</tr-TR>
```

## App Store (iPhone)

Поле «Что нового в этой версии», для каждого языка своё: строки Google Play выше плюс строки ниже.

Русский:

```
• Если для вашего места принят другой метод расчёта, приложение один раз предложит перейти
• Пятничные напоминания: видно, когда придёт ближайшее
• Приложение сообщает, когда доступна новая версия
• Исправлено: при «Поделиться» заголовок шёл дважды; пятничный «последний час» мог не прийти
```

English:

```
• If your place usually uses another calculation method, the app offers to switch, once
• Friday reminders: see when the next one comes
• The app tells you when a new version is available
• Fixed: a shared ayah or dua repeated its title; the Friday "last hour" reminder could be missed
```

العربية:

```
• إذا كانت لمكانك طريقة حساب معتادة أخرى، يقترح التطبيق الانتقال إليها مرة واحدة
• تذكيرات الجمعة: يظهر موعد التذكير القادم
• التطبيق يخبرك عند توفر إصدار جديد
• إصلاح: تكرار العنوان عند المشاركة، وتذكير «آخر ساعة» يوم الجمعة قد لا يصل
```

Türkçe:

```
• Bulunduğunuz yer için başka bir hesaplama yöntemi kullanılıyorsa uygulama bir kez geçmeyi önerir
• Cuma hatırlatmaları: sıradakinin ne zaman geleceği görünür
• Yeni sürüm çıktığında uygulama haber verir
• Düzeltildi: paylaşımda başlık iki kez çıkıyordu; cuma «son saat» hatırlatması gelmeyebiliyordu
```

Знака ﷺ в текстах нет, заменять нечего.

## После одобрения магазинами

В админке «Объявления → Последняя версия приложения»: Android — 25. Поле iPhone поднимать только со следующим выпуском (плашка обновления есть в приложении начиная с 1.0.23).

Отправлено 06.12.2026: App Store — версия 1.0.23 со сборкой 12 на проверке (выпуск вручную); Google Play — код 25 на проверке, полное внедрение, управляемая публикация выключена (выйдет сразу после одобрения). AAB в черновик перетащил владелец.
