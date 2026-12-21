import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../data/book.dart';
import '../data/library_store.dart';

class PdfReaderScreen extends StatelessWidget {
  const PdfReaderScreen({super.key, required this.book, required this.store});

  final Book book;
  final LibraryStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(book.title, overflow: TextOverflow.ellipsis),
      ),
      body: PdfViewer.file(
        book.path,
        initialPageNumber: book.lastPage,
        params: PdfViewerParams(
          onPageChanged: (page) {
            if (page != null) store.updateProgress(book, page);
          },
        ),
      ),
    );
  }
}
