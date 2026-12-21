import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../data/book.dart';
import '../data/library_store.dart';
import '../data/reader_prefs.dart';
import 'epub_panels.dart';

class EpubReaderScreen extends StatefulWidget {
  const EpubReaderScreen({
    super.key,
    required this.book,
    required this.store,
    required this.prefs,
  });

  final Book book;
  final LibraryStore store;
  final ReaderPrefs prefs;

  @override
  State<EpubReaderScreen> createState() => _EpubReaderScreenState();
}

class _EpubReaderScreenState extends State<EpubReaderScreen> {
  // Tiap potongan di-encode base64 sendiri-sendiri dan di-decode terpisah di JS.
  static const _chunkBytes = 384 * 1024;

  InAppWebViewController? _web;
  String? _html;
  String? _error;
  bool _ready = false;
  bool _bookSent = false;
  bool _showChrome = true;
  double _progress = 0;
  String? _cfi;
  String _chapter = '';
  List<TocItem> _toc = const [];
  final ValueNotifier<SearchState> _search = ValueNotifier(const SearchState());
  int _searchToken = 0;

  @override
  void initState() {
    super.initState();
    widget.prefs.addListener(_applyPrefs);
    _loadHtml();
  }

  @override
  void dispose() {
    _web?.evaluateJavascript(source: 'cancelSearch()');
    _search.dispose();
    widget.prefs.removeListener(_applyPrefs);
    super.dispose();
  }

