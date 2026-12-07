import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/iqro_icon.dart';
import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/storage/offline_storage_quota.dart';
import '../../core/storage/preferences_store.dart';
import '../../core/theme/iqro_theme.dart';
import '../audio/mini_player.dart';
import 'mushaf_edition_picker.dart';
import 'mushaf_offline_repository.dart';
import 'quick_jump_sheet.dart';
import 'quran_models.dart';
import 'quran_text_download.dart';
import 'surah_ayah_picker.dart';
import 'surah_name_art.dart';

/// The least width for the cards and the surah list side by side: a phone on
/// its side has more, even a small one with its buttons at the edge (496).
const _twoColumnsWidth = 480.0;

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesProvider);
    final catalog = ref.watch(quranCatalogProvider);
    final accountScopeKey = ref.watch(activeAccountScopeKeyProvider);
    final position = accountScopeKey == null
        ? null
        : ref.watch(readingPositionProvider(accountScopeKey)).valueOrNull;
    final locale = Localizations.localeOf(context).languageCode;
    final identity = ref.watch(selectedMushafIdentityProvider);
    final rendition = ref
        .watch(availableMushafRenditionsProvider)
        .where((item) => item.identity == identity)
        .firstOrNull;
    final positionSurah = catalog.valueOrNull?.surahs
        .where((surah) => surah.number == (position?.surah ?? 1))
        .firstOrNull;
    final playerActive = ref.watch(
      audioControllerProvider.select((value) => value.active),
    );
    // Landscape leaves too little height to stack the cards above the list,
    // so they scroll in their own column beside it.
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final offlineBanner = IqroStatusBanner(
      icon: Icons.cloud_off_outlined,
      title: context.l10n.offlineUsingCache,
    );
    final header = <Widget>[
      // Looks like the field it opens: the search has a screen of its own.
      Semantics(
        button: true,
        child: IqroCard(
          key: const ValueKey('quran-search-entry'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => context.push('/quran-search'),
          child: Row(
            children: <Widget>[
              const Icon(Icons.search),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.l10n.quranSearchHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      IqroCard(
        onTap: () => showMushafPicker(context, ref),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ReaderMode>(
                segments: <ButtonSegment<ReaderMode>>[
                  ButtonSegment(
                    value: ReaderMode.text,
                    icon: const Icon(Icons.format_list_bulleted),
                    label: Text(context.l10n.textMode),
                  ),
                  ButtonSegment(
                    value: ReaderMode.mushaf,
                    icon: const IqroIcon(Icons.menu_book_outlined),
                    label: Text(context.l10n.mushafMode),
                  ),
                ],
                selected: <ReaderMode>{preferences.readerMode},
                showSelectedIcon: false,
                onSelectionChanged: (values) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setReaderMode(values.first);
                },
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                if (rendition != null) ...<Widget>[
                  SizedBox(
                    width: 44,
                    child: MushafEditionThumbnail(edition: rendition),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.l10n.selectedMushaf,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rendition?.nameFor(locale) ??
                            context.l10n.mushafCatalogEmpty,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.mushafPublishedDescription,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const _MushafOfflineIndicator(),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      IqroCard(
        color: context.iqroColors.ink,
        borderColor: Colors.transparent,
        onTap: position == null
            ? null
            : () => _openPosition(
                preferences.readerMode,
                position.surah,
                position.ayah,
                position.page,
              ),
        child: Row(
          children: <Widget>[
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: .25)),
                borderRadius: BorderRadius.circular(15),
              ),
              child: IqroIcon(
                preferences.readerMode == ReaderMode.text
                    ? Icons.format_list_bulleted
                    : Icons.menu_book_outlined,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.l10n.continueSaved,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    position == null
                        ? context.l10n.loading
                        : '${positionSurah?.nameFor(locale) ?? '${context.l10n.surah} ${position.surah}'}'
                              ' · ${context.l10n.ayah} ${position.ayah}',
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
      const SizedBox(height: 12),
      QuranSurahAyahPicker(
        surahs: catalog.valueOrNull?.surahs ?? const <Surah>[],
        onOpen: (surah, ayah) => _openAyah(preferences.readerMode, surah, ayah),
      ),
      if (landscape && catalog.valueOrNull?.fromCache == true) ...<Widget>[
        const SizedBox(height: 12),
        offlineBanner,
      ],
    ];
    final surahList = catalog.when(
      loading: () => const IqroLoading(),
      error: (error, stack) => quranTextError(
        context,
        error,
        onRetry: () => ref.invalidate(quranCatalogProvider),
      ),
      data: (data) {
        final surahs = data.surahs;
        return Column(
          children: <Widget>[
            if (data.fromCache && !landscape)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: offlineBanner,
              ),
            Expanded(
              child: IqroCard(
                padding: EdgeInsets.zero,
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: surahs.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final surah = surahs[index];
                    return _SurahRow(
                      surah: surah,
                      locale: locale,
                      onTap: () => _openPosition(
                        preferences.readerMode,
                        surah.number,
                        1,
                        surah.firstPage ?? 1,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
    return Scaffold(
      appBar: IqroTopBar(
        title: context.l10n.navQuran,
        subtitle: context.l10n.quranSubtitle,
        actions: <Widget>[
          IconButton(
            tooltip: context.l10n.quickJump,
            onPressed: () => _showQuickJump(context),
            icon: const Icon(Icons.layers_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IqroPage(
        scrollable: false,
        padding: iqroRootTabPadding(
          context,
          playerActive: playerActive,
          playerCollapsed: ref.watch(miniPlayerCollapsedProvider),
        ),
        child: LayoutBuilder(
          // Two columns need room for a surah's row in each: a small window
          // on its side (split screen) keeps one, as upright.
          builder: (context, constraints) =>
              landscape && constraints.maxWidth >= _twoColumnsWidth
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(children: header),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: surahList),
                  ],
                )
              // Large text can make the cards taller than the screen; they
              // then scroll on their own and the surah list keeps its share.
              : Column(
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * .6,
                      ),
                      child: SingleChildScrollView(
                        child: Column(children: header),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: surahList),
                  ],
                ),
        ),
      ),
    );
  }

  void _openPosition(ReaderMode mode, int surah, int ayah, int page) {
    if (mode == ReaderMode.mushaf) {
      context.push('/mushaf?page=$page&surah=$surah&ayah=$ayah');
    } else {
      context.push('/reader/$surah?ayah=$ayah');
    }
  }

  /// The mushaf opens on the page that holds the ayah, the text at the ayah.
  Future<void> _openAyah(ReaderMode mode, Surah surah, int ayah) async {
    if (mode == ReaderMode.text) {
      _openPosition(mode, surah.number, ayah, surah.firstPage ?? 1);
      return;
    }
    var page = surah.firstPage ?? 1;
    try {
      final ayahs = await ref.read(quranRepositoryProvider).ayahs(surah.number);
      page =
          ayahs
              .where((item) => item.number == ayah)
              .firstOrNull
              ?.pages
              .firstOrNull ??
          page;
    } on Object {
      // Offline without this surah: the surah's first page is close, and
      // Quran Foundation mushafs look the ayah's page up themselves.
    }
    if (!mounted) return;
    _openPosition(mode, surah.number, ayah, page);
  }

  Future<void> _showQuickJump(BuildContext context) async {
    try {
      final repository = ref.read(quranRepositoryProvider);
      final results = await Future.wait<Object?>(<Future<Object?>>[
        _optionalQuickJumpData(repository.surahs()),
        _optionalQuickJumpData(repository.juz()),
        _optionalQuickJumpData(repository.hizb()),
        _optionalQuickJumpData(repository.rubElHizb()),
      ]);
      final catalog = results[0] as QuranCatalog?;
      final juz = results[1] as List<QuranDivision>?;
      final hizb = results[2] as List<QuranDivision>?;
      final rubElHizb = results[3] as List<QuranDivision>?;
      if (!context.mounted) return;
      final selection = await showIqroSheet<QuranQuickJumpSelection>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => QuranQuickJumpSheet(
          pagesCount: ref.read(selectedMushafPageCountProvider),
          surahs: catalog?.surahs ?? const <Surah>[],
          juz: juz ?? const <QuranDivision>[],
          hizb: hizb ?? const <QuranDivision>[],
          rubElHizb: rubElHizb ?? const <QuranDivision>[],
        ),
      );
      if (selection == null || !context.mounted) return;
      final readerMode = ref.read(appPreferencesProvider).readerMode;
      if (selection.mode == QuranQuickJumpMode.ayah &&
          readerMode == ReaderMode.text) {
        context.push('/reader/${selection.surah}?ayah=${selection.ayah}');
        return;
      }
      var page = selection.page;
      if (selection.mode == QuranQuickJumpMode.ayah) {
        final ayahs = await repository.ayahs(selection.surah);
        final target = ayahs
            .where((item) => item.number == selection.ayah)
            .firstOrNull;
        page = target?.pages.firstOrNull ?? page;
      }
      if (!context.mounted) return;
      context.push(
        '/mushaf?page=$page&surah=${selection.surah}&ayah=${selection.ayah}${selection.mode == QuranQuickJumpMode.page ? '&layout=physical' : ''}',
      );
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.networkError)));
    }
  }

  Future<T?> _optionalQuickJumpData<T>(Future<T> request) async {
    try {
      return await request;
    } on Object {
      return null;
    }
  }
}

class _MushafOfflineIndicator extends ConsumerWidget {
  const _MushafOfflineIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      mushafDownloadProvider.select((value) => value.status),
    );
    return Icon(
      switch (status) {
        MushafDownloadStatus.ready => Icons.offline_pin_outlined,
        MushafDownloadStatus.downloading => Icons.downloading_outlined,
        MushafDownloadStatus.failed => Icons.cloud_off_outlined,
        MushafDownloadStatus.notDownloaded => Icons.cloud_download_outlined,
      },
      color: status == MushafDownloadStatus.ready
          ? Theme.of(context).colorScheme.primary
          : null,
    );
  }
}

class OfflineMushafCard extends ConsumerStatefulWidget {
  const OfflineMushafCard({super.key});

  @override
  ConsumerState<OfflineMushafCard> createState() => _OfflineMushafCardState();
}

class _OfflineMushafCardState extends ConsumerState<OfflineMushafCard> {
  var _preparing = false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(selectedMushafIdentityProvider).isFoundation) {
      return IqroCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.offline_pin_outlined),
            const SizedBox(width: 12),
            Expanded(child: Text(context.l10n.mushafPageCaching)),
          ],
        ),
      );
    }
    final state = ref.watch(mushafDownloadProvider);
    final downloading = state.status == MushafDownloadStatus.downloading;
    final ready = state.status == MushafDownloadStatus.ready;
    final failed = state.status == MushafDownloadStatus.failed;
    final progressLabel = state.totalPages <= 0
        ? null
        : '${state.completedPages} / ${state.totalPages} · '
              '${_formatMegabytes(state.downloadedBytes)} / '
              '${_formatMegabytes(state.totalBytes)}';
    return IqroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                ready ? Icons.offline_pin_outlined : Icons.download_outlined,
                color: ready ? Theme.of(context).colorScheme.primary : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ready
                      ? context.l10n.mushafAvailableOffline
                      : downloading
                      ? context.l10n.mushafDownloading
                      : context.l10n.offlineMushaf,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            failed
                ? context.l10n.mushafDownloadFailed
                : context.l10n.offlineMushafDescription,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (downloading) ...<Widget>[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: state.totalBytes > 0 ? state.progress : null,
            ),
          ],
          if (progressLabel != null) ...<Widget>[
            const SizedBox(height: 7),
            Text(progressLabel, style: Theme.of(context).textTheme.bodySmall),
          ],
          ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: downloading
                    ? null
                    : _preparing
                    ? null
                    : _prepareDownload,
                icon: _preparing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        ready || failed
                            ? Icons.refresh
                            : Icons.download_outlined,
                      ),
                label: Text(
                  ready
                      ? context.l10n.checkMushafUpdates
                      : failed
                      ? context.l10n.resumeDownload
                      : context.l10n.downloadForOffline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _prepareDownload() async {
    if (_preparing) return;
    final identity = ref.read(selectedMushafIdentityProvider);
    final installed = ref.read(mushafDownloadProvider);
    final updating = installed.status == MushafDownloadStatus.ready;
    setState(() => _preparing = true);
    try {
      final estimate = await ref
          .read(selectedMushafOfflineRepositoryProvider)
          .estimate();
      if (!mounted || ref.read(selectedMushafIdentityProvider) != identity) {
        return;
      }
      if (updating && estimate.packageId == installed.packageId) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.mushafUpToDate)));
        return;
      }
      await ensureOfflineStorageCapacity(
        ref.read(localDatabaseProvider),
        packageId: estimate.packageId!,
        packageBytes: estimate.totalBytes,
      );
      if (!mounted || ref.read(selectedMushafIdentityProvider) != identity) {
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            updating
                ? context.l10n.updateMushaf
                : context.l10n.downloadForOffline,
          ),
          content: Text(
            updating
                ? context.l10n.updateMushafConfirmation(
                    _formatMegabytes(estimate.totalBytes),
                  )
                : context.l10n.downloadOfflineConfirmation(
                    _formatMegabytes(estimate.totalBytes),
                  ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                updating
                    ? context.l10n.updateMushaf
                    : context.l10n.downloadForOffline,
              ),
            ),
          ],
        ),
      );
      if (confirmed == true &&
          mounted &&
          ref.read(selectedMushafIdentityProvider) == identity) {
        unawaited(
          ref.read(selectedMushafDownloadControllerProvider).download(),
        );
      }
    } on OfflineStorageQuotaExceeded {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.offlineStorageQuotaExceeded)),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.networkError)));
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }
}

