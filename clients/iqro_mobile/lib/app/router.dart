import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/design_system/iqro_widgets.dart';
import '../core/widgets/home_widget_routes.dart';
import 'audio_navigation_boundary.dart';
import '../features/account/account_screen.dart';
import '../features/account/devices_screen.dart';
import '../features/announcements/news_screen.dart';
import '../features/calendar/hijri_calendar_screen.dart';
import '../features/courses/course_catalog_screen.dart';
import '../features/courses/course_home_screen.dart';
import '../features/courses/course_lesson_screen.dart';
import '../features/audio/player_screen.dart';
import '../features/audio/reciter_launch_screen.dart';
import '../features/dua/dua_repository.dart';
import '../features/dua/dua_screen.dart';
import '../features/feedback/feedback_models.dart';
import '../features/feedback/feedback_screen.dart';
import '../features/favorites/favorites_screen.dart';
import '../features/memorization/memorization_screen.dart';
import '../features/notes/notes_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/prayer/prayer_screen.dart';
import '../features/prayer/prayer_calendar_screen.dart';
import '../features/quran/mushaf_screen.dart';
import '../features/quran/next_surah.dart';
import '../features/quran/quran_search_screen.dart';
import '../features/quran/reader_page_turn.dart';
import '../features/quiz/quiz_catalog_screen.dart';
import '../features/quiz/quiz_screen.dart';
import '../features/quran/reader_screen.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/names/names_screen.dart';
import '../features/salah/salah_home_screen.dart';
import '../features/salah/salah_lesson_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/offline_storage_screen.dart';
import '../features/share/share_screen.dart';
import '../features/tajweed_course/tajweed_course_home_screen.dart';
import '../features/tajweed_course/tajweed_lesson_screen.dart';
import '../features/tajweed_course/tajweed_practice_screen.dart';
import 'app_shell.dart';

const _supportedWebLinkLocales = <String>{'ru', 'en', 'ar', 'tr'};

String? normalizeLocalizedDuaDeepLink(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.length < 2 ||
      !_supportedWebLinkLocales.contains(segments.first) ||
      segments[1] != 'dua') {
    return null;
  }
  return Uri(
    path: '/${segments.skip(1).join('/')}',
    query: uri.hasQuery ? uri.query : null,
    fragment: uri.hasFragment ? uri.fragment : null,
  ).toString();
}

/// Web `/{locale}/salah/{lesson}#{step}` maps to `/salah/lesson/{lesson}/step/{step}`.
/// The site also accepts `#step=…` and `?step=…`.
String? normalizeLocalizedSalahDeepLink(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length < 2 ||
      segments.length > 3 ||
      !_supportedWebLinkLocales.contains(segments.first) ||
      segments[1] != 'salah') {
    return null;
  }
  if (segments.length == 2) return '/salah';
  final lesson = '/salah/lesson/${Uri.encodeComponent(segments[2])}';
  var step = Uri.decodeComponent(uri.fragment);
  if (step.startsWith('step=')) step = step.substring(5);
  if (step.isEmpty) step = uri.queryParameters['step'] ?? '';
  return step.isEmpty ? lesson : '$lesson/step/${Uri.encodeComponent(step)}';
}

/// Web `/{locale}/courses`, `/{locale}/courses/{course}` and
/// `/{locale}/courses/{course}/{lesson}` are the same routes without the locale.
String? normalizeLocalizedCoursesDeepLink(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length < 2 ||
      segments.length > 4 ||
      !_supportedWebLinkLocales.contains(segments.first) ||
      segments[1] != 'courses') {
    return null;
  }
  return '/${segments.skip(1).join('/')}';
}

/// Web `/{locale}/quiz` and `/{locale}/quiz/{quiz}` are the same routes without the locale.
String? normalizeLocalizedQuizDeepLink(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length < 2 ||
      segments.length > 3 ||
      !_supportedWebLinkLocales.contains(segments.first) ||
      segments[1] != 'quiz') {
    return null;
  }
  return '/${segments.skip(1).join('/')}';
}

