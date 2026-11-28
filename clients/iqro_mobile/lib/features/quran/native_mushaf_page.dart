import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/text/arabic_digits.dart';
import '../../core/theme/iqro_theme.dart';
import '../tajweed/tajweed_models.dart';
import '../tajweed/tajweed_sheet.dart';
import 'ayah_annotations.dart';
import 'mushaf_paper.dart';
import 'mushaf_raster.dart';
import 'mushaf_raster_layout.dart';
import 'quran_models.dart';
import 'word_range.dart';
import 'foundation_mushaf_page.dart';

/// The tajweed of a QF Mushaf 19 page with its rule reference.
typedef _PageTajweed = ({TajweedReference reference, TajweedPage page});

typedef MushafPageLayout = ({
  double width,
  double height,
  double horizontalOffset,
  bool fillsLandscapeWidth,
});

class MushafViewportOrientation {
  bool? _landscape;

  bool update(Size viewport) {
    final next = viewport.width > viewport.height;
    final changed = _landscape != null && _landscape != next;
    _landscape = next;
    return changed;
  }
}

MushafPageLayout calculateMushafPageLayout({
  required Size viewport,
  required Size source,
}) {
  final viewportWidth = math.max(0, viewport.width).toDouble();
  final viewportHeight = math.max(0, viewport.height).toDouble();
  final sourceWidth = math.max(1, source.width).toDouble();
  final sourceHeight = math.max(1, source.height).toDouble();
  final fillsLandscapeWidth = viewportWidth > viewportHeight;
  final scale = fillsLandscapeWidth
      ? viewportWidth / sourceWidth
      : math.min(viewportWidth / sourceWidth, viewportHeight / sourceHeight);
  return (
    width: sourceWidth * scale,
    height: sourceHeight * scale,
    horizontalOffset: (viewportWidth - sourceWidth * scale) / 2,
    fillsLandscapeWidth: fillsLandscapeWidth,
  );
}

class NativeMushafPageController {
  ValueChanged<double>? _setZoom;

  void setZoom(double value) {
    _setZoom?.call(value.clamp(1.0, 3.0));
  }
}

class NativeMushafPage extends ConsumerStatefulWidget {
  const NativeMushafPage({
    required this.page,
    required this.controller,
    required this.selectedAyah,
    required this.playingAyah,
    required this.onSelectAyah,
    required this.onOpenAyah,
    required this.onBackgroundTap,
    required this.onScale,
    this.highlightColors = const <QuranAyahReference, String>{},
    this.surahs = const <Surah>[],
    this.divisions = const <QuranDivision>[],
    this.showPageLabels = true,
    this.onTajweedWord,
    this.tajweedRecitation,
    this.wordRange,
    this.playingWord,
    this.onWordRange,
    this.onPainted,
    super.key,
  });

  final int page;
  final NativeMushafPageController controller;
  final QuranAyahReference? selectedAyah;
  final QuranAyahReference? playingAyah;
  final ValueChanged<QuranAyahReference> onSelectAyah;
  final ValueChanged<QuranAyahReference> onOpenAyah;
  final VoidCallback onBackgroundTap;
  final ValueChanged<double> onScale;
  final Map<QuranAyahReference, String> highlightColors;
  final List<Surah> surahs;
  final List<QuranDivision> divisions;

  /// Whether the surah, juz and page labels are shown. The reader hides them
  /// under its controls, which show the same information; they keep their
  /// space so the page does not reflow.
  final bool showPageLabels;

  /// Turns on tajweed for QF Mushaf 19 pages: the legend of the page's rules
  /// under it and the card of a tapped coloured word. Such a tap selects its
  /// ayah through this callback instead of [onSelectAyah].
  final ValueChanged<QuranAyahReference>? onTajweedWord;

  /// The reciter whose timings play a word from a tajweed card.
  final TajweedRecitation? tajweedRecitation;

  /// The selected words and the one sounding, on QCF pages.
  final QuranWordRange? wordRange;
  final QuranWord? playingWord;

  /// Long press and drag selects words on QCF pages, as does «Select from
  /// here» on a tajweed word card.
  final FoundationWordRangeChanged? onWordRange;

