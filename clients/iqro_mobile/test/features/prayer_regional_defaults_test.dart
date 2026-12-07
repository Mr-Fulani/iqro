import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/auth/account_scope.dart';
import 'package:iqro_mobile/core/network/api_client.dart';
import 'package:iqro_mobile/core/network/api_exception.dart';
import 'package:iqro_mobile/core/storage/local_database.dart';
import 'package:iqro_mobile/features/prayer/prayer_local_engine.dart';
import 'package:iqro_mobile/features/prayer/prayer_location_gateway.dart';
import 'package:iqro_mobile/features/prayer/prayer_repository.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

// The usual method of a country comes from the catalog's table, and a method
// a user already holds never moves on its own.
void main() {
  setUpAll(tz_data.initializeTimeZones);

  // The same files the backend and the site are tested against.
  for (final name in const <String>[
    'diyanet_2026',
    'dumk_2026',
    'dumrf_2026',
  ]) {
    group(name, () {
      final fixture =
          jsonDecode(
                File(
                  '../../services/backend/tests/fixtures/prayer_times/$name.json',
                ).readAsStringSync(),
              )
              as Map<String, Object?>;
      final method = fixture['method']! as Map<String, Object?>;
      final tolerance = fixture['tolerance_minutes']! as int;
      const codes = <String>[
        'fajr',
        'sunrise',
        'dhuhr',
        'asr',
        'maghrib',
        'isha',
      ];
      int minutes(String value) =>
          int.parse(value.substring(0, 2)) * 60 + int.parse(value.substring(3));

      for (final city
          in (fixture['cities']! as List).cast<Map<String, Object?>>()) {
        test('matches the backend, the site and the published timetable: '
            '${city['id']}', () {
          final zone = tz.getLocation(fixture['timezone']! as String);
          for (final day
              in (city['days']! as List).cast<Map<String, Object?>>()) {
            final result = const LocalPrayerEngine().calculateForCivilDate(
              LocalPrayerInput(
                latitude: (city['latitude']! as num).toDouble(),
                longitude: (city['longitude']! as num).toDouble(),
                date: DateTime.parse(day['date']! as String),
                method: LocalPrayerMethod(
                  code: method['code']! as String,
                  fajrAngle: (method['fajr_angle']! as num).toDouble(),
                  ishaAngle: (method['isha_angle']! as num).toDouble(),
                  ishaIntervalMinutes: null,
                  ishaTwilightPortion: (method['isha_twilight_portion'] as num?)
                      ?.toDouble(),
                  adjustments: (method['adjustments']! as Map)
                      .cast<String, int>(),
                ),
                highLatitudeRule:
                    fixture['high_latitude_rule'] as String? ??
                    'middle_of_night',
                polarResolution: 'unresolved',
                hanafiAsr: fixture['asr_method'] == 'hanafi',
              ),
              zone,
            );
            final calculated = <String>[
              for (final code in codes)
                () {
                  final local = tz.TZDateTime.from(
                    result.result.timesUtc[code]!,
                    zone,
                  );
                  return '${local.hour.toString().padLeft(2, '0')}:'
                      '${local.minute.toString().padLeft(2, '0')}';
                }(),
            ];
            expect(
              calculated,
              day['calculated'],
              reason: day['date']! as String,
            );
            final published = (day['published']! as List).cast<String>();
            for (var index = 0; index < codes.length; index++) {
              expect(
                (minutes(calculated[index]) - minutes(published[index])).abs(),
                // The summer Isha of Moscow follows a rule of the tables' own.
                lessThanOrEqualTo(
                  codes[index] == 'isha'
                      ? day['isha_tolerance_minutes'] as int? ?? tolerance
                      : tolerance,
                ),
                reason: '${day['date']} ${codes[index]}',
              );
            }
          }
        });
      }
    });
  }

  test('the usual method follows the country, told by the city or the '
      'timezone', () async {
    final repository = _repository();
    final methods = await repository.methods();
    final defaults = await repository.regionalDefaults();
    String usual({String? countryCode, String? timezone}) =>
        defaultPrayerMethod(
          methods,
          defaults: defaults,
          countryCode: countryCode,
          timezone: timezone,
        ).code;

    expect(usual(timezone: 'Europe/Istanbul'), 'diyanet');
    // A name older phones still report.
    expect(usual(timezone: 'Asia/Istanbul'), 'diyanet');
    // A city from the search names its country, which wins over the timezone.
    expect(
      usual(countryCode: 'sa', timezone: 'Europe/Istanbul'),
      'umm-al-qura',
    );
    expect(
      usual(countryCode: 'DE', timezone: 'Europe/Berlin'),
      'muslim-world-league',
    );
    expect(usual(timezone: 'Europe/Moscow'), 'muslim-world-league');
    expect(usual(), 'muslim-world-league');
    // A catalog without the table: the old starting method.
    expect(
      defaultPrayerMethod(methods, timezone: 'Europe/Istanbul').code,
      'muslim-world-league',
    );
  });

  test('a new user in Türkiye starts with Diyanet, which follows the '
      'place', () async {
    final repository = _repository(timezone: 'Europe/Istanbul');
    final methods = await repository.methods();

    final profile = await repository.loadProfile(methods: methods);

    expect(profile.method.code, 'diyanet');
    final choice = await repository.methodChoice();
    expect((choice.code, choice.followsPlace), ('diyanet', true));

    // The place moves to Makkah: so does the method.
    const makkah = PrayerLocation(
      latitude: 21.4225,
      longitude: 39.8262,
      timezone: 'Asia/Riyadh',
    );
    final next = await repository.methodToFollowPlace(
      methods: methods,
      location: makkah,
    );
    expect(next?.code, 'umm-al-qura');
    // The same place again: nothing to move.
    await repository.saveProfile(
      method: next!,
      preferences: profile.preferences,
      followsPlace: true,
    );
    expect(
      await repository.methodToFollowPlace(methods: methods, location: makkah),
      isNull,
    );
  });

  test('a new user in Kazakhstan starts with DUMK, its Hanafi Asr and its '
      'high-latitude rule', () async {
    final repository = _repository(timezone: 'Asia/Almaty');
    final methods = await repository.methods();

    final profile = await repository.loadProfile(methods: methods);

    expect(profile.method.code, 'kazakhstan');
    expect(profile.preferences.asrMethod, 'hanafi');
    expect(profile.preferences.highLatitudeRule, 'twilight_angle');
    expect((await repository.methodChoice()).followsPlace, isTrue);

    // The place moves to Russia: DUM RF counts Asr the standard way.
    final next = await repository.methodToFollowPlace(
      methods: methods,
      location: const PrayerLocation(
        latitude: 56.8389,
        longitude: 60.6057,
        timezone: 'Asia/Yekaterinburg',
      ),
    );
    expect(next?.code, 'russia');
    final moved = profile.preferences.movedTo(next!, from: profile.method);
    expect(moved.asrMethod, 'standard');
    expect(moved.highLatitudeRule, 'twilight_angle');
  });

  test('a user in Kazakhstan or Russia with the old starting method is asked '
      'once, and switching brings the method\'s own rules', () async {
    for (final (timezone, usualCode, asr) in const <(String, String, String)>[
      ('Asia/Almaty', 'kazakhstan', 'hanafi'),
      ('Asia/Yekaterinburg', 'russia', 'standard'),
    ]) {
      final database = _MemoryDatabase();
      await database.writeState('prayer_method', <String, Object?>{
        'code': 'muslim-world-league',
      });
      await database.writeState('prayer_preferences', <String, Object?>{
        'asr_method': 'standard',
        'high_latitude_rule': 'middle_of_night',
      });
      await database.writeState(
        'prayer_location',
        PrayerLocation(
          latitude: 51.1333,
          longitude: 71.4333,
          timezone: timezone,
        ).toJson(),
      );
      final repository = _repository(database: database);
      final methods = await repository.methods();
      final profile = await repository.loadProfile(methods: methods);
      expect(profile.method.code, 'muslim-world-league');
      expect(profile.preferences.asrMethod, 'standard');

      final usual = await repository.usualMethod(methods: methods);
      var choice = await repository.methodChoice();
      expect(usual.code, usualCode);
      expect(
        shouldSuggestPrayerMethod(
          selectedCode: choice.code,
          recommendedCode: usual.code,
          followsPlace: choice.followsPlace,
          dismissedCode: choice.dismissedSuggestion,
        ),
        isTrue,
      );

      // «Switch»: untouched settings move to the method's own.
      final saved = await repository.saveProfile(
        method: usual,
        preferences: profile.preferences.movedTo(usual, from: profile.method),
        followsPlace: true,
      );
      expect(saved.preferences.asrMethod, asr);
      expect(saved.preferences.highLatitudeRule, 'twilight_angle');
      choice = await repository.methodChoice();
      expect((choice.code, choice.followsPlace), (usualCode, true));
    }
  });

  test('settings changed by hand stay when the method changes', () async {
    final methods = await _repository().methods();
    PrayerMethod named(String code) =>
        methods.firstWhere((item) => item.code == code);
    final mwl = named('muslim-world-league');
    final dumk = named('kazakhstan');
    final byHand = PrayerPreferences.defaultsFor(
      mwl,
    ).copyWith(asrMethod: 'hanafi', highLatitudeRule: 'seventh_of_night');

    final toRussia = byHand.movedTo(named('russia'), from: mwl);
    expect(toRussia.asrMethod, 'hanafi');
    expect(toRussia.highLatitudeRule, 'seventh_of_night');

    // Leaving DUMK with its own rules untouched gives the old ones back.
    final back = PrayerPreferences.defaultsFor(dumk).movedTo(mwl, from: dumk);
    expect(back.asrMethod, 'standard');
    expect(back.highLatitudeRule, 'middle_of_night');
    // A standard Asr set by hand under DUMK stays standard.
    final standard = PrayerPreferences.defaultsFor(
      dumk,
    ).copyWith(asrMethod: 'standard').movedTo(mwl, from: dumk);
    expect(standard.asrMethod, 'standard');
  });

  test('a method chosen by hand stays wherever the place moves', () async {
    final repository = _repository(timezone: 'Europe/Istanbul');
    final methods = await repository.methods();
    final profile = await repository.loadProfile(methods: methods);
    final chosen = methods.firstWhere((item) => item.code == 'umm-al-qura');

    await repository.saveProfile(
      method: chosen,
      preferences: profile.preferences,
      followsPlace: false,
    );
    // Other settings change later: the choice stays a choice.
    await repository.saveProfile(
      method: chosen,
      preferences: profile.preferences.copyWith(asrMethod: 'hanafi'),
    );

    expect((await repository.methodChoice()).followsPlace, isFalse);
    expect(
      await repository.methodToFollowPlace(
        methods: methods,
        location: const PrayerLocation(
          latitude: 41.0082,
          longitude: 28.9784,
          timezone: 'Europe/Istanbul',
        ),
      ),
      isNull,
    );
    expect(
      (await repository.loadProfile(methods: methods)).method.code,
      'umm-al-qura',
    );
  });

  test('a user from an earlier version keeps the old method and is asked '
      'once', () async {
    final database = _MemoryDatabase();
    // What versions before the country table stored, chosen or not.
    await database.writeState('prayer_method', <String, Object?>{
      'code': 'muslim-world-league',
    });
    await database.writeState(
      'prayer_location',
      const PrayerLocation(
        latitude: 41.0082,
        longitude: 28.9784,
        timezone: 'Europe/Istanbul',
      ).toJson(),
    );
    final repository = _repository(
      database: database,
      timezone: 'Europe/Moscow',
    );
    final methods = await repository.methods();

    final profile = await repository.loadProfile(methods: methods);

    expect(profile.method.code, 'muslim-world-league');
    var choice = await repository.methodChoice();
    expect(choice.followsPlace, isFalse);
    // The stored place tells the country, not the phone's timezone.
    final usual = await repository.usualMethod(methods: methods);
    expect(usual.code, 'diyanet');
    bool asked() => shouldSuggestPrayerMethod(
      selectedCode: choice.code,
      recommendedCode: usual.code,
      followsPlace: choice.followsPlace,
      dismissedCode: choice.dismissedSuggestion,
    );
    expect(asked(), isTrue);

    await repository.dismissMethodSuggestion(usual.code);
    choice = await repository.methodChoice();

    expect(asked(), isFalse);
    expect(choice.code, 'muslim-world-league');
    // Declined stays declined after the profile is saved again.
    await repository.saveProfile(
      method: profile.method,
      preferences: profile.preferences,
    );
    expect((await repository.methodChoice()).dismissedSuggestion, 'diyanet');
  });

  test('the question is only for the old starting method', () {
    bool asked({
      String selected = 'muslim-world-league',
      String? recommended = 'diyanet',
      bool followsPlace = false,
      String? dismissed,
    }) => shouldSuggestPrayerMethod(
      selectedCode: selected,
      recommendedCode: recommended,
      followsPlace: followsPlace,
      dismissedCode: dismissed,
    );
    expect(asked(), isTrue);
    expect(asked(selected: 'egyptian'), isFalse);
    expect(asked(recommended: 'muslim-world-league'), isFalse);
    expect(asked(recommended: null), isFalse);
    expect(asked(followsPlace: true), isFalse);
    expect(asked(dismissed: 'diyanet'), isFalse);
    expect(asked(dismissed: 'umm-al-qura'), isTrue);
  });

  test('the account\'s saved method is a choice on a new phone', () async {
    final repository = _repository(
      timezone: 'Europe/Istanbul',
      remoteMethodCode: 'muslim-world-league',
    );
    final methods = await repository.methods();

    final profile = await repository.loadProfile(methods: methods);

    expect(profile.method.code, 'muslim-world-league');
    expect((await repository.methodChoice()).followsPlace, isFalse);
  });

  test('a catalog cached before the country table is read again', () async {
    final database = _MemoryDatabase();
    await database.writeCache(
      'prayer:methods',
      <String, Object?>{..._catalog}..remove('regional_defaults'),
      maxAge: const Duration(days: 7),
    );
    final api = _Api();
    final repository = PrayerRepository(api: api, database: database);

    expect((await repository.regionalDefaults()).countries['TR'], 'diyanet');
    expect(api.catalogReads, 1);
    // Now it is fresh and complete.
    await repository.methods();
    expect(api.catalogReads, 1);
  });

  test('a found city keeps its country with the place', () {
    final city = PrayerLocation.fromJson(
      const PrayerLocation(
        latitude: 41.0082,
        longitude: 28.9784,
        timezone: 'Europe/Istanbul',
        cityId: 'geonames:745044',
        cityName: 'Istanbul',
        countryCode: 'TR',
      ).toJson(),
    );
    expect(city.countryCode, 'TR');
    expect(
      PrayerLocation.fromJson(const <String, Object?>{
        'latitude': 1.0,
        'longitude': 2.0,
        'timezone': 'UTC',
      }).countryCode,
      isNull,
    );
  });
}