/// Web Quran addresses open the reader: `/{locale}/quran/{mushaf}/surah/{n}`
/// (and its `/ayah/{k}`) or the site reader's `/{locale}/quran?surah=n&ayah=k`
/// open surah n at ayah k; `/{locale}/quran/search?q=…` opens the search with
/// that query; the other Quran pages open the Quran tab. The locale may be
/// left out, as in the site's own redirects.
String? normalizeLocalizedQuranDeepLink(Uri uri) {
  var segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isNotEmpty &&
      _supportedWebLinkLocales.contains(segments.first)) {
    segments = segments.skip(1).toList();
  }
  if (segments.isEmpty || segments.first != 'quran') return null;
  int? number(String? value, int max) {
    final parsed = int.tryParse(value ?? '');
    return parsed != null && parsed >= 1 && parsed <= max ? parsed : null;
  }

  String reader(int surah, int? ayah) => ayah == null || ayah <= 1
      ? '/reader/$surah'
      : '/reader/$surah?ayah=$ayah';
  if (segments.length == 2 && segments[1] == 'search') {
    final query = uri.queryParameters['q']?.trim() ?? '';
    return query.isEmpty
        ? '/quran-search'
        : '/quran-search?q=${Uri.encodeQueryComponent(query)}';
  }
  if (segments.length >= 4 && segments[2] == 'surah') {
    final surah = number(segments[3], 114);
    if (surah == null) return '/app?tab=1';
    final ayah = segments.length >= 6 && segments[4] == 'ayah'
        ? number(segments[5], 286)
        : null;
    return reader(surah, ayah);
  }
  if (segments.length == 1) {
    final surah = number(uri.queryParameters['surah'], 114);
    if (surah != null) {
      return reader(surah, number(uri.queryParameters['ayah'], 286));
    }
  }
  return '/app?tab=1';
}

