import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/design_system/iqro_widgets.dart';
import '../../core/storage/preferences_store.dart';
import '../../core/theme/iqro_theme.dart';
import 'quran_models.dart';
import 'quran_search.dart';

/// Search of the Quran's text and of the reader's translation. A number like
/// «2:255» and the name of a surah lead straight to the place.
class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({
    this.initialQuery = '',
    this.search,
    this.onOpen,
    super.key,
  });

  /// What a link to the search asked for: searched at once.
  final String initialQuery;

  /// The search itself; the server's unless a test gives another.
  final QuranSearchFetcher? search;

  /// Opens an ayah; the reader of the chosen mode unless a test gives another.
  final void Function(int surah, int ayah, int? page)? onOpen;

  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String _submitted = '';
  int _request = 0;
  bool _loading = false;
  bool _failed = false;
  bool _loadingMore = false;
  int _count = 0;
  int _page = 0;
  bool _hasNext = false;
  List<QuranSearchResult> _results = const <QuranSearchResult>[];

  @override
  void initState() {
    super.initState();
    final query = widget.initialQuery.trim();
    if (query.isEmpty) return;
    _controller.text = query;
    _query = query;
    if (quranSearchLongEnough(query)) {
      // The language of the search is read from the context.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run(query);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<QuranSearchPage> _fetch(String query, {required int page}) {
    final custom = widget.search;
    if (custom != null) return custom(query, page: page);
    return ref
        .read(quranRepositoryProvider)
        .search(
          query,
          language: Localizations.localeOf(context).languageCode,
          translationSourceId: ref
              .read(appPreferencesProvider)
              .preferredTranslationSourceId,
          page: page,
        );
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    setState(() => _query = query);
    if (!quranSearchLongEnough(query)) {
      _request += 1;
      setState(() {
        _submitted = '';
        _loading = false;
        _failed = false;
        _results = const <QuranSearchResult>[];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _run(query));
  }

  Future<void> _run(String query) async {
    final request = ++_request;
    setState(() {
      _submitted = query;
      _loading = true;
      _failed = false;
      _results = const <QuranSearchResult>[];
    });
    try {
      final found = await _fetch(query, page: 1);
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _count = found.count;
        _page = 1;
        _hasNext = found.hasNext;
        _results = found.results;
      });
    } on Object {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    final request = _request;
    setState(() => _loadingMore = true);
    try {
      final found = await _fetch(_submitted, page: _page + 1);
      if (!mounted || request != _request) return;
      setState(() {
        _page += 1;
        _hasNext = found.hasNext;
        _results = <QuranSearchResult>[..._results, ...found.results];
      });
    } on Object {
      if (!mounted || request != _request) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.quranSearchOffline)));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _open(int surah, int ayah, int? page) {
    final custom = widget.onOpen;
    if (custom != null) return custom(surah, ayah, page);
    FocusScope.of(context).unfocus();
    if (ref.read(appPreferencesProvider).readerMode == ReaderMode.mushaf) {
      final surahs =
          ref.read(quranCatalogProvider).valueOrNull?.surahs ?? const <Surah>[];
      final first = surahs
          .where((item) => item.number == surah)
          .firstOrNull
          ?.firstPage;
      context.push(
        '/mushaf?page=${page ?? first ?? 1}&surah=$surah&ayah=$ayah',
      );
    } else {
      context.push('/reader/$surah?ayah=$ayah');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final surahs =
        ref.watch(quranCatalogProvider).valueOrNull?.surahs ?? const <Surah>[];
    final reference = quranSearchReference(_query, surahs);
    final named = reference == null
        ? quranSearchSurahs(_query, surahs)
        : const <Surah>[];
    String surahName(int number) =>
        surahs
            .where((item) => item.number == number)
            .firstOrNull
            ?.nameFor(locale) ??
        '${context.l10n.surah} $number';
    final jumps = <Widget>[
      if (reference != null)
        _JumpRow(
          key: const ValueKey('quran-search-reference'),
          title:
              '${reference.surah.nameFor(locale)} · ${context.l10n.ayah} ${reference.ayah}',
          subtitle: '${reference.surah.number}:${reference.ayah}',
          onTap: () => _open(reference.surah.number, reference.ayah, null),
        ),
      for (final surah in named)
        _JumpRow(
          key: ValueKey('quran-search-surah-${surah.number}'),
          title: '${surah.number}. ${surah.nameFor(locale)}',
          subtitle: context.l10n.surah,
          onTap: () => _open(surah.number, 1, surah.firstPage),
        ),
    ];

    final Widget body;
    if (_query.isEmpty) {
      body = _Note(text: context.l10n.quranSearchIntro);
    } else if (!quranSearchLongEnough(_query)) {
      body = jumps.isEmpty
          ? _Note(text: context.l10n.duaSearchMinCharacters)
          : ListView(children: jumps);
    } else if (_failed) {
      body = ListView(
        children: <Widget>[
          ...jumps,
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: IqroAsyncError(
              title: context.l10n.quranSearchOffline,
              onRetry: () => _run(_query),
            ),
          ),
        ],
      );
    } else if (_loading || _submitted != _query) {
      body = ListView(
        children: <Widget>[
          ...jumps,
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: IqroLoading(),
          ),
        ],
      );
    } else if (_results.isEmpty) {
      body = ListView(
        children: <Widget>[
          ...jumps,
          if (jumps.isEmpty) _Note(text: context.l10n.quranSearchEmpty),
        ],
      );
    } else {
      body = ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: jumps.length + _results.length + 2,
        itemBuilder: (context, index) {
          if (index < jumps.length) return jumps[index];
          if (index == jumps.length) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
              child: Text(
                context.l10n.quranSearchCount(_count),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            );
          }
          final item = index - jumps.length - 1;
          if (item == _results.length) {
            if (!_hasNext) return const SizedBox(height: 24);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: _loadingMore
                    ? const IqroLoading()
                    : OutlinedButton(
                        key: const ValueKey('quran-search-more'),
                        onPressed: _more,
                        child: Text(context.l10n.quranSearchMore),
                      ),
              ),
            );
          }
          final result = _results[item];
          return _ResultCard(
            result: result,
            title:
                '${surahName(result.surah)} · ${result.surah}:${result.ayah}',
            onTap: () => _open(result.surah, result.ayah, result.page),
          );
        },
      );
    }

    return Scaffold(
      appBar: IqroTopBar(title: context.l10n.quranSearchTitle),
      body: IqroPage(
        scrollable: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SearchBar(
              key: const ValueKey('quran-search-field'),
              controller: _controller,
              autoFocus: widget.initialQuery.trim().isEmpty,
              hintText: context.l10n.quranSearchHint,
              leading: const Icon(Icons.search),
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (value) {
                _debounce?.cancel();
                final query = value.trim();
                if (quranSearchLongEnough(query)) _run(query);
              },
              trailing: <Widget>[
                if (_query.isNotEmpty)
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).deleteButtonTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

class _JumpRow extends StatelessWidget {
  const _JumpRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: IqroCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          const Icon(Icons.subdirectory_arrow_right),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.title,
    required this.onTap,
  });

  final QuranSearchResult result;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marked = TextStyle(
      backgroundColor: theme.colorScheme.primary.withValues(alpha: .22),
    );
    final translation = result.translation;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IqroCard(
        key: ValueKey('quran-search-result-${result.surah}-${result.ayah}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(title, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: quranSearchSpans(
                  result.text,
                  result.textHighlights,
                  marked,
                ),
              ),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.start,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: IqroTheme.arabicFontFamily,
                fontSize: 22,
                height: 1.9,
                color: IqroTheme.arabicInk(context),
              ),
            ),
            if (translation != null && translation.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(
                  children: quranSearchSpans(
                    translation,
                    result.translationHighlights,
                    marked.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
