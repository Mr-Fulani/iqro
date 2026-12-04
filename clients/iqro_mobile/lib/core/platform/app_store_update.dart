import 'package:url_launcher/url_launcher.dart';

import 'play_app_update.dart';

/// IQRO in the App Store (apps.apple.com/app/id6840308908).
const iqroAppStoreId = '6840308908';

/// iPhone: the App Store tells an installed app nothing about a newer version
/// and lets nobody else install one, so the build named in the admin is the
/// only check and «Обновить в App Store» opens the app's page there.
class AppStoreUpdateGateway implements AppUpdateGateway {
  const AppStoreUpdateGateway();

  /// Nothing from the store itself: the admin's build decides.
  @override
  Future<PlayUpdateInfo?> check() async => const PlayUpdateInfo(
    available: false,
    installStatus: PlayInstallStatus.unknown,
    versionCode: 0,
    priority: 0,
    flexibleAllowed: false,
  );

  @override
  Future<bool> startFlexibleUpdate() async => false;

  @override
  Future<void> completeUpdate() async {}

  /// The App Store app itself; the web page when it cannot open (a simulator).
  @override
  Future<bool> openStorePage() async {
    for (final scheme in const <String>['itms-apps', 'https']) {
      try {
        if (await launchUrl(
          Uri.parse('$scheme://apps.apple.com/app/id$iqroAppStoreId'),
          mode: LaunchMode.externalApplication,
        )) {
          return true;
        }
      } on Object {
        // Try the next address.
      }
    }
    return false;
  }

  @override
  Stream<PlayInstallStatus> get installStatus =>
      const Stream<PlayInstallStatus>.empty();
}