  /// Called after the frame that first paints the page itself (its text or
  /// picture), never its loading or error state.
  final VoidCallback? onPainted;

  @override
  ConsumerState<NativeMushafPage> createState() => _NativeMushafPageState();
}

class _NativeMushafPageState extends ConsumerState<NativeMushafPage>
    with SingleTickerProviderStateMixin {
  final _transformationController = TransformationController();

  // On its side the page is taller than the screen: it scrolls to the ayah
  // being recited. Told once per ayah and layout, so a page scrolled away by
  // hand is left alone until the reciter moves on.
  late final _follow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  var _followPath = Tween<double>(begin: 0, end: 0);
  Object? _followed;
  var _touching = false;
  var _scrollsDown = false;
  var _pageHeight = 0.0;

  final _viewportOrientation = MushafViewportOrientation();
  var _scale = 1.0;
  var _orientationRevision = 0;
  var _viewportSize = Size.zero;
  String? _assetCacheKey;
  Future<File>? _assetFile;
  String? _resolutionRefreshKey;
  String? _paintedRaster;

  @override
  void initState() {
    super.initState();
    widget.controller._setZoom = _applyZoom;
    _follow.addListener(
      () => _scrollPage(
        _followPath.transform(Curves.easeOutCubic.transform(_follow.value)),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_viewportOrientation.update(MediaQuery.sizeOf(context))) return;

    // A landscape page can carry a large vertical translation (or user zoom).
    // Reusing that matrix after rotation can move the portrait page completely
    // outside its viewport, so every orientation change starts from its own
    // canonical fit.
    _follow.stop();
    _transformationController.value = Matrix4.identity();
    _scale = 1;
    final revision = ++_orientationRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _orientationRevision) return;
      widget.onScale(1);
    });
  }

  @override
  void didUpdateWidget(covariant NativeMushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller._setZoom = null;
      widget.controller._setZoom = _applyZoom;
    }
  }

  @override
  void dispose() {
    widget.controller._setZoom = null;
    _follow.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  /// Raster pages report once their decoded picture is first painted.
  void _reportPainted(String rasterIdentity) {
    if (widget.onPainted == null || _paintedRaster == rasterIdentity) return;
    _paintedRaster = rasterIdentity;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPainted?.call();
    });
  }

  /// Scrolls the page until [bounds], the ayah being recited in the page's
  /// own coordinates, is in sight.
  void _showPlaying(Rect bounds) {
    final key = (widget.playingAyah, bounds, _viewportSize);
    if (!mounted || _followed == key) return;
    _followed = key;
    if (!_scrollsDown || _scale > 1.01 || _touching) return;
    final view = _viewportSize.height;
    final from = -_transformationController.value.getTranslation().y;
    if (bounds.top >= from && bounds.bottom <= from + view) return;
    // A little of the lines above it stays in sight.
    final to = (bounds.top - view * .15)
        .clamp(0.0, math.max(0.0, _pageHeight - view))
        .toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollPage(to);
      return;
    }
    _followPath = Tween<double>(begin: from, end: to);
    unawaited(_follow.forward(from: 0));
  }

  void _scrollPage(double offset) => _transformationController.value =
      Matrix4.translationValues(0, -offset, 0);

  void _applyZoom(double value) {
    final scale = value.clamp(1.0, 3.0);
    final matrix = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(
        _viewportSize.width * (1 - scale) / 2,
        _viewportSize.height * (1 - scale) / 2,
        0,
      );
    _transformationController.value = matrix;
    if (mounted) setState(() => _scale = scale);
  }

  void _loadAsset(MushafPageData pageData, MushafAsset asset) {
    final cacheKey =
        '${pageData.contentVersion}:${asset.width}:${asset.sha256}';
    if (_assetCacheKey == cacheKey) return;
    _assetCacheKey = cacheKey;
    _assetFile = ref
        .read(selectedMushafRepositoryProvider)
        .cachedMushafPageAsset(pageData, asset);
  }

  void _retryAsset(MushafPageData pageData, MushafAsset asset) {
    setState(() {
      _assetCacheKey = null;
      _assetFile = null;
      _loadAsset(pageData, asset);
    });
  }

  void _refreshResolutionIfNeeded(
    MushafPageData pageData, {
    required double logicalWidth,
    required double devicePixelRatio,
  }) {
    if (!pageData.needsHigherResolution(logicalWidth, devicePixelRatio)) return;
    final minimumWidth = (logicalWidth * devicePixelRatio).ceil();
    final key =
        '${pageData.contentVersion}:${pageData.number}:'
        '${pageData.maximumAssetWidth}:$minimumWidth';
    if (_resolutionRefreshKey == key) return;
    _resolutionRefreshKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _resolutionRefreshKey != key) return;
      unawaited(() async {
        final changed = await ref
            .read(selectedMushafRepositoryProvider)
            .refreshMushafPageResolution(pageData, minimumWidth: minimumWidth);
        if (changed && mounted && _resolutionRefreshKey == key) {
          ref.invalidate(mushafPageProvider(widget.page));
        }
      }());
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(mushafPageProvider(widget.page));
    return data.when(
      loading: () =>
          const ColoredBox(color: mushafPaperColor, child: IqroLoading()),
      error: (error, stack) => ColoredBox(
        color: mushafPaperColor,
        child: IqroAsyncError(
          title: context.l10n.noQuranData,
          message: context.l10n.networkError,
          onRetry: () {
            ref.invalidate(mushafRenditionsProvider);
            ref.invalidate(mushafPageProvider(widget.page));
          },
        ),
      ),
      data: _buildPage,
    );
  }

  /// The page's rules and their reference when tajweed applies to it.
  _PageTajweed? _tajweed(MushafPageData pageData) {
    if (widget.onTajweedWord == null ||
        pageData.foundation?.sourceId != tajweedMushafId) {
      return null;
    }
    final reference = ref.watch(tajweedRulesProvider).valueOrNull;
    final page = ref.watch(tajweedPageProvider(widget.page)).valueOrNull;
    return reference == null || page == null
        ? null
        : (reference: reference, page: page);
  }

  bool _openTajweedWord(
    _PageTajweed tajweed,
    QuranAyahReference ayah,
    int position,
  ) {
    final word = tajweed.page.ayah(ayah.key)?.word(position);
    if (word == null || word.rules.isEmpty) return false;
    widget.onTajweedWord!(ayah);
    unawaited(
      showTajweedSheet(
        context,
        reference: tajweed.reference,
        ayahs: tajweed.page.ayahs,
        wholePage: true,
        selection: TajweedWordSelection(ayah.key, position),
        recitation: widget.tajweedRecitation,
        onSelectWord: _selectFrom,
      ),
    );
    return true;
  }

  /// «Select from here» on a word card: the word becomes the selection.
  ValueChanged<TajweedWordSelection>? get _selectFrom {
    final onWordRange = widget.onWordRange;
    if (onWordRange == null) return null;
    return (selection) {
      final [surah, ayah] = selection.verseKey
          .split(':')
          .map(int.parse)
          .toList();
      onWordRange(
        QuranWordRange.single(QuranWord(surah, ayah, selection.position)),
        1,
      );
    };
  }

  // The legend sits on the light paper in both app themes.
  static final _paperTheme = IqroTheme.light();

  Widget _buildPage(MushafPageData pageData) {
    final viewport = MediaQuery.sizeOf(context);
    final portrait = viewport.height >= viewport.width;
    // The surah, juz and page number grow with the page as on the site:
    // 2.6% of its width, 16 to 24 px.
    final labelStyle = TextStyle(
      color: mushafInkColor,
      fontSize: (viewport.width * .026).clamp(16, 24).toDouble(),
      fontWeight: FontWeight.w600,
    );
    final tajweed = _tajweed(pageData);
    final surahNumber = pageData.firstAyahReference?.surah;
    final surah = widget.surahs
        .where((s) => s.number == surahNumber)
        .firstOrNull;
    final juz = widget.divisions
        .where((d) => d.containsAyah(pageData.ayahReferences.firstOrNull))
        .firstOrNull;
    return ColoredBox(
      color: mushafPaperColor,
      child: Column(
        children: <Widget>[
          if (portrait)
            _pageLabel(
              key: const ValueKey('mushaf-page-header'),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 12, 6),
              // Arabic in every interface language, as in a printed Mushaf.
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    flex: 3,
                    child: Text(
                      'سورة ${surah?.nameAr ?? (surahNumber == null ? '' : arabicIndicDigits(surahNumber))}',
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      'الجزء ${juz == null ? '—' : arabicIndicDigits(juz.number)}',
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            // Header/footer appear only in portrait. Preserve the raster subtree
            // when its sibling index changes, including its decoded frame.
            key: const ValueKey('native-mushaf-raster'),
            child: _buildRaster(pageData, tajweed),
          ),
          if (portrait && tajweed != null && tajweed.page.rules.isNotEmpty)
            _pageLabel(
              key: const ValueKey('mushaf-tajweed-legend'),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 0),
              child: IgnorePointer(
                ignoring: !widget.showPageLabels,
                child: Theme(
                  data: _paperTheme,
                  child: TajweedLegend(
                    title: context.l10n.tajweedLegendPage,
                    rules: tajweed.reference.present(tajweed.page.rules),
                    singleLine: true,
                    onSelected: (code) => showTajweedSheet(
                      context,
                      reference: tajweed.reference,
                      ayahs: tajweed.page.ayahs,
                      wholePage: true,
                      selection: TajweedRuleSelection(code),
                      recitation: widget.tajweedRecitation,
                      onSelectWord: _selectFrom,
                    ),
                  ),
                ),
              ),
            ),
          if (portrait)
            _pageLabel(
              key: const ValueKey('mushaf-page-footer'),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 14),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1EBE1),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFC7BBA7),
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.bookmark_border_rounded,
                        color: mushafAccentColor,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(arabicIndicDigits(widget.page), style: labelStyle),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pageLabel({
    required Key key,
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) {
    return AnimatedOpacity(
      key: key,
      opacity: widget.showPageLabels ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      child: Padding(padding: padding, child: child),
    );
  }

  // InteractiveViewer's scale recognizer also claims a one-finger drag past the
  // pan slop, even with panning disabled. Being deeper than the PageView it
  // sees the first move first, so a fast swipe was swallowed and the page did
  // not turn. While panning is off, raise its one-finger slop so swipes reach
  // the PageView; pinch zoom uses the separate scale slop and is unaffected.
  static const _pinchOnlyTouchSlop = 1e4;

  Widget _withPageSwipePriority({
    required bool panEnabled,
    required Widget child,
  }) {
    // Always wrap, so toggling panning (zoom, rotation) only changes the data
    // and never remounts the page subtree with its decoded frame.
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: panEnabled
          ? media
          : media.copyWith(
              gestureSettings: const DeviceGestureSettings(
                touchSlop: _pinchOnlyTouchSlop,
              ),
            ),
      child: child,
    );
  }

  /// Page content keeps normal slops, so a drag still cancels an ayah tap.
  /// This State's context sits above the override and still has them.
  Widget _restoreGestureSettings(Widget child) {
    final pageSettings = MediaQuery.gestureSettingsOf(context);
    return Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(gestureSettings: pageSettings),
        child: child,
      ),
    );
  }

  Widget _buildRaster(MushafPageData pageData, _PageTajweed? tajweed) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
        final layout = calculateMushafPageLayout(
          viewport: Size(constraints.maxWidth, constraints.maxHeight),
          source: Size(
            pageData.imageWidth.toDouble(),
            pageData.imageHeight.toDouble(),
          ),
        );
        _scrollsDown = layout.fillsLandscapeWidth;
        _pageHeight = layout.height;
        final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
        if (pageData.foundation != null) {
          return ClipRect(
            child: _withPageSwipePriority(
              panEnabled: _scale > 1.01 || layout.fillsLandscapeWidth,
              child: InteractiveViewer(
                transformationController: _transformationController,
                constrained: false,
                // Zoom matrices use viewport coordinates. Center the page inside
                // that viewport, not around the Transform's alignment origin.
                alignment: Alignment.topLeft,
                minScale: 1,
                maxScale: 3,
                panEnabled: _scale > 1.01 || layout.fillsLandscapeWidth,
                panAxis: layout.fillsLandscapeWidth && _scale <= 1.01
                    ? PanAxis.vertical
                    : PanAxis.free,
                onInteractionStart: (_) {
                  _touching = true;
                  _follow.stop();
                },
                onInteractionEnd: (_) {
                  _touching = false;
                  final scale = _transformationController.value
                      .getMaxScaleOnAxis();
                  setState(() => _scale = scale);
                  widget.onScale(scale);
                },
                child: _restoreGestureSettings(
                  SizedBox(
                    width: _viewportSize.width,
                    height: math.max(_viewportSize.height, layout.height),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onBackgroundTap,
                      child: Align(
                        alignment: layout.fillsLandscapeWidth
                            ? Alignment.topCenter
                            : Alignment.center,
                        child: SizedBox(
                          width: layout.width,
                          height: layout.height,
                          child: FoundationMushafPageContent(
                            key: ValueKey(
                              '${pageData.editionCode}:${pageData.contentVersion}:${pageData.number}',
                            ),
                            page: pageData.foundation!,
                            selected: widget.selectedAyah,
                            playing: widget.playingAyah,
                            highlightColors: widget.highlightColors,
                            onSelect: widget.onSelectAyah,
                            onOpen: widget.onOpenAyah,
                            onBackgroundTap: widget.onBackgroundTap,
                            onSelectWord: tajweed == null
                                ? null
                                : (ayah, position) =>
                                      _openTajweedWord(tajweed, ayah, position),
                            wordRange: widget.wordRange,
                            playingWord: widget.playingWord,
                            onWordRange: widget.onWordRange,
                            surahs: widget.surahs,
                            onPainted: widget.onPainted,
                            onPlayingBounds: _showPlaying,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        final asset = pageData.bestAssetFor(
          layout.fillsLandscapeWidth ? layout.width : _viewportSize.width,
          devicePixelRatio,
        );
        if (asset == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                context.l10n.noQuranData,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        _refreshResolutionIfNeeded(
          pageData,
          logicalWidth: layout.width,
          devicePixelRatio: devicePixelRatio,
        );
        _loadAsset(pageData, asset);
        final rasterIdentity =
            '${pageData.editionCode}:${pageData.contentVersion}:${pageData.number}';
        final rasterLayout = MushafRasterLayout.page(
          page: pageData,
          size: layout.fillsLandscapeWidth
              ? Size(layout.width, layout.height)
              : _viewportSize,
          portrait: !layout.fillsLandscapeWidth,
        );
        final playing = pageData.regions
            .where((region) => region.ayah == widget.playingAyah)
            .map((region) => rasterLayout.regionPath(region).getBounds())
            .fold<Rect?>(
              null,
              (all, rect) => all == null ? rect : all.expandToInclude(rect),
            );
        if (playing != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _showPlaying(playing),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onBackgroundTap,
          child: ClipRect(
            child: _withPageSwipePriority(
              panEnabled: _scale > 1.01 || layout.fillsLandscapeWidth,
              child: InteractiveViewer(
                transformationController: _transformationController,
                constrained: false,
                alignment: layout.fillsLandscapeWidth
                    ? Alignment.topCenter
                    : Alignment.center,
                minScale: 1,
                maxScale: 3,
                panEnabled: _scale > 1.01 || layout.fillsLandscapeWidth,
                panAxis: layout.fillsLandscapeWidth && _scale <= 1.01
                    ? PanAxis.vertical
                    : PanAxis.free,
                scaleEnabled: true,
                clipBehavior: Clip.none,
                onInteractionStart: (_) {
                  _touching = true;
                  _follow.stop();
                },
                onInteractionEnd: (_) {
                  _touching = false;
                  final scale = _transformationController.value
                      .getMaxScaleOnAxis();
                  setState(() => _scale = scale);
                  widget.onScale(scale);
                },
                child: _restoreGestureSettings(
                  Transform.translate(
                    offset: Offset(
                      layout.fillsLandscapeWidth ? layout.horizontalOffset : 0,
                      0,
                    ),
                    child: SizedBox(
                      width: rasterLayout.size.width,
                      height: rasterLayout.size.height,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          final point = rasterLayout.sourcePointAt(
                            details.localPosition,
                          );
                          final ayah = point == null
                              ? null
                              : pageData.ayahAt(point.dx, point.dy);
                          if (ayah == null) {
                            widget.onBackgroundTap();
                          } else {
                            widget.onSelectAyah(ayah);
                          }
                        },
                        onLongPressStart: (details) {
                          final point = rasterLayout.sourcePointAt(
                            details.localPosition,
                          );
                          final ayah = point == null
                              ? null
                              : pageData.ayahAt(point.dx, point.dy);
                          if (ayah != null) widget.onOpenAyah(ayah);
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            FutureBuilder<File>(
                              // Never retain a previous edition/page's file while
                              // loading new content, even when geometry is similar.
                              key: ValueKey(rasterIdentity),
                              future: _assetFile,
                              builder: (context, snapshot) {
                                final file = snapshot.data;
                                if (file != null) {
                                  return RepaintBoundary(
                                    child: Semantics(
                                      label:
                                          '${context.l10n.mushafMode}, ${context.l10n.page} ${widget.page}',
                                      image: true,
                                      child: MushafRaster(
                                        file: file,
                                        continuityKey: rasterIdentity,
                                        builder: (image) {
                                          _reportPainted(rasterIdentity);
                                          return CustomPaint(
                                            painter: MushafRasterPainter(
                                              image: image,
                                              layout: rasterLayout,
                                            ),
                                          );
                                        },
                                        fallback: IqroAsyncError(
                                          title: context.l10n.noQuranData,
                                          onRetry: () =>
                                              _retryAsset(pageData, asset),
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                if (snapshot.hasError) {
                                  return IqroAsyncError(
                                    title: context.l10n.noQuranData,
                                    message: context.l10n.networkError,
                                    onRetry: () => _retryAsset(pageData, asset),
                                  );
                                }
                                return const IqroLoading();
                              },
                            ),
                            RepaintBoundary(
                              child: CustomPaint(
                                painter: _AyahRegionPainter(
                                  regions: pageData.regions,
                                  selectedAyah: widget.selectedAyah,
                                  playingAyah: widget.playingAyah,
                                  highlightColors: widget.highlightColors,
                                  layout: rasterLayout,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AyahRegionPainter extends CustomPainter {
  const _AyahRegionPainter({
    required this.regions,
    required this.selectedAyah,
    required this.playingAyah,
    required this.highlightColors,
    required this.layout,
  });

  final List<MushafAyahRegion> regions;
  final QuranAyahReference? selectedAyah;
  final QuranAyahReference? playingAyah;
  final Map<QuranAyahReference, String> highlightColors;
  final MushafRasterLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final selectedFill = Paint()
      ..color = const Color(0x33857154)
      ..style = PaintingStyle.fill;
    final selectedStroke = Paint()
      ..color = const Color(0x99857154)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final playingFill = Paint()
      ..color = const Color(0x520B8068)
      ..style = PaintingStyle.fill;
    final playingStroke = Paint()
      ..color = const Color(0xC20B6B57)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Per-line regions of one ayah are joined, so the fill and outline do not
    // show seams between lines.
    final paths = <QuranAyahReference, Path>{};
    for (final region in regions) {
      if (!highlightColors.containsKey(region.ayah) &&
          region.ayah != selectedAyah &&
          region.ayah != playingAyah) {
        continue;
      }
      final path = layout.regionPath(region);
      paths.update(
        region.ayah,
        (joined) => Path.combine(PathOperation.union, joined, path),
        ifAbsent: () => path,
      );
    }
    for (final MapEntry(key: ayah, value: path) in paths.entries) {
      final highlightColor = highlightColors[ayah];
      final selected = ayah == selectedAyah;
      final playing = ayah == playingAyah;
      if (highlightColor != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = ayahHighlightColor(highlightColor).withValues(alpha: .4),
        );
      }
      if (playing) {
        if (highlightColor == null) canvas.drawPath(path, playingFill);
        canvas.drawPath(path, playingStroke);
      } else if (selected) {
        if (highlightColor == null) canvas.drawPath(path, selectedFill);
        canvas.drawPath(path, selectedStroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AyahRegionPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.selectedAyah != selectedAyah ||
        oldDelegate.playingAyah != playingAyah ||
        !mapEquals(oldDelegate.highlightColors, highlightColors) ||
        !identical(oldDelegate.regions, regions);
  }
}
