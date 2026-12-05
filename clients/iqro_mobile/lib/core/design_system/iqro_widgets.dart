import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'iqro_icon.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme/iqro_theme.dart';

extension LocalizationContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Bottom padding of a tab inside the app shell. There the shell's tab bar,
/// system inset included, is the bottom padding of [context].
/// Root tabs sit above the navigation bar, whose height (with the system
/// inset under it) [IqroPage] adds itself; the expanded mini player needs
/// more room.
EdgeInsetsDirectional iqroRootTabPadding(
  BuildContext context, {
  required bool playerActive,
  bool playerCollapsed = false,
}) => EdgeInsetsDirectional.fromSTEB(
  16,
  8,
  16,
  playerActive && !playerCollapsed ? 76 : 4,
);

/// [showModalBottomSheet] whose content ends above the system navigation bar
/// (three buttons on many phones), the way [IqroPage] does for screens. The
/// sheet's own colour still runs under the bar. Content sees no bottom
/// padding, so a sheet that already wraps itself in [SafeArea] is not padded
/// twice; with the keyboard open the inset is zero and the sheet pads for
/// the keyboard itself.
Future<T?> showIqroSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool? showDragHandle,
  Color? backgroundColor,
  Color? barrierColor,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  useSafeArea: useSafeArea,
  showDragHandle: showDragHandle,
  backgroundColor: backgroundColor,
  barrierColor: barrierColor,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    child: MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: Builder(builder: builder),
    ),
  ),
);

/// Widest a page's content grows in landscape and on a tablet, padding
/// included.
const iqroLandscapeContentWidth = 640.0;

/// Shortest screen side of a tablet (Material's medium window class).
const iqroTabletShortestSide = 600.0;

/// Width an [IqroPage] gives its content, padding included, out of
/// [available] (the page's own width).
double iqroPageWidth(
  BuildContext context,
  double available, {
  double? tabletContentWidth,
}) {
  final screen = MediaQuery.sizeOf(context);
  final tablet = screen.shortestSide >= iqroTabletShortestSide;
  final double? limit;
  if (tabletContentWidth != null && tablet) {
    limit = tabletContentWidth;
  } else if (tablet || screen.width > screen.height) {
    // A tablet held upright is as wide as a phone on its side: the same
    // column keeps lines readable and a switch next to its label.
    limit = iqroLandscapeContentWidth;
  } else {
    limit = null;
  }
  return limit == null || available <= limit ? available : limit;
}

class IqroPage extends StatelessWidget {
  const IqroPage({
    required this.child,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
    this.scrollable = true,
    this.tabletContentWidth,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  /// On a tablet, in either orientation, the content grows to this width
  /// instead of the phone's landscape column.
  final double? tabletContentWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // A phone in landscape is wide but short: full-width cards ran
          // under the mini player's floating button at the end edge. The
          // centered column keeps that edge free and lines readable.
          final gutter =
              (constraints.maxWidth -
                  iqroPageWidth(
                    context,
                    constraints.maxWidth,
                    tabletContentWidth: tabletContentWidth,
                  )) /
              2;
          // The system navigation bar (three buttons on many phones) and, on
          // a root tab, the app's own bar: content ends above them, so the
          // last row of a pushed screen is never cut off.
          final content = Padding(
            padding:
                EdgeInsets.symmetric(horizontal: gutter) +
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: Padding(padding: padding, child: child),
          );
          return scrollable
              ? SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: content,
                )
              : content;
        },
      ),
    );
  }
}

/// The screens under the app's tab bar, which leads on from any of them.
class IqroTabsScope extends InheritedWidget {
  const IqroTabsScope({required super.child, super.key});

  static bool contains(BuildContext context) =>
      context.getInheritedWidgetOfExactType<IqroTabsScope>() != null;

  @override
  bool updateShouldNotify(IqroTabsScope oldWidget) => false;
}

class IqroTopBar extends StatelessWidget implements PreferredSizeWidget {
  const IqroTopBar({
    required this.title,
    this.subtitle,
    this.actions,
    this.leading,
    this.centerTitle = false,
    this.onTitleTap,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// The title opens a menu: an arrow stands after it.
  final VoidCallback? onTitleTap;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 64 : 72);

  /// iPhone has no system Back: a screen opened in place of all the others
  /// (by a notification, a widget or a link) would have no way out but for
  /// the tab bar, when it is under one.
  static bool _stranded(BuildContext context) =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      !(ModalRoute.of(context)?.impliesAppBarDismissal ?? true) &&
      !IqroTabsScope.contains(context);

  @override
  Widget build(BuildContext context) {
    final home = leading == null && _stranded(context);
    return AppBar(
      automaticallyImplyLeading: leading == null,
      leading:
          leading ??
          (home
              ? IconButton(
                  key: const ValueKey('iqro-top-bar-home'),
                  tooltip: context.l10n.navHome,
                  icon: const Icon(Icons.home_outlined),
                  onPressed: () => context.go('/app'),
                )
              : null),
      centerTitle: centerTitle,
      toolbarHeight: preferredSize.height,
      titleSpacing: leading == null ? 16 : 0,
      title: onTitleTap == null
          ? _titleColumn(context)
          : InkWell(
              key: const ValueKey('iqro-top-bar-title'),
              borderRadius: BorderRadius.circular(12),
              onTap: onTitleTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _titleColumn(context),
              ),
            ),
      actions: actions,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    );
  }

  Widget _titleColumn(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: centerTitle
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: <Widget>[
      if (onTitleTap == null)
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)
      else
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.expand_more_rounded, size: 22),
          ],
        ),
      if (subtitle != null)
        Text(
          subtitle!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
    ],
  );
}

class IqroCard extends StatelessWidget {
  const IqroCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      side: BorderSide(color: borderColor ?? context.iqroColors.line),
      borderRadius: BorderRadius.circular(22),
    );
    return Material(
      color: color ?? Theme.of(context).colorScheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class IqroSectionHeader extends StatelessWidget {
  const IqroSectionHeader({
    required this.title,
    this.eyebrow,
    this.action,
    super.key,
  });

  final String title;
  final String? eyebrow;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (eyebrow != null) IqroEyebrow(eyebrow!),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class IqroEyebrow extends StatelessWidget {
  const IqroEyebrow(this.text, {this.light = false, super.key});

  final String text;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: light
              ? Colors.white.withValues(alpha: .78)
              : Theme.of(context).colorScheme.primary,
          letterSpacing: 1.6,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class IqroStatusBanner extends StatelessWidget {
  const IqroStatusBanner({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.color,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IqroCard(
      color: color ?? Theme.of(context).colorScheme.primaryContainer,
      borderColor: Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IqroIcon(
            icon,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              // Centered on an empty screen (no notes yet) the banner stays
              // a compact card instead of a block as tall as the screen.
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                if (message != null) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(message!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class IqroAsyncError extends StatelessWidget {
  const IqroAsyncError({
    required this.title,
    required this.onRetry,
    this.message,
    super.key,
  });

  final String title;
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class IqroLoading extends StatelessWidget {
  const IqroLoading({this.label, super.key});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: label ?? context.l10n.loading,
        liveRegion: true,
        child: const Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator.adaptive(),
        ),
      ),
    );
  }
}

class IqroListTile extends StatelessWidget {
  const IqroListTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 64,
      contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: IqroIcon(icon, color: Theme.of(context).colorScheme.primary),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right)),
      onTap: onTap,
    );
  }
}
