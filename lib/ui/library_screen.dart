import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/entitlement.dart';
import '../data/book.dart';
import '../data/library_store.dart';
import '../data/reader_prefs.dart';
import 'epub_reader_screen.dart';
import 'paywall_screen.dart';
import 'pdf_reader_screen.dart';
import 'settings_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.store,
    required this.prefs,
    required this.entitlement,
  });

  final LibraryStore store;
  final ReaderPrefs prefs;
  final EntitlementService entitlement;

  Future<void> _import(BuildContext context) async {
    if (!entitlement.isPro && store.books.length >= LibraryStore.freeBookLimit) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PaywallScreen(entitlement: entitlement),
      ));
      return;
    }

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'epub'],
    );
    if (result.isEmpty) return;
    final path = result.first.path;
    if (path == null) return;

    final book = await store.importFile(path);
    if (book == null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Format file tidak didukung.')),
      );
    }
  }

  void _open(BuildContext context, Book book) {
    if (book.format == BookFormat.pdf) {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PdfReaderScreen(book: book, store: store),
      ));
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            EpubReaderScreen(book: book, store: store, prefs: prefs),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, entitlement]),
      builder: (context, _) {
        final books = store.books;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Perpustakaan'),
            actions: [
              if (!entitlement.isPro)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PaywallScreen(entitlement: entitlement),
                    ),
                  ),
                  child: const Text('Pro'),
                ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Pengaturan',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(
                      store: store,
                      entitlement: entitlement,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: books.isEmpty
              ? const _EmptyState()
              : ListView.separated(
                  itemCount: books.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final book = books[i];
                    return Dismissible(
                      key: ValueKey(book.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete_outline),
                      ),
                      onDismissed: (_) => store.remove(book),
                      child: ListTile(
                        leading: Icon(book.format == BookFormat.pdf
                            ? Icons.picture_as_pdf_outlined
                            : Icons.menu_book_outlined),
                        title: Text(book.title,
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(book.format == BookFormat.epub && book.progress > 0
                            ? 'EPUB - ${(book.progress * 100).round()}%'
                            : book.format.name.toUpperCase()),
                        onTap: () => _open(context, book),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _import(context),
            icon: const Icon(Icons.add),
            label: const Text('Tambah buku'),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_outlined,
                size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text('Belum ada buku',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan file PDF atau EPUB milik Anda untuk mulai membaca.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