String _formatMegabytes(int bytes) {
  final value = bytes / (1024 * 1024);
  return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} MB';
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.locale,
    required this.onTap,
  });
  final Surah surah;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 72,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 3,
      ),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: context.iqroColors.panelSoft,
        child: Text(
          '${surah.number}',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
      title: Text(
        surah.nameFor(locale),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      subtitle: Text(
        '${surah.ayahCount} ${context.l10n.ayahs} · ${surah.revelationType == 'meccan' ? context.l10n.meccan : context.l10n.medinan}',
      ),
      trailing: SurahNameArt(
        surah: surah.number,
        fallback: surah.nameAr,
        height: 32,
        width: 92,
        color: Theme.of(context).colorScheme.primary,
      ),
      onTap: onTap,
    );
  }
}

/// The sheet of Mushaf editions: from the Quran tab and from the Mushaf's
/// own menu. The choice also sets the script of the text readers.
Future<void> showMushafPicker(BuildContext context, WidgetRef ref) async {
  ref.invalidate(mushafRenditionsProvider);
  await showIqroSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      minChildSize: .5,
      builder: (context, scrollController) => Consumer(
        builder: (context, sheetRef, _) {
          final current = sheetRef.watch(selectedMushafIdentityProvider);
          final catalog = sheetRef.watch(mushafRenditionsProvider);
          final isProduction = sheetRef.read(appConfigProvider).isProduction;
          return ListView(
            controller: scrollController,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 20),
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 4),
                child: Text(
                  context.l10n.chooseMushaf,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 16),
                child: Text(
                  context.l10n.mushafPickerHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              ...catalog.when(
                loading: () => <Widget>[
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: IqroLoading(),
                  ),
                ],
                error: (_, _) => <Widget>[
                  ListTile(
                    title: Text(context.l10n.networkError),
                    trailing: IconButton(
                      tooltip: context.l10n.retry,
                      icon: const Icon(Icons.refresh),
                      onPressed: () =>
                          sheetRef.invalidate(mushafRenditionsProvider),
                    ),
                  ),
                ],
                data: (editions) {
                  final available = editions
                      .where(
                        (edition) =>
                            edition.availableIn(isProduction: isProduction),
                      )
                      .toList();
                  return <Widget>[
                    if (available.isEmpty)
                      ListTile(title: Text(context.l10n.mushafCatalogEmpty))
                    else
                      MushafEditionGrid(
                        editions: available,
                        selected: current,
                        onSelect: (edition) async {
                          await ref
                              .read(appPreferencesProvider.notifier)
                              .setMushafVariant(edition.identity.preference);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                  ];
                },
              ),
              const Divider(height: 28),
              const OfflineMushafCard(),
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    ),
  );
}
