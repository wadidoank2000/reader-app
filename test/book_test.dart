import 'package:flutter_test/flutter_test.dart';
import 'package:reader_app/data/book.dart';

void main() {
  test('Book menyimpan dan memulihkan posisi baca EPUB', () {
    final book = Book(
      id: '1',
      title: 'Contoh',
      path: '/tmp/contoh.epub',
      format: BookFormat.epub,
      lastCfi: 'epubcfi(/6/4!/4/2/1:0)',
      progress: 0.42,
    );

    final restored = Book.fromJson(book.toJson());

    expect(restored.format, BookFormat.epub);
    expect(restored.lastCfi, 'epubcfi(/6/4!/4/2/1:0)');
    expect(restored.progress, closeTo(0.42, 1e-9));
  });

  test('Data lama tanpa lastCfi dan progress tetap terbaca', () {
    final restored = Book.fromJson({
      'id': '2',
      'title': 'Lama',
      'path': '/tmp/lama.pdf',
      'format': 'pdf',
      'lastPage': 7,
    });

    expect(restored.lastPage, 7);
    expect(restored.lastCfi, isNull);
    expect(restored.progress, 0);
    expect(restored.bookmarks, isEmpty);
  });

  test('Penanda tersimpan dan terbaca kembali', () {
    final book = Book(
      id: '3',
      title: 'Penanda',
      path: '/tmp/p.epub',
      format: BookFormat.epub,
      bookmarks: [
        Bookmark(cfi: 'epubcfi(/6/2!/4/1:0)', label: 'Bab 1', progress: 0.1),
        Bookmark(cfi: 'epubcfi(/6/8!/4/1:0)', label: 'Bab 3', progress: 0.5),
      ],
    );

    final restored = Book.fromJson(book.toJson());

    expect(restored.bookmarks.map((b) => b.label), ['Bab 1', 'Bab 3']);
    expect(restored.bookmarks.last.progress, closeTo(0.5, 1e-9));
    expect(restored.bookmarks.first.cfi, 'epubcfi(/6/2!/4/1:0)');
  });

  test('Penanda PDF memakai nomor halaman sebagai kunci', () {
    final bm = Bookmark(page: 12, label: 'Halaman 12', progress: 0.4);
    final restored = Bookmark.fromJson(bm.toJson());

    expect(restored.page, 12);
    expect(restored.key, 'page:12');
    expect(restored.cfi, isEmpty);
  });

  test('Penanda EPUB memakai CFI sebagai kunci', () {
    final bm = Bookmark(cfi: 'epubcfi(/6/2!/4/1:0)', label: 'Bab 1', progress: 0.1);
    expect(bm.key, 'epubcfi(/6/2!/4/1:0)');
    expect(bm.page, isNull);
  });
}