PrayerRepository _repository({
  _MemoryDatabase? database,
  String timezone = 'Europe/Moscow',
  String? remoteMethodCode,
}) => PrayerRepository(
  api: _Api(remoteMethodCode: remoteMethodCode),
  database: database ?? _MemoryDatabase(),
  locationGateway: _Gateway(timezone),
);

Map<String, Object?> _method(
  String code,
  int index, {
  String highLatitudeRule = 'middle_of_night',
}) => <String, Object?>{
  'id': '00000000-0000-4000-8000-00000000000$index',
  'code': code,
  'checksum_sha256': '$index' * 64,
  'name': <String, Object?>{'en': code},
  'parameters': <String, Object?>{
    'fajr_angle': 18,
    'isha': <String, Object?>{'angle': 17},
  },
  'high_latitude_rules': <String, Object?>{
    'default': highLatitudeRule,
    'supported': <String>[
      'middle_of_night',
      'seventh_of_night',
      'twilight_angle',
    ],
  },
};

final _catalog = <String, Object?>{
  'algorithm': <String, Object?>{
    'id': localPrayerEngineId,
    'version': localPrayerEngineVersion,
  },
  'timezone_database_version': '2026.5',
  'methods': <Object?>[
    _method('diyanet', 1),
    _method('muslim-world-league', 2),
    _method('umm-al-qura', 3),
    _method('kazakhstan', 4, highLatitudeRule: 'twilight_angle'),
    _method('russia', 5, highLatitudeRule: 'twilight_angle'),
  ],
  'regional_defaults': <String, Object?>{
    'fallback': 'muslim-world-league',
    'countries': <String, Object?>{
      'TR': 'diyanet',
      'SA': 'umm-al-qura',
      'KZ': 'kazakhstan',
      'RU': 'russia',
    },
    'asr_methods': <String, Object?>{'kazakhstan': 'hanafi'},
    'timezones': <String, Object?>{
      'Asia/Almaty': 'KZ',
      'Asia/Yekaterinburg': 'RU',
      'Europe/Istanbul': 'TR',
      'Asia/Istanbul': 'TR',
      'Asia/Riyadh': 'SA',
    },
  },
};

