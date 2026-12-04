import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/platform/app_store_update.dart';
import '../../core/utils/json_helpers.dart';

part 'social_icons.g.dart';

/// The general address of the site's contacts page (iqro.forum/contacts).
const iqroContactEmail = 'iqro.forum@gmail.com';

const _playPackage = 'forum.iqro.app';

/// One of IQRO's profiles, as the site's admin lists them
/// (`GET /site/social-profiles`).
@immutable
class SocialProfile {
  const SocialProfile({
    required this.platform,
    required this.name,
    required this.displayName,
    required this.url,
  });

  final String platform;
  final String name;
  final String displayName;
  final Uri url;

  /// Null for an entry without a safe web address.
  static SocialProfile? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final url = Uri.tryParse(raw['url']?.toString() ?? '');
    if (url == null || url.scheme != 'https' || url.host.isEmpty) return null;
    final platform = raw['platform']?.toString() ?? '';
    return SocialProfile(
      platform: platform,
      name: raw['platform_name']?.toString() ?? platform,
      displayName: raw['display_name']?.toString() ?? '',
      url: url,
    );
  }
}

/// The profiles in the admin's order; the site shows the same list.
final socialProfilesProvider = FutureProvider<List<SocialProfile>>((ref) async {
  final raw = await ref
      .read(apiClientProvider)
      .get('/site/social-profiles', public: true);
  return jsonResults(
    raw,
  ).map(SocialProfile.fromJson).nonNulls.toList(growable: false);
});

/// «Follow us»: the list of profiles; a tap opens one in its app or browser.
Future<void> showSocialProfilesSheet(BuildContext context) =>
    showIqroSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _SocialProfilesSheet(),
    );

class _SocialProfilesSheet extends ConsumerWidget {
  const _SocialProfilesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profiles = ref.watch(socialProfilesProvider);
    return SingleChildScrollView(
      key: const Key('social-profiles-sheet'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.l10n.socialSheetTitle,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(context.l10n.socialSheetBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          profiles.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => IqroStatusBanner(
              icon: Icons.cloud_off_outlined,
              title: context.l10n.offline,
              message: context.l10n.socialUnavailable,
              actionLabel: context.l10n.retry,
              onAction: () => ref.invalidate(socialProfilesProvider),
            ),
            data: (items) => Column(
              children: <Widget>[
                for (var index = 0; index < items.length; index++) ...<Widget>[
                  if (index > 0) const Divider(height: 1),
                  ListTile(
                    key: Key('social-${items[index].platform}'),
                    contentPadding: EdgeInsets.zero,
                    leading: _SocialBadge(profile: items[index]),
                    title: Text(items[index].name),
                    subtitle: items[index].displayName.isEmpty
                        ? null
                        : Text(items[index].displayName),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => unawaited(
                      launchUrl(
                        items[index].url,
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The platform's icon in its colour on a light tint of it, as on the site
/// (`SocialLinks`); a letter for a platform without one.
class _SocialBadge extends StatelessWidget {
  const _SocialBadge({required this.profile});

  final SocialProfile profile;

  // The site's `--social-accent` colours (globals.css).
  static const _colors = <String, Color>{
    'telegram': Color(0xFF229ED9),
    'youtube': Color(0xFFFF0000),
    'instagram': Color(0xFFC13584),
    'vk': Color(0xFF0077FF),
    'tiktok': Color(0xFF111827),
    'x': Color(0xFF111827),
    'facebook': Color(0xFF1877F2),
    'threads': Color(0xFF111827),
    'whatsapp': Color(0xFF128C7E),
    'pinterest': Color(0xFFE60023),
    'reddit': Color(0xFFFF4500),
    'linkedin': Color(0xFF0A66C2),
    'github': Color(0xFF111827),
    'bluesky': Color(0xFF1185FE),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    var color = _colors[profile.platform] ?? scheme.primary;
    // The black marks (TikTok, X, Threads) would vanish on the dark theme.
    if (color.computeLuminance() < 0.05 &&
        Theme.of(context).brightness == Brightness.dark) {
      color = scheme.onSurface;
    }
    final svg = _socialIcons[profile.platform];
    final letter = profile.name.isEmpty ? '·' : profile.name.characters.first;
    return ExcludeSemantics(
      child: Container(
        key: Key('social-icon-${profile.platform}'),
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: svg == null
            ? Text(
                letter.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              )
            : SvgPicture.string(
                svg,
                width: 23,
                height: 23,
                theme: SvgTheme(currentColor: color),
              ),
      ),
    );
  }
}

/// The store's page with its review form open: on iPhone the App Store's
/// `action=write-review`; Android has no such link, so Google Play opens on
/// the app's page, its reviews below.
Future<void> openStoreReview({TargetPlatform? platform}) async {
  if ((platform ?? defaultTargetPlatform) == TargetPlatform.iOS) {
    await launchUrl(
      Uri.parse(
        'https://apps.apple.com/app/id$iqroAppStoreId?action=write-review',
      ),
      mode: LaunchMode.externalApplication,
    );
    return;
  }
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse('market://details?id=$_playPackage&showAllReviews=true'),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    opened = false;
  }
  if (!opened) {
    await launchUrl(
      Uri.parse(
        'https://play.google.com/store/apps/details?id=$_playPackage&showAllReviews=true',
      ),
      mode: LaunchMode.externalApplication,
    );
  }
}

/// «Contact us»: the conversation in the app once signed in; before that an
/// email, or signing in first.
Future<void> openContact(BuildContext context, WidgetRef ref) async {
  final session = ref.read(sessionProvider).valueOrNull;
  if (session?.isVerified == true) {
    await context.push('/feedback');
    return;
  }
  await showIqroSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => Padding(
      key: const Key('contact-sheet'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            context.l10n.contactUs,
            style: Theme.of(sheet).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(context.l10n.contactSheetBody),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('contact-email'),
            icon: const Icon(Icons.mail_outline),
            label: Text(context.l10n.contactByEmail),
            onPressed: () {
              Navigator.of(sheet).pop();
              unawaited(
                launchUrl(
                  Uri(scheme: 'mailto', path: iqroContactEmail),
                  mode: LaunchMode.externalApplication,
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Center(
            child: SelectableText(
              iqroContactEmail,
              style: Theme.of(sheet).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('contact-sign-in'),
            icon: const Icon(Icons.person_outline),
            label: Text(context.l10n.contactSignIn),
            onPressed: () {
              Navigator.of(sheet).pop();
              unawaited(context.push('/account'));
            },
          ),
        ],
      ),
    ),
  );
}
