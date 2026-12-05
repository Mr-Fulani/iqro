import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/notifications/notification_gateway.dart';
import 'package:iqro_mobile/features/more/more_links.dart';
import 'package:iqro_mobile/features/more/store_review_prompt.dart';
import 'package:iqro_mobile/features/plan/plan_repository.dart';
import 'package:iqro_mobile/features/reminders/reminder_models.dart';

ReminderRule _rule(Map<String, Object?> overrides) =>
    ReminderRule.fromJson(<String, Object?>{
      'id': '0190a000-0000-7000-8000-000000000001',
      'reminder_type': 'occasion',
      'schedule': <String, Object?>{
        'kind': 'occasion',
        'occasion': 'friday_salawat',
      },
      'weekdays_mask': 127,
      'timezone': <String, Object?>{'mode': 'device_local'},
      'signal': 'sound',
      'is_enabled': true,
      'revision': 1,
      'client_updated_at': '2026-12-02T10:00:00Z',
      ...overrides,
    });

void main() {
  group('occasion reminder rule', () {
    test('reads and writes the server shape', () {
      final rule = _rule(const <String, Object?>{});

      expect(rule.type, ReminderType.occasion);
      expect(rule.schedule.occasion, ReminderOccasion.fridaySalawat);
      expect(rule.functionalJson['reminder_type'], 'occasion');
      expect(rule.functionalJson['schedule'], <String, Object?>{
        'kind': 'occasion',
        'occasion': 'friday_salawat',
      });
    });

    test('an occasion the app does not know yet is never scheduled', () {
      final rule = _rule(const <String, Object?>{
        'schedule': <String, Object?>{'kind': 'occasion', 'occasion': 'later'},
      });

      expect(rule.schedule.occasion, isNull);
      expect(
        occasionRule(<ReminderRule>[rule], ReminderOccasion.fridaySalawat),
        isNull,
      );
    });

    test('is found by its occasion', () {
      final salawat = _rule(const <String, Object?>{});
      final kahf = _rule(const <String, Object?>{
        'id': '0190a000-0000-7000-8000-000000000002',
        'schedule': <String, Object?>{
          'kind': 'occasion',
          'occasion': 'friday_kahf',
        },
      });

      expect(
        occasionRule(<ReminderRule>[
          salawat,
          kahf,
        ], ReminderOccasion.fridayKahf),
        same(kahf),
      );
      expect(reminderFollowsPrayerTimes(ReminderType.occasion), isTrue);
      expect(reminderFollowsPrayerTimes(ReminderType.quranReview), isFalse);
    });
  });

  group('occasion times', () {
    final friday = DateTime(2026, 12, 4);
    final times = <String, DateTime>{
      'fajr': DateTime.utc(2026, 12, 4, 5, 30),
      'sunrise': DateTime.utc(2026, 12, 4, 7, 10),
      'maghrib': DateTime.utc(2026, 12, 4, 13, 40),
    };

    test('Surah al-Kahf an hour after sunrise', () {
      expect(
        occasionInstants(
          ReminderOccasion.fridayKahf,
          date: friday,
          timesUtc: times,
        ),
        <DateTime>[DateTime.utc(2026, 12, 4, 8, 10)],
      );
    });

    test('the last hour an hour before Maghrib', () {
      expect(
        occasionInstants(
          ReminderOccasion.fridayLastHour,
          date: friday,
          timesUtc: times,
        ),
        <DateTime>[DateTime.utc(2026, 12, 4, 12, 40)],
      );
    });

    test('salawat every hour after Fajr until Maghrib', () {
      final instants = occasionInstants(
        ReminderOccasion.fridaySalawat,
        date: friday,
        timesUtc: times,
      );

      expect(instants.first, DateTime.utc(2026, 12, 4, 6, 30));
      expect(instants.last, DateTime.utc(2026, 12, 4, 13, 30));
      expect(instants, hasLength(8));
    });

    test('nothing on another day', () {
      for (final occasion in ReminderOccasion.values) {
        expect(
          occasionInstants(
            occasion,
            date: DateTime(2026, 12, 3),
            timesUtc: times,
          ),
          isEmpty,
        );
      }
    });
  });

  test('the next time of an occasion is the earliest the system holds', () {
    final planned = <({int id, ReminderOccasion occasion, DateTime time})>[
      (
        id: 1,
        occasion: ReminderOccasion.fridaySalawat,
        time: DateTime.utc(2026, 12, 4, 12, 30),
      ),
      (
        id: 2,
        occasion: ReminderOccasion.fridayLastHour,
        time: DateTime.utc(2026, 12, 4, 12, 40),
      ),
      (
        id: 3,
        occasion: ReminderOccasion.fridaySalawat,
        time: DateTime.utc(2026, 12, 4, 13, 30),
      ),
      (
        id: 4,
        occasion: ReminderOccasion.fridayLastHour,
        time: DateTime.utc(2026, 12, 11, 12, 40),
      ),
    ];

    // The system dropped today's last hour: the screen must not show it.
    expect(nextPendingOccasions(planned, pendingIds: <int>{1, 3, 4}), {
      ReminderOccasion.fridaySalawat: DateTime.utc(2026, 12, 4, 12, 30),
      ReminderOccasion.fridayLastHour: DateTime.utc(2026, 12, 11, 12, 40),
    });
    expect(nextPendingOccasions(planned, pendingIds: <int>{}), isEmpty);
  });

  group('notification words', () {
    test('every occasion has its words in every language', () {
      for (final locale in const <String>['ru', 'en', 'ar', 'tr']) {
        final copy = ReminderNotificationCopy.forLocale(locale);
        for (final occasion in ReminderOccasion.values) {
          final words = copy.occasionCopy(occasion);
          expect(words.title, isNotEmpty);
          expect(words.body, isNotEmpty);
        }
      }
      expect(
        const ReminderNotificationCopy(
          'ru',
        ).titleFor(_rule(const <String, Object?>{})),
        'Салават Пророку ﷺ',
      );
    });

    test('the prayer call names the reading after it', () {
      final prayer = ReminderRule.fromJson(<String, Object?>{
        'id': '0190a000-0000-7000-8000-000000000003',
        'reminder_type': 'prayer',
        'schedule': <String, Object?>{
          'kind': 'prayer',
          'prayer_event': 'fajr',
          'prayer_offset_minutes': 0,
        },
      });
      const copy = ReminderNotificationCopy('ru');

      expect(copy.bodyFor(prayer), 'Наступило время молитвы: Фаджр');
      expect(
        copy.bodyFor(prayer, readingPages: 2),
        'Наступило время молитвы: Фаджр. После намаза — 2 стр. Корана по плану.',
      );
    });
  });

  group('after-prayer pages', () {
    const plan = DailyPlan(
      metric: ReadingGoalMetric.pages,
      target: 12,
      achieved: 0,
      prayerPages: <String, int>{},
      streak: 0,
      prayerPlanRevision: 1,
      prayerPlanNotifications: true,
    );

    test('share the goal out as the site does', () {
      expect(afterPrayerPagesFor(plan), <String, int>{
        'fajr': 3,
        'dhuhr': 3,
        'asr': 2,
        'maghrib': 2,
        'isha': 2,
      });
    });

    test('are off without the plan, its switch or a goal in pages', () {
      expect(afterPrayerPagesFor(null), isNull);
      expect(
        afterPrayerPagesFor(plan.copyWith(prayerPlanNotifications: false)),
        isNull,
      );
      expect(
        afterPrayerPagesFor(plan.copyWith(metric: ReadingGoalMetric.minutes)),
        isNull,
      );
      expect(
        afterPrayerPagesFor(
          const DailyPlan(
            metric: ReadingGoalMetric.pages,
            target: 12,
            achieved: 0,
            prayerPages: <String, int>{},
            streak: 0,
          ),
        ),
        isNull,
      );
    });
  });

  group('More links', () {
    test('a social profile needs a secure web address', () {
      expect(
        SocialProfile.fromJson(<String, Object?>{
          'platform': 'telegram',
          'platform_name': 'Telegram',
          'display_name': 'IQRO',
          'url': 'https://t.me/iqro_forum',
        })?.url.host,
        't.me',
      );
      expect(
        SocialProfile.fromJson(<String, Object?>{
          'platform': 'telegram',
          'url': 'javascript:alert(1)',
        }),
        isNull,
      );
      expect(SocialProfile.fromJson('nothing'), isNull);
    });

    test('the rating window waits for a week of the goal met', () {
      ReadingHistoryDay day(String state) => ReadingHistoryDay(
        localDate: DateTime(2026, 12, 1),
        state: state,
        hasReading: true,
        metric: ReadingGoalMetric.pages,
        target: 5,
        achieved: 5,
        automaticSeconds: 0,
        automaticPages: 0,
        automaticAyahs: 0,
        prayerPages: 0,
      );
      DailyPlan withDays(int completed) => DailyPlan(
        metric: ReadingGoalMetric.pages,
        target: 5,
        achieved: 0,
        prayerPages: const <String, int>{},
        streak: 0,
        history: <ReadingHistoryDay>[
          for (var index = 0; index < completed; index++) day('completed'),
          day('partial'),
        ],
      );

      expect(readingEarnsStoreReview(null), isFalse);
      expect(readingEarnsStoreReview(withDays(6)), isFalse);
      expect(readingEarnsStoreReview(withDays(7)), isTrue);
    });
  });
}
