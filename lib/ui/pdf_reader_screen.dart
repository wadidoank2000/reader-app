import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../data/book.dart';
import '../data/library_store.dart';
import 'epub_panels.dart';

class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({super.key, required this.book, required this.store});

  final Book book;
  final LibraryStore store;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  static const _maxSearchResults = 100;

  final PdfViewerController _controller = PdfViewerController();
  PdfTextSearcher? _searcher;
  final ValueNotifier<SearchState> _search = ValueNotifier(const SearchState());
  String _query = '';

  bool _ready = false;
  int _page = 1;
  int _pageCount = 0;
  List<TocItem> _toc = const [];

  @override
  void initState() {
    super.initState();
    _page = widget.book.lastPage;
  }

  @override
  void dispose() {
    _searcher?.removeListener(_onSearchChanged);
    _searcher?.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _onViewerReady(
      PdfDocument document, PdfViewerController controller) async {
    final searcher = PdfTextSearcher(controller)..addListener(_onSearchChanged);
    if (!mounted) {
      searcher.dispose();
      return;
    }
    setState(() {
      _searcher = searcher;
      _ready = true;
      _pageCount = controller.pageCount;
    });

    try {
      final outline = await document.loadOutline();
      final items = <TocItem>[];
      void walk(List<PdfOutlineNode> nodes, int depth) {
        for (final n in nodes) {
          final dest = n.dest;
          if (dest != null) {
            items.add(TocItem(n.title.trim(), 'page:${dest.pageNumber}', depth));
          }
          walk(n.children, depth + 1);
        }
      }

      walk(outline, 0);
      if (mounted) setState(() => _toc = items);
    } catch (_) {
      // Tidak semua PDF punya daftar isi.
    }
  }

  // ---- Penanda ----

  bool get _isBookmarked =>
      widget.book.bookmarks.any((b) => b.page == _page);

  Future<void> _toggleBookmark() async {
    final existing =
        widget.book.bookmarks.where((b) => b.page == _page).firstOrNull;
    if (existing != null) {
      await widget.store.removeBookmark(widget.book, existing);
    } else {
      await widget.store.addBookmark(
        widget.book,
        Bookmark(
          page: _page,
          label: 'Halaman $_page',
          progress: _pageCount == 0 ? 0 : _page / _pageCount,
        ),
      );
    }
    if (mounted) setState(() {});
  }

  void _jump(String target) {
    Navigator.of(context).pop();
    _goToTarget(target);
  }

  void _goToTarget(String target) {
    if (!target.startsWith('page:')) return;
    final n = int.tryParse(target.substring(5));
    if (n == null || n < 1) return;
    _controller.goToPage(pageNumber: n);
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

  // ---- Pencarian ----

  String _excerpt(PdfPageTextRange m) {
    final text = m.pageText.fullText;
    final from = math.max(0, m.start - 40);
    final to = math.min(text.length, m.end + 60);
    return text.substring(from, to).replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  void _onSearchChanged() {
    final s = _searcher;
    if (s == null || _query.isEmpty) return;
    final results = <SearchResult>[];
    final matches = s.matches;
    for (var i = 0; i < matches.length && i < _maxSearchResults; i++) {
      final m = matches[i];
      results.add(SearchResult('$i', _excerpt(m), 'Halaman ${m.pageNumber}'));
    }
    _search.value = SearchState(
      query: _query,
      results: results,
      searching: s.isSearching,
      done: !s.isSearching,
    );
  }

  void _startSearch(String query) {
    final s = _searcher;
    if (s == null) return;
    _query = query;
    _search.value = SearchState(query: query, searching: true);
    s.startTextSearch(
      query,
      caseInsensitive: true,
      goToFirstMatch: false,
      searchImmediately: true,
      maxResults: _maxSearchResults,
    );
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
          final index = int.tryParse(r.cfi);
          if (index != null) _searcher?.goToMatchOfIndex(index);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    return Scaffold(
      appBar: AppBar(
        title: Text(book.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Cari',
            onPressed: _ready ? _openSearch : null,
          ),
          IconButton(
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            tooltip: 'Penanda',
            onPressed: _ready ? _toggleBookmark : null,
          ),
          IconButton(
            icon: const Icon(Icons.list),
            tooltip: 'Daftar isi dan penanda',
            onPressed: _ready ? _openContents : null,
          ),
        ],
      ),
      body: Stack(
        children: [
          PdfViewer.file(
            book.path,
            controller: _controller,
            initialPageNumber: book.lastPage,
            params: PdfViewerParams(
              // Jaga halaman tetap pas dengan lebar layar, termasuk saat diputar.
              sizeDelegateProvider:
                  const PdfViewerSizeDelegateProviderSmart(smartMaxScale: 3.0),
              onViewerReady: _onViewerReady,
              pagePaintCallbacks: [
                if (_searcher != null) _searcher!.pageTextMatchPaintCallback,
              ],
              onPageChanged: (page) {
                if (page == null) return;
                widget.store.updateProgress(book, page);
                if (mounted) setState(() => _page = page);
              },
            ),
          ),
          if (_ready && _pageCount > 0)
            Positioned(
              right: 12,
              bottom: 12,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Text('$_page / $_pageCount'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
