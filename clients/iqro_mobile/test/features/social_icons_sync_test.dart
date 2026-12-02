import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app's social icons are the site's (tool/sync_social_icons.py).
void main() {
  test('every icon of the site is in the app, with the same drawing', () {
    final site = File(
      '../../services/web/components/social/SocialIcon.tsx',
    ).readAsStringSync();
    final app = File(
      'lib/features/more/social_icons.g.dart',
    ).readAsStringSync();
    final platforms = RegExp(
      r'platform === "([a-z]+)"',
    ).allMatches(site).map((match) => match.group(1)!).toSet();

    expect(platforms, containsAll(<String>['telegram', 'threads', 'youtube']));
    for (final platform in platforms) {
      expect(app, contains("'$platform':"), reason: platform);
    }
    for (final path in RegExp(r' d="([^"]+)"').allMatches(site)) {
      expect(app, contains(path.group(1)!));
    }
  });
}