GoRouter createRouter({required bool onboardingComplete}) {
  return GoRouter(
    initialLocation: onboardingComplete ? '/app' : '/onboarding',
    // Flutter can deliver the same native URL independently of home_widget.
    // Both entry points must resolve to the same canonical in-app route.
    redirect: (context, state) =>
        homeWidgetRoute(state.uri) ??
        normalizeLocalizedDuaDeepLink(state.uri) ??
        normalizeLocalizedSalahDeepLink(state.uri) ??
        normalizeLocalizedCoursesDeepLink(state.uri) ??
        normalizeLocalizedQuizDeepLink(state.uri) ??
        normalizeLocalizedQuranDeepLink(state.uri),
    routes: <RouteBase>[
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => OnboardingScreen(
          replay: state.uri.queryParameters['replay'] == '1',
        ),
      ),
      GoRoute(path: '/plan', redirect: (context, state) => '/app?tab=2'),
      GoRoute(
        path: '/app',
        builder: (context, state) {
          final index =
              int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return AudioNavigationBoundary(
            section: index == 1
                ? AudioNavigationSection.quran
                : AudioNavigationSection.other,
            child: AppShell(initialIndex: index),
          );
        },
      ),
      GoRoute(
        path: '/reader/:surah',
        pageBuilder: (context, state) {
          final surah = int.tryParse(state.pathParameters['surah'] ?? '') ?? 1;
          final child = AudioNavigationBoundary(
            section: AudioNavigationSection.quran,
            child: ReaderScreen(
              // `replace` keeps the page: another surah is a reader of its
              // own, with none of the place and translations of the one left.
              key: ValueKey<int>(surah),
              surah: surah,
              initialAyah:
                  int.tryParse(state.uri.queryParameters['ayah'] ?? '') ?? 1,
              savesReadingPlace:
                  state.uri.queryParameters['from'] != 'bookmark',
            ),
          );
          // The end of a surah opens the next one rising from below.
          if (state.extra == NextSurahTransition.routeExtra) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              name: state.name,
              child: child,
              transitionDuration: const Duration(milliseconds: 450),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) =>
                      NextSurahTransition(animation: animation, child: child),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            name: state.name,
            child: child,
          );
        },
      ),
      GoRoute(
        path: '/quran-search',
        builder: (context, state) => AudioNavigationBoundary(
          section: AudioNavigationSection.quran,
          child: QuranSearchScreen(
            // Another link is another search, not the one already typed.
            key: ValueKey<String>(state.uri.queryParameters['q'] ?? ''),
            initialQuery: state.uri.queryParameters['q'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/mushaf',
        pageBuilder: (context, state) {
          final child = AudioNavigationBoundary(
            section: AudioNavigationSection.quran,
            child: MushafScreen(
              initialPageIsPhysical:
                  state.uri.queryParameters['layout'] == 'physical',
              initialPage:
                  int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1,
              surah:
                  int.tryParse(state.uri.queryParameters['surah'] ?? '') ?? 1,
              ayah: int.tryParse(state.uri.queryParameters['ayah'] ?? '') ?? 1,
              savesReadingPlace:
                  state.uri.queryParameters['from'] != 'bookmark',
            ),
          );
          // A swipe from the text turns the Mushaf page in from the right.
          if (state.extra == ReaderPageTurn.routeExtra) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              name: state.name,
              child: child,
              transitionDuration: const Duration(milliseconds: 450),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) =>
                      ReaderPageTurn(
                        animation: animation,
                        hinge: ReaderPageHinge.right,
                        child: child,
                      ),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            name: state.name,
            child: child,
          );
        },
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) => const PlayerScreen(),
      ),
      GoRoute(
        path: '/audio/reciter/:id',
        builder: (context, state) => ReciterLaunchScreen(
          reciterId: state.pathParameters['id'] ?? '',
          autoplay: state.uri.queryParameters['play'] == '1',
        ),
      ),
      GoRoute(path: '/news', builder: (context, state) => const NewsScreen()),
      GoRoute(
        path: '/after-prayer',
        builder: (context, state) =>
            const AppShell(initialIndex: 2, child: AfterPrayerScreen()),
      ),
      GoRoute(
        path: '/prayer',
        builder: (context, state) => AppShell(
          // More opens it with ?tab=4, so its own tab stays lit, not Home.
          initialIndex:
              int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
          child: PrayerScreen(
            openQibla: state.uri.queryParameters['qibla'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/prayer/calendar',
        builder: (context, state) => const PrayerCalendarScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const HijriCalendarScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/memorization',
        builder: (context, state) => const AudioNavigationBoundary(
          section: AudioNavigationSection.memorization,
          child: MemorizationScreen(),
        ),
      ),
      GoRoute(
        path: '/dua',
        builder: (context, state) => const AudioNavigationBoundary(
          section: AudioNavigationSection.dua,
          child: DuaScreen(),
        ),
      ),
      // Before `/dua/:collection/:sourceNumber`, which would read the topic
      // as a du'a number.
      GoRoute(
        path: '/dua/topics/:topic',
        builder: (context, state) => AudioNavigationBoundary(
          section: AudioNavigationSection.dua,
          child: DuaScreen(initialTopic: state.pathParameters['topic']),
        ),
      ),
      GoRoute(
        path: '/dua/:collection/:sourceNumber',
        builder: (context, state) {
          final entry = state.extra;
          return AudioNavigationBoundary(
            section: AudioNavigationSection.dua,
            child: DuaEntryRouteScreen(
              collection: state.pathParameters['collection'] ?? '',
              sourceNumber:
                  int.tryParse(state.pathParameters['sourceNumber'] ?? '') ?? 0,
              initialEntry: entry is DuaEntry ? entry : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/dua/:collection/categories/:category',
        builder: (context, state) => AudioNavigationBoundary(
          section: AudioNavigationSection.dua,
          child: DuaScreen(
            initialCollection: state.pathParameters['collection'],
            initialCategory: state.pathParameters['category'],
          ),
        ),
      ),
      GoRoute(
        path: '/dua/:id',
        builder: (context, state) {
          final entry = state.extra;
          final id = state.pathParameters['id'] ?? '';
          if (!isDuaEntryId(id)) {
            return AudioNavigationBoundary(
              section: AudioNavigationSection.dua,
              child: DuaScreen(initialCategory: id),
            );
          }
          return AudioNavigationBoundary(
            section: AudioNavigationSection.dua,
            child: DuaEntryRouteScreen(
              entryId: id,
              initialEntry: entry is DuaEntry ? entry : null,
            ),
          );
        },
      ),
      GoRoute(path: '/names', builder: (context, state) => const NamesScreen()),
      GoRoute(
        path: '/salah',
        builder: (context, state) => const AudioNavigationBoundary(
          section: AudioNavigationSection.salah,
          child: SalahHomeScreen(),
        ),
      ),
      GoRoute(
        path: '/salah/lesson/:slug',
        builder: (context, state) => AudioNavigationBoundary(
          section: AudioNavigationSection.salah,
          child: SalahLessonScreen(
            lessonSlug: state.pathParameters['slug'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/salah/lesson/:slug/step/:step',
        builder: (context, state) => AudioNavigationBoundary(
          section: AudioNavigationSection.salah,
          child: SalahLessonScreen(
            lessonSlug: state.pathParameters['slug'] ?? '',
            stepSlug: state.pathParameters['step'],
          ),
        ),
      ),
      // The course has no section of the audio boundary: its clips belong
      // to the lesson, which stops them when it is left or covered.
      GoRoute(
        path: '/tajweed',
        builder: (context, state) => const TajweedCourseHomeScreen(),
      ),
      GoRoute(
        path: '/tajweed/practice',
        builder: (context, state) => const TajweedPracticeScreen(),
      ),
      GoRoute(
        path: '/tajweed/lesson/:slug',
        builder: (context, state) =>
            TajweedLessonScreen(lessonSlug: state.pathParameters['slug'] ?? ''),
      ),
      GoRoute(
        path: '/tajweed/lesson/:slug/step/:step',
        builder: (context, state) => TajweedLessonScreen(
          lessonSlug: state.pathParameters['slug'] ?? '',
          stepSlug: state.pathParameters['step'],
        ),
      ),
      GoRoute(
        path: '/courses',
        builder: (context, state) => const CourseCatalogScreen(),
      ),
      GoRoute(
        path: '/courses/:course',
        builder: (context, state) =>
            CourseHomeScreen(courseSlug: state.pathParameters['course'] ?? ''),
      ),
      GoRoute(
        path: '/courses/:course/:lesson',
        builder: (context, state) => CourseLessonScreen(
          courseSlug: state.pathParameters['course'] ?? '',
          lessonSlug: state.pathParameters['lesson'] ?? '',
        ),
      ),
      GoRoute(
        path: '/quiz',
        builder: (context, state) => const QuizCatalogScreen(),
      ),
      GoRoute(
        path: '/quiz/:quiz',
        builder: (context, state) =>
            QuizScreen(quizSlug: state.pathParameters['quiz'] ?? ''),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(path: '/notes', builder: (context, state) => const NotesScreen()),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: '/devices',
        builder: (context, state) => const DevicesScreen(),
      ),
      GoRoute(
        path: '/feedback',
        builder: (context, state) => const FeedbackScreen(),
      ),
      GoRoute(
        path: '/feedback/:publicId',
        builder: (context, state) => FeedbackTicketScreen(
          publicId: state.pathParameters['publicId'] ?? '',
          initialTicket: state.extra is FeedbackTicket
              ? state.extra as FeedbackTicket
              : null,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/offline-storage',
        builder: (context, state) => const OfflineStorageScreen(),
      ),
      GoRoute(path: '/share', builder: (context, state) => const ShareScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(context.l10n.networkError, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/app'),
                child: const Text('IQRO'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
