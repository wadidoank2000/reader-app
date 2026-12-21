import 'package:flutter/material.dart';

import '../data/book.dart';
import '../data/library_store.dart';

class TocItem {
  const TocItem(this.label, this.href, this.depth);
  final String label;
  final String href;
  final int depth;
}

class SearchResult {
  const SearchResult(this.cfi, this.excerpt, this.chapter);
  final String cfi;
  final String excerpt;
  final String chapter;
}

class SearchState {
  const SearchState({
    this.query = '',
    this.results = const [],
    this.searching = false,
    this.done = false,
  });

  final String query;
  final List<SearchResult> results;
  final bool searching;
  final bool done;
}

/// Lembar bawah berisi dua tab: daftar isi dan penanda.
class ContentsSheet extends StatelessWidget {
  const ContentsSheet({
    super.key,
    required this.book,
    required this.store,
    required this.toc,
    required this.onJump,
  });

  final Book book;
  final LibraryStore store;
  final List<TocItem> toc;

  /// Dipanggil dengan href bab atau CFI penanda.
  final void Function(String target) onJump;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            const TabBar(tabs: [Tab(text: 'Daftar isi'), Tab(text: 'Penanda')]),
            Expanded(
              child: TabBarView(
                children: [
                  _TocList(toc: toc, onJump: onJump),
                  _BookmarkList(book: book, store: store, onJump: onJump),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TocList extends StatelessWidget {
  const _TocList({required this.toc, required this.onJump});

  final List<TocItem> toc;
  final void Function(String) onJump;

  @override
  Widget build(BuildContext context) {
    if (toc.isEmpty) {
      return const Center(child: Text('Buku ini tidak memiliki daftar isi.'));
    }
    return ListView.builder(
      itemCount: toc.length,
      itemBuilder: (_, i) {
        final item = toc[i];
        return ListTile(
          contentPadding: EdgeInsets.only(left: 16.0 + item.depth * 16, right: 16),
          title: Text(item.label.isEmpty ? '(tanpa judul)' : item.label),
          onTap: () => onJump(item.href),
        );
      },
    );
  }
}

class _BookmarkList extends StatelessWidget {
  const _BookmarkList({
    required this.book,
    required this.store,
    required this.onJump,
  });

  final Book book;
  final LibraryStore store;
  final void Function(String) onJump;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = book.bookmarks;
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada penanda. Ketuk ikon penanda di bilah atas '
                'untuk menandai halaman ini.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (_, i) {
            final b = items[i];
            return Dismissible(
              key: ValueKey(b.cfi),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Theme.of(context).colorScheme.errorContainer,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: const Icon(Icons.delete_outline),
              ),
              onDismissed: (_) => store.removeBookmark(book, b),
              child: ListTile(
                leading: const Icon(Icons.bookmark),
                title: Text(b.label.isEmpty ? 'Penanda' : b.label,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${(b.progress * 100).round()}%'),
                onTap: () => onJump(b.cfi),
              ),
            );
          },
        );
      },
    );
  }
}

/// Lembar bawah untuk mencari teks di dalam buku.
class SearchSheet extends StatefulWidget {
  const SearchSheet({
    super.key,
    required this.state,
    required this.onSearch,
    required this.onSelect,
  });

  final ValueNotifier<SearchState> state;
  final void Function(String query) onSearch;
  final void Function(SearchResult result) onSelect;

  @override
  State<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<SearchSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.state.value.query);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final q = value.trim();
    if (q.length < 2) return;
    widget.onSearch(q);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: _submit,
                decoration: InputDecoration(
                  hintText: 'Cari di dalam buku',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _submit(_controller.text),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<SearchState>(
                valueListenable: widget.state,
                builder: (context, s, _) {
                  if (s.query.isEmpty) {
                    return const Center(child: Text('Ketik minimal 2 huruf.'));
                  }
                  return Column(
                    children: [
                      if (s.searching) const LinearProgressIndicator(),
                      Expanded(
                        child: s.results.isEmpty
                            ? Center(
                                child: Text(s.done
                                    ? 'Tidak ada hasil.'
                                    : 'Mencari...'),
                              )
                            : ListView.separated(
                                itemCount: s.results.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final r = s.results[i];
                                  return ListTile(
                                    title: Text(r.excerpt.trim(),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis),
                                    subtitle: r.chapter.isEmpty
                                        ? null
                                        : Text(r.chapter,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                    onTap: () => widget.onSelect(r),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
