# IQRO 1.0.23: «Что нового» для Google Play и App Store

Android — код сборки 25, iPhone — сборка 9. Один выпуск для двух магазинов. Вошли PR #384–#390.

Сборка iPhone впервые сделана на Xcode 27 с iOS 27 SDK: этого Apple требует с апреля 2027 (предупреждение ITMS-90725). Минимальная iOS по-прежнему 15.

Состояние на 05.12.2026:

- iPhone: сборка 9 из `main` `1fb91890` загружена в TestFlight (Xcode 27.2, iOS SDK 27.2, в журнале загрузки предупреждений ITMS нет). На проверку в App Store не отправлена.
- Android: код 25 ещё не собран — по слову владельца отложен вместе с проверкой на Redmi.

## Google Play

Вставляется в поле «Примечания к выпуску» Play Console целиком, с языковыми метками.

```
<ru-RU>
• «Коран» и арабский текст: название суры вверху открывает «Быстрый переход» — к аяту, джузу, хизбу или странице
• Время намаза: метод Диянет (Турция); метод по умолчанию — по стране
• Если для вашего места принят другой метод, приложение один раз предложит перейти
• «Поделиться» аятом или дуа: арабский текст, смысл и ссылка
• Новый текст приглашения в IQRO
• Пятничные напоминания: видно, когда придёт ближайшее
</ru-RU>
<en-US>
• Quran and Arabic text: tap the surah name at the top for "Quick jump" to an ayah, juz, hizb or page
• Prayer times: Diyanet (Türkiye) method; the default method now follows your country
• If your place usually uses another method, the app offers to switch, once
• Sharing an ayah or dua: Arabic text, meaning and a link
• New invitation text for IQRO
• Friday reminders: see when the next one comes
</en-US>
<ar>
• «القرآن» والنص العربي: اسم السورة في الأعلى يفتح «انتقال سريع» إلى آية أو جزء أو حزب أو صفحة
• مواقيت الصلاة: طريقة ديانت (تركيا)، والطريقة الافتراضية بحسب البلد
• إذا كانت لمكانك طريقة معتادة أخرى، يقترح التطبيق الانتقال إليها مرة واحدة
• مشاركة آية أو دعاء: النص العربي والمعنى والرابط
• نص دعوة جديد إلى إقرأ
• تذكيرات الجمعة: يظهر موعد التذكير القادم
</ar>
<tr-TR>
• «Kur'an» ve Arapça metin: üstteki sure adı «Hızlı geçiş»i açar — ayete, cüze, hizbe veya sayfaya
• Namaz vakitleri: Diyanet (Türkiye) yöntemi; varsayılan yöntem artık ülkeye göre
• Bulunduğunuz yer için başka bir yöntem kullanılıyorsa uygulama bir kez geçmeyi önerir
• Ayet veya dua paylaşımı: Arapça metin, anlam ve bağlantı
• Yeni IQRO davet metni
• Cuma hatırlatmaları: sıradakinin ne zaman geleceği görünür
</tr-TR>
```

## App Store (iPhone)

Поле «Что нового в этой версии», для каждого языка своё: строки Google Play выше плюс две строки ниже.

- Русский: `• Приложение сообщает, когда доступна новая версия` и `• Исправлено: при «Поделиться» заголовок шёл дважды; пятничный «последний час» мог не прийти`
- English: `• The app tells you when a new version is available` and `• Fixed: a shared ayah or dua repeated its title; the Friday "last hour" reminder could be missed`
- العربية: `• التطبيق يخبرك عند توفر إصدار جديد` و `• إصلاح: تكرار العنوان عند المشاركة، وتذكير «آخر ساعة» يوم الجمعة قد لا يصل`
- Türkçe: `• Yeni sürüm çıktığında uygulama haber verir` ve `• Düzeltildi: paylaşımda başlık iki kez çıkıyordu; cuma «son saat» hatırlatması gelmeyebiliyordu`

Знака ﷺ в текстах нет, заменять нечего.

## Проверка перед сборкой

На Redmi (тестовая копия «IQRO тест»). На 05.12.2026 не проверялось: телефон не был подключён.

- [ ] «Коран»: название суры открывает «Быстрый переход»; аят, джуз, хизб, руб аль-хизб, страница
- [ ] «Коран»: другая сура открывается заново; значка Мусхафа в шапке нет
- [ ] Чистый арабский текст: то же меню
- [ ] Намаз: Диянет в списке методов, отметка «рекомендуется здесь»
- [ ] Намаз: вопрос «Перейти / Оставить как есть» один раз при методе «Всемирная исламская лига»
- [ ] «Поделиться IQRO»: новый текст приглашения
- [ ] «Поделиться» аятом и дуа: арабский текст, смысл, ссылка
- [ ] Уведомления: строка «Ближайшее: …» под пятничными напоминаниями

Только на iPhone, проверяется в TestFlight (сборка 9):

- [ ] Плашка «Доступна новая версия» (после того как в админке номер сборки iPhone станет больше 9)
- [ ] Пятничное напоминание «последний час» приходит
- [ ] «Поделиться» аятом или дуа в Telegram: заголовок не повторяется

## После одобрения магазинами

В админке «Объявления → Последняя версия приложения»: Android — 25, iPhone — 9.