class _Api implements ApiClient {
  _Api({this.remoteMethodCode});

  final String? remoteMethodCode;
  var catalogReads = 0;
  var revision = 0;
  String? savedCode;

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    bool public = false,
    String? etag,
    AccountScopeSnapshot? accountScope,
  }) async {
    if (path == '/prayer/methods') {
      catalogReads++;
      return _catalog;
    }
    if (path == '/me/prayer-profile') {
      final code = savedCode ?? remoteMethodCode;
      if (code == null) {
        throw const ApiException(message: 'No profile', statusCode: 404);
      }
      return <String, Object?>{
        'revision': revision,
        'method_config': <String, Object?>{'code': code},
      };
    }
    throw StateError('Unexpected $path');
  }

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    AccountScopeSnapshot? accountScope,
  }) async {
    final body = data! as Map<String, Object?>;
    savedCode = (_catalog['methods']! as List)
        .cast<Map<String, Object?>>()
        .firstWhere((item) => item['id'] == body['method_config_id'])['code']
        ?.toString();
    return <String, Object?>{...body, 'revision': ++revision};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Gateway implements PrayerLocationGateway {
  _Gateway(this.timezone);

  final String timezone;

  @override
  Future<String> currentTimezone() async => timezone;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryDatabase implements LocalDatabase {
  static const _scope = AccountScopeSnapshot(userId: 'owner', epoch: 1);
  final _state = <String, Map<String, Object?>>{};
  final _cache = <String, CachedValue>{};

  @override
  final AccountScope accountScope = AccountScope();

  @override
  Future<AccountScopeSnapshot> captureAccount() async => _scope;

  @override
  void ensureCurrent(AccountScopeSnapshot scope) {}

  @override
  Future<Map<String, Object?>?> readState(
    String key, {
    AccountScopeSnapshot? accountScope,
  }) async => _state[key];

  @override
  Future<void> writeState(
    String key,
    Map<String, Object?> value, {
    AccountScopeSnapshot? accountScope,
  }) async {
    _state[key] = value;
  }

  @override
  Future<CachedValue?> readCache(String key) async => _cache[key];

  @override
  Future<void> writeCache(
    String key,
    Object? value, {
    String? etag,
    Duration maxAge = const Duration(minutes: 5),
  }) async {
    final now = DateTime.now().toUtc();
    _cache[key] = CachedValue(
      value: value,
      updatedAt: now,
      expiresAt: now.add(maxAge),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
