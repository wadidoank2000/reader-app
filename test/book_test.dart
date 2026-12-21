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
  });
}