  Future<void> _loadHtml() async {
    try {
      final page = await rootBundle.loadString('assets/reader/reader.html');
      final jszip = await rootBundle.loadString('assets/reader/jszip.min.js');
      final epubjs = await rootBundle.loadString('assets/reader/epub.min.js');
      if (!mounted) return;
      setState(() {
        _html = page
            .replaceFirst('/*JSZIP*/', jszip)
            .replaceFirst('/*EPUBJS*/', epubjs);
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat pembaca: $e');
    }
  }

  Future<void> _sendBook() async {
    final web = _web;
    if (web == null || _bookSent) return;
    _bookSent = true;
    try {
      final file = File(widget.book.path);
      final raf = await file.open();
      try {
        final length = await raf.length();
        var sent = 0;
        while (sent < length) {
          final bytes = await raf.read(_chunkBytes);
          if (bytes.isEmpty) break;
          sent += bytes.length;
          await web.evaluateJavascript(
              source: 'pushChunk("${base64Encode(bytes)}")');
        }
      } finally {
        await raf.close();
      }
      final p = widget.prefs;
      final options = jsonEncode({
        'theme': p.theme.name,
        'fontPercent': p.fontPercent,
        'lineHeight': p.lineHeight,
        'fontFamily': p.font.css,
        'textAlign': _alignCss(p.align),
        'marginPx': p.margin.px,
      });
      final cfi = jsonEncode(widget.book.lastCfi);
      await web.evaluateJavascript(source: 'openBook($cfi, $options)');
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membuka buku: $e');
    }
  }

  static String _alignCss(ReaderAlign a) => switch (a) {
        ReaderAlign.book => '',
        ReaderAlign.left => 'left',
        ReaderAlign.justify => 'justify',
      };

  void _applyPrefs() {
    final web = _web;
    if (web == null || !_ready) return;
    final p = widget.prefs;
    web.evaluateJavascript(source: 'setTheme("${p.theme.name}")');
    web.evaluateJavascript(source: 'setFontPercent(${p.fontPercent})');
    web.evaluateJavascript(source: 'setLineHeight(${p.lineHeight})');
    web.evaluateJavascript(source: 'setFontFamily(${jsonEncode(p.font.css)})');
    web.evaluateJavascript(source: 'setAlign(${jsonEncode(_alignCss(p.align))})');
    web.evaluateJavascript(source: 'setMarginPx(${p.margin.px})');
    setState(() {});
  }

  void _registerHandlers(InAppWebViewController c) {
    c.addJavaScriptHandler(
      handlerName: 'onReady',
      callback: (_) {
        if (mounted) setState(() => _ready = true);
        _applyPrefs();
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'onRelocated',
      callback: (args) {
        if (args.isEmpty) return;
        final cfi = args[0] as String;
        final pct = args.length > 1 ? (args[1] as num).toDouble() : 0.0;
        final chapter = args.length > 2 ? (args[2] as String?) ?? '' : '';
        widget.store.updateEpubProgress(widget.book, cfi, pct);
        if (mounted) {
          setState(() {
            _cfi = cfi;
            _chapter = chapter;
            _progress = pct;
          });
        }
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'onToc',
      callback: (args) {
        if (args.isEmpty) return;
        final items = (args[0] as List<dynamic>).map((e) {
          final m = e as Map<dynamic, dynamic>;
          return TocItem(
            (m['label'] as String?) ?? '',
            (m['href'] as String?) ?? '',
            (m['depth'] as num?)?.toInt() ?? 0,
          );
        }).toList();
        if (mounted) setState(() => _toc = items);
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'onSearchResults',
      callback: (args) {
        if (args.length < 3) return;
        if ((args[0] as num).toInt() != _searchToken) return;
        final results = (args[1] as List<dynamic>).map((e) {
          final m = e as Map<dynamic, dynamic>;
          return SearchResult(
            (m['cfi'] as String?) ?? '',
            (m['excerpt'] as String?) ?? '',
            (m['chapter'] as String?) ?? '',
          );
        }).toList();
        final done = args[2] == true;
        _search.value = SearchState(
          query: _search.value.query,
          results: results,
          searching: !done,
          done: done,
        );
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'onToggleChrome',
      callback: (_) {
        if (mounted) setState(() => _showChrome = !_showChrome);
      },
    );
    c.addJavaScriptHandler(
      handlerName: 'onError',
      callback: (args) {
        if (mounted) {
          setState(() => _error = 'Buku tidak dapat dibuka: ${args.firstOrNull}');
        }
      },
    );
  }

  Color get _background => switch (widget.prefs.theme) {
        ReaderTheme.light => const Color(0xFFFFFFFF),
        ReaderTheme.sepia => const Color(0xFFF4ECD8),
        ReaderTheme.dark => const Color(0xFF121212),
      };

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SingleChildScrollView(
        child: _SettingsSheet(prefs: widget.prefs),
      ),
    );
  }

  bool get _isBookmarked =>
      _cfi != null && widget.book.bookmarks.any((b) => b.cfi == _cfi);

  Future<void> _toggleBookmark() async {
    final cfi = _cfi;
    if (cfi == null) return;
    final existing =
        widget.book.bookmarks.where((b) => b.cfi == cfi).firstOrNull;
    if (existing != null) {
      await widget.store.removeBookmark(widget.book, existing);
    } else {
      final pct = (_progress * 100).round();
      await widget.store.addBookmark(
        widget.book,
        Bookmark(
          cfi: cfi,
          label: _chapter.isEmpty ? 'Halaman ($pct%)' : _chapter,
          progress: _progress,
        ),
      );
    }
    if (mounted) setState(() {});
  }

  void _jump(String target) {
    Navigator.of(context).pop();
    _web?.evaluateJavascript(source: 'goTo(${jsonEncode(target)})');
  }

  void _openContents() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => ContentsSheet(
        book: widget.book,
        store: widget.store,
        toc: _toc,
        onJump: _jump,
      ),
    );
  }

  void _startSearch(String query) {
    _searchToken++;
    _search.value = SearchState(query: query, searching: true);
    _web?.evaluateJavascript(
        source: 'searchBook(${jsonEncode(query)}, $_searchToken)');
  }

  void _openSearch() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SearchSheet(
        state: _search,
        onSearch: _startSearch,
        onSelect: (r) {
          Navigator.of(ctx).pop();
          setState(() => _showChrome = false);
          _web?.evaluateJavascript(
              source: 'goToResult(${jsonEncode(r.cfi)})');
        },
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final dark = widget.prefs.theme == ReaderTheme.dark;
    final fg = dark ? Colors.white70 : Colors.black87;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Stack(
          children: [
            if (_error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, style: TextStyle(color: fg)),
                ),
              )
            else if (_html == null)
              const Center(child: CircularProgressIndicator())
            else
              InAppWebView(
                initialData: InAppWebViewInitialData(
                  data: _html!,
                  baseUrl: WebUri('about:blank'),
                ),
                initialSettings: InAppWebViewSettings(
                  transparentBackground: true,
                  javaScriptEnabled: true,
                  allowFileAccess: false,
                  allowContentAccess: false,
                  supportZoom: false,
                  disableContextMenu: true,
                  useShouldOverrideUrlLoading: true,
                ),
                // Konten buku tidak boleh membuka alamat luar.
                shouldOverrideUrlLoading: (_, action) async =>
                    NavigationActionPolicy.CANCEL,
                onWebViewCreated: _onWebViewCreated,
                onLoadStop: (_, _) => _sendBook(),
              ),
            if (_html != null && !_ready && _error == null)
              const Center(child: CircularProgressIndicator()),
            if (_showChrome) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Material(
                  color: _background.withValues(alpha: 0.95),
                  child: Row(
                    children: [
                      BackButton(color: fg),
                      Expanded(
                        child: Text(
                          widget.book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fg, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.search, color: fg),
                        tooltip: 'Cari',
                        onPressed: _ready ? _openSearch : null,
                      ),
                      IconButton(
                        icon: Icon(
                          _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          color: fg,
                        ),
                        tooltip: 'Penanda',
                        onPressed: _cfi == null ? null : _toggleBookmark,
                      ),
                      IconButton(
                        icon: Icon(Icons.list, color: fg),
                        tooltip: 'Daftar isi dan penanda',
                        onPressed: _openContents,
                      ),
                      IconButton(
                        icon: Icon(Icons.text_fields, color: fg),
                        tooltip: 'Tampilan',
                        onPressed: _openSettings,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  color: _background.withValues(alpha: 0.95),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: _progress.clamp(0.0, 1.0),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${(_progress * 100).round()}%',
                            style: TextStyle(color: fg)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _onWebViewCreated(InAppWebViewController c) {
    _web = c;
    _registerHandlers(c);
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.prefs});

  final ReaderPrefs prefs;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tema', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ReaderTheme>(
                segments: const [
                  ButtonSegment(value: ReaderTheme.light, label: Text('Terang')),
                  ButtonSegment(value: ReaderTheme.sepia, label: Text('Sepia')),
                  ButtonSegment(value: ReaderTheme.dark, label: Text('Gelap')),
                ],
                selected: {prefs.theme},
                onSelectionChanged: (s) => prefs.setTheme(s.first),
              ),
              const SizedBox(height: 20),
              Text('Jenis huruf', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in ReaderFont.values)
                    ChoiceChip(
                      label: Text(f.label),
                      selected: prefs.font == f,
                      onSelected: (_) => prefs.setFont(f),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Ukuran huruf: ${prefs.fontPercent}%',
                  style: Theme.of(context).textTheme.titleSmall),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.text_decrease),
                    onPressed: () => prefs
                        .setFontPercent(prefs.fontPercent - ReaderPrefs.fontStep),
                  ),
                  Expanded(
                    child: Slider(
                      min: ReaderPrefs.minFont.toDouble(),
                      max: ReaderPrefs.maxFont.toDouble(),
                      divisions:
                          (ReaderPrefs.maxFont - ReaderPrefs.minFont) ~/
                              ReaderPrefs.fontStep,
                      value: prefs.fontPercent.toDouble(),
                      onChanged: (v) => prefs.setFontPercent(v.round()),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.text_increase),
                    onPressed: () => prefs
                        .setFontPercent(prefs.fontPercent + ReaderPrefs.fontStep),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Jarak antarbaris: ${prefs.lineHeight.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.titleSmall),
              Slider(
                min: 1.2,
                max: 2.2,
                divisions: 10,
                value: prefs.lineHeight,
                onChanged: prefs.setLineHeight,
              ),
              const SizedBox(height: 12),
              Text('Perataan teks', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ReaderAlign>(
                segments: [
                  for (final a in ReaderAlign.values)
                    ButtonSegment(value: a, label: Text(a.label)),
                ],
                selected: {prefs.align},
                onSelectionChanged: (s) => prefs.setAlign(s.first),
              ),
              const SizedBox(height: 16),
              Text('Margin', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ReaderMargin>(
                segments: [
                  for (final m in ReaderMargin.values)
                    ButtonSegment(value: m, label: Text(m.label)),
                ],
                selected: {prefs.margin},
                onSelectionChanged: (s) => prefs.setMargin(s.first),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
