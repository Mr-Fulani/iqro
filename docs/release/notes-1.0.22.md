# IQRO 1.0.22: «Что нового» для Google Play и App Store

Android — код сборки 24, iPhone — сборка 8 (обе из main `c4eef60e`, 02.12.2026). Заменяет 1.0.21 на проверке. Вошли PR #370–#377, #381, #382.

## Google Play

Вставляется в поле «Примечания к выпуску» Play Console целиком, с языковыми метками.

```
<ru-RU>
• «Ещё»: «Связаться с нами», соцсети IQRO и «Оценить IQRO»
• Все напоминания на одном экране «Уведомления»
• Пятница: напоминания о суре «Аль-Кахф», последнем часе и салавате Пророку ﷺ
• На главном экране — «Тренировка чтения» вместо «Календаря Хиджры» (он теперь в «Ещё»)
• Исправлено: у некоторых чтецов, в том числе у Ясира ад-Дусари, аят начинался не с начала
• Тафсир на группу аятов показывается один раз
• Если у чтеца в суре нет разметки аятов, играет вся сура
</ru-RU>
<en-US>
• "More": "Contact us", IQRO social networks and "Rate IQRO"
• All reminders on one "Notifications" screen
• Friday: reminders for Surah Al-Kahf, the last hour and salawat upon the Prophet ﷺ
• "Reading practice" is now on the Home screen in place of the Hijri calendar (now in "More")
• Fixed: with some reciters, including Yasser Al-Dosari, an ayah started in the middle
• A tafsir for a group of ayahs is shown once
• If a reciter has no ayah timings in a surah, the whole surah plays
</en-US>
<ar>
• «المزيد»: «تواصل معنا» وحسابات إقرأ وزر «قيّم إقرأ»
• كل التذكيرات في شاشة «الإشعارات» واحدة
• الجمعة: تذكير بسورة الكهف وآخر ساعة والصلاة على النبي ﷺ
• «تدريب التلاوة» على الشاشة الرئيسية بدلًا من التقويم الهجري (أصبح في «المزيد»)
• إصلاح: عند بعض القرّاء، ومنهم ياسر الدوسري، كانت الآية تبدأ من وسطها
• تفسير مجموعة الآيات يظهر مرة واحدة
• إذا لم يكن للقارئ توقيت للآيات في سورة، تُشغَّل السورة كاملة
</ar>
<tr-TR>
• «Daha»: «Bize ulaşın», IQRO sosyal medya hesapları ve «IQRO'yu değerlendir»
• Tüm hatırlatmalar tek «Bildirimler» ekranında
• Cuma: Kehf suresi, son saat ve Peygamber'e ﷺ salavat hatırlatmaları
• Ana ekranda Hicri takvim yerine «Okuma alıştırması» (takvim artık «Daha» bölümünde)
• Düzeltildi: Yasser ad-Dosari dahil bazı karilerde ayet ortasından başlıyordu
• Bir ayet grubu için tefsir bir kez gösterilir
• Karinin bir surede ayet zamanlaması yoksa surenin tamamı çalar
</tr-TR>
```

## App Store (iPhone)

Поле «Что нового в этой версии», для каждого языка своё: строки Google Play выше плюс первая строка ниже.

- Русский: `• Проверка чтения точнее: меньше ложных остановок`
- English: `• More accurate recitation check: fewer false stops`
- العربية: `• التحقق من التلاوة أدق: توقفات خاطئة أقل`
- Türkçe: `• Okuma kontrolü daha doğru: daha az yanlış durma`

App Store не принимает знак ﷺ в «Что нового». В App Store он заменён словами: «(да благословит его Аллах и приветствует)», «(peace and blessings be upon him)», «صلى الله عليه وسلم», «Peygamber Efendimiz'e (s.a.v.)».

Отправлено 02.12.2026: Google Play — код 24 на проверке; App Store — 1.0.21 снята с проверки, та же версия переименована в 1.0.22 со сборкой 8 и отправлена (выпуск вручную).
