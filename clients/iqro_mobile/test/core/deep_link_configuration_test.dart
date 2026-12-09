import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/app/router.dart';
import 'package:iqro_mobile/features/dua/dua_repository.dart';

void main() {
  test('Dua links use the stable collection identity', () {
    const entry = DuaEntry(
      id: '0192d920-4cb5-7e72-9a4d-000000000007',
      sourceNumber: 7,
      collection: 'hisn-al-muslim',
      categoryTitle: 'Morning',
      arabicText: 'دعاء',
      meaning: '',
      transliteration: '',
      repetitions: 1,
      sourceLabel: '',
    );

    expect(duaEntryRoute(entry), '/dua/hisn-al-muslim/7');
    expect(isDuaEntryId(entry.id), isTrue);
    expect(isDuaEntryId('waking-up'), isFalse);
  });

  test('Android accepts custom and verified HTTPS Dua links', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, contains('android:name="android.intent.action.VIEW"'));
    expect(manifest, contains('android:name="flutter_deeplinking_enabled"'));
    expect(manifest, contains('android:scheme="iqro"'));
    expect(manifest, contains('android:host="open"'));
    expect(manifest, contains('android:host="iqro.forum"'));
    expect(manifest, contains('android:pathPrefix="/dua/"'));
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      expect(manifest, contains('android:pathPrefix="/$locale/dua/"'));
      expect(manifest, contains('android:path="/$locale/salah"'));
      expect(manifest, contains('android:pathPrefix="/$locale/salah/"'));
      expect(manifest, contains('android:path="/$locale/courses"'));
      expect(manifest, contains('android:pathPrefix="/$locale/courses/"'));
      expect(manifest, contains('android:path="/$locale/quiz"'));
      expect(manifest, contains('android:pathPrefix="/$locale/quiz/"'));
      expect(manifest, contains('android:path="/$locale/quran"'));
      expect(manifest, contains('android:pathPrefix="/$locale/quran/"'));
    }
    expect(RegExp(r'android:autoVerify="true"').allMatches(manifest).length, 1);
  });

  test('localized web Dua links normalize to cold mobile routes', () {
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      expect(
        normalizeLocalizedDuaDeepLink(
          Uri.parse('https://iqro.forum/$locale/dua/hisn-al-muslim/7'),
        ),
        '/dua/hisn-al-muslim/7',
      );
      expect(
        normalizeLocalizedDuaDeepLink(
          Uri.parse(
            'https://iqro.forum/$locale/dua/hisn-al-muslim/categories/morning',
          ),
        ),
        '/dua/hisn-al-muslim/categories/morning',
      );
      expect(
        normalizeLocalizedDuaDeepLink(
          Uri.parse('https://iqro.forum/$locale/dua/waking-up'),
        ),
        '/dua/waking-up',
      );
    }
    expect(
      normalizeLocalizedDuaDeepLink(
        Uri.parse('https://iqro.forum/fr/dua/hisn-al-muslim/7'),
      ),
      isNull,
    );
  });

  test('every site Dua address opens its own app route', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final router = createRouter(onboardingComplete: true);
    addTearDown(router.dispose);
    const routes = <String, String>{
      'dua': '/dua',
      'dua/hisn-al-muslim/7': '/dua/:collection/:sourceNumber',
      'dua/hisn-al-muslim/categories/027-morning':
          '/dua/:collection/categories/:category',
      'dua/waking-up': '/dua/:id',
      // Topic cards were read as du'a number 0 of a «topics» collection.
      'dua/topics/morning': '/dua/topics/:topic',
      'dua/topics/evening': '/dua/topics/:topic',
      'dua/topics/no-such-topic': '/dua/topics/:topic',
    };
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      routes.forEach((site, route) {
        final path = normalizeLocalizedDuaDeepLink(
          Uri.parse('https://iqro.forum/$locale/$site'),
        );
        expect(path, '/$site');
        final match = router.configuration.findMatch(Uri.parse(path!));
        expect(match.fullPath, route, reason: site);
      });
    }
    expect(
      router.configuration
          .findMatch(Uri.parse('/dua/topics/morning'))
          .pathParameters,
      <String, String>{'topic': 'morning'},
    );
  });

  test('localized web Salah links normalize to course routes', () {
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      expect(
        normalizeLocalizedSalahDeepLink(
          Uri.parse('https://iqro.forum/$locale/salah'),
        ),
        '/salah',
      );
      expect(
        normalizeLocalizedSalahDeepLink(
          Uri.parse('https://iqro.forum/$locale/salah/fajr'),
        ),
        '/salah/lesson/fajr',
      );
      expect(
        normalizeLocalizedSalahDeepLink(
          Uri.parse('https://iqro.forum/$locale/salah/fajr#fajr.r1.ruku'),
        ),
        '/salah/lesson/fajr/step/fajr.r1.ruku',
      );
      expect(
        normalizeLocalizedSalahDeepLink(
          Uri.parse('https://iqro.forum/$locale/salah/fajr#step=fajr.r1.ruku'),
        ),
        '/salah/lesson/fajr/step/fajr.r1.ruku',
      );
      expect(
        normalizeLocalizedSalahDeepLink(
          Uri.parse('https://iqro.forum/$locale/salah/fajr?step=fajr.r1.ruku'),
        ),
        '/salah/lesson/fajr/step/fajr.r1.ruku',
      );
    }
    expect(
      normalizeLocalizedSalahDeepLink(Uri.parse('/salah/lesson/fajr')),
      isNull,
    );
    expect(
      normalizeLocalizedSalahDeepLink(
        Uri.parse('https://iqro.forum/fr/salah/fajr'),
      ),
      isNull,
    );
  });

  test('localized web course links normalize to course routes', () {
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      expect(
        normalizeLocalizedCoursesDeepLink(
          Uri.parse('https://iqro.forum/$locale/courses'),
        ),
        '/courses',
      );
      expect(
        normalizeLocalizedCoursesDeepLink(
          Uri.parse('https://iqro.forum/$locale/courses/ramadan'),
        ),
        '/courses/ramadan',
      );
      expect(
        normalizeLocalizedCoursesDeepLink(
          Uri.parse('https://iqro.forum/$locale/courses/ramadan/intention'),
        ),
        '/courses/ramadan/intention',
      );
    }
    expect(normalizeLocalizedCoursesDeepLink(Uri.parse('/courses')), isNull);
    expect(
      normalizeLocalizedCoursesDeepLink(
        Uri.parse('https://iqro.forum/fr/courses/ramadan'),
      ),
      isNull,
    );
    expect(
      normalizeLocalizedCoursesDeepLink(
        Uri.parse('https://iqro.forum/ru/courses/ramadan/intention/extra'),
      ),
      isNull,
    );
  });

  test('localized web quiz links normalize to quiz routes', () {
    for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
      expect(
        normalizeLocalizedQuizDeepLink(
          Uri.parse('https://iqro.forum/$locale/quiz'),
        ),
        '/quiz',
      );
      expect(
        normalizeLocalizedQuizDeepLink(
          Uri.parse('https://iqro.forum/$locale/quiz/uraza-1'),
        ),
        '/quiz/uraza-1',
      );
    }
    expect(normalizeLocalizedQuizDeepLink(Uri.parse('/quiz')), isNull);
    expect(
      normalizeLocalizedQuizDeepLink(
        Uri.parse('https://iqro.forum/fr/quiz/uraza-1'),
      ),
      isNull,
    );
    expect(
      normalizeLocalizedQuizDeepLink(
        Uri.parse('https://iqro.forum/ru/quiz/uraza-1/extra'),
      ),
      isNull,
    );
  });

  test('iOS accepts the IQRO scheme and declares the production domain', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final entitlements = File(
      'ios/Runner/Runner.entitlements',
    ).readAsStringSync();
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();

    expect(plist, contains('<string>iqro</string>'));
    expect(plist, contains('<key>FlutterDeepLinkingEnabled</key>'));
    expect(entitlements, contains('<string>applinks:iqro.forum</string>'));
    expect(
      RegExp(
        r'CODE_SIGN_ENTITLEMENTS = Runner/Runner\.entitlements;',
      ).allMatches(project).length,
      3,
    );
  });

  test('shared ayah links open the reader at that ayah', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final router = createRouter(onboardingComplete: true);
    addTearDown(router.dispose);
    const cases = <String, String>{
      'quran/madani-hafs/surah/87/ayah/5': '/reader/87?ayah=5',
      'quran/madani-hafs/surah/87/ayah/1': '/reader/87',
      'quran/madani-hafs/surah/2': '/reader/2',
      'quran?surah=36&ayah=12': '/reader/36?ayah=12',
      'quran?surah=36': '/reader/36',
      'quran': '/app?tab=1',
      'quran/search': '/quran-search',
      'quran/search?q=%D0%BC%D0%B8%D0%BB%D0%BE%D1%81%D1%82%D1%8C+%D0%B8':
          '/quran-search?q=%D0%BC%D0%B8%D0%BB%D0%BE%D1%81%D1%82%D1%8C+%D0%B8',
      'quran/madani-hafs': '/app?tab=1',
      'quran/madani-hafs/surah/115': '/app?tab=1',
      'quran/madani-hafs/surah/2/ayah/999': '/reader/2',
    };
    for (final prefix in const <String>['', 'ru/', 'en/', 'ar/', 'tr/']) {
      cases.forEach((site, route) {
        final path = normalizeLocalizedQuranDeepLink(
          Uri.parse('https://iqro.forum/$prefix$site'),
        );
        expect(path, route, reason: '$prefix$site');
        final match = router.configuration.findMatch(Uri.parse(path!));
        expect(match.matches, isNotEmpty, reason: path);
      });
    }
    expect(
      router.configuration
          .findMatch(Uri.parse('/reader/87?ayah=5'))
          .pathParameters,
      <String, String>{'surah': '87'},
    );
    // App routes and other site pages are left alone.
    for (final path in const <String>[
      '/reader/2?ayah=5',
      '/app?tab=1',
      '/mushaf?page=3',
      '/quran-search?q=x',
      '/ru/dua/waking-up',
      '/fr/quran/madani-hafs/surah/1',
    ]) {
      expect(normalizeLocalizedQuranDeepLink(Uri.parse(path)), isNull);
    }
  });
}
