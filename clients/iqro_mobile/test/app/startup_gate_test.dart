import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/startup/startup_gate.dart';
import 'package:video_player/video_player.dart';

void main() {
  testWidgets('a launch shows the logo with loading, then the app, and '
      'initializes only once', (tester) async {
    final ready = Completer<String>();
    var initializations = 0;
    await tester.pumpWidget(
      StartupGate<String>(
        initialize: () {
          initializations++;
          return ready.future;
        },
        readyBuilder: (value) => MaterialApp(home: Text(value)),
      ),
    );
    final seal = find.byKey(const ValueKey('startup-seal'));
    // Where the native launch screen draws it: the centre of the screen.
    expect(seal, findsOneWidget);
    expect(tester.getCenter(seal), tester.getCenter(find.byType(Scaffold)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // No intro video, on the first launch or any other.
    expect(find.byType(VideoPlayer), findsNothing);
    expect(find.text('ready app'), findsNothing);

    ready.complete('ready app');
    await tester.pumpAndSettle();
    expect(seal, findsNothing);
    expect(find.text('ready app'), findsOneWidget);
    expect(initializations, 1);
  });

  testWidgets('startup error can retry', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      StartupGate<String>(
        initialize: () async {
          if (++attempts == 1) throw StateError('startup failed');
          return 'ready app';
        },
        readyBuilder: (value) => MaterialApp(home: Text(value)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('startup-seal')), findsNothing);
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(find.text('ready app'), findsOneWidget);
    expect(attempts, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the startup screen has the colour of the native launch screen', (
    tester,
  ) async {
    Future<Color> background(TargetPlatform platform) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(
        StartupGate<String>(
          key: UniqueKey(),
          initialize: () => Completer<String>().future,
          readyBuilder: (value) => MaterialApp(home: Text(value)),
        ),
      );
      final color = Theme.of(
        tester.element(find.byType(Scaffold)),
      ).scaffoldBackgroundColor;
      debugDefaultTargetPlatformOverride = null;
      return color;
    }

    expect(await background(TargetPlatform.android), const Color(0xFFE6D8BF));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    // Both native launch screens follow the system theme.
    expect(await background(TargetPlatform.android), const Color(0xFF071A16));
    expect(await background(TargetPlatform.iOS), const Color(0xFF071A16));
  });
}
