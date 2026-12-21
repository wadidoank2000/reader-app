import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'book.dart';

/// Menyimpan daftar buku dan menyalin file impor ke folder aplikasi.
class LibraryStore extends ChangeNotifier {
  LibraryStore._(this._prefs, this._booksDir, this._books);

  static const _key = 'library.books.v1';
  static const freeBookLimit = 20;

  final SharedPreferences _prefs;
  final Directory _booksDir;
  final List<Book> _books;

  List<Book> get books => List.unmodifiable(_books);

  static Future<LibraryStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'books'));
    if (!await dir.exists()) await dir.create(recursive: true);

    final raw = prefs.getString(_key);
    final list = <Book>[];
    if (raw != null) {
      for (final item in jsonDecode(raw) as List<dynamic>) {
        list.add(Book.fromJson(item as Map<String, dynamic>));
      }
    }
    return LibraryStore._(prefs, dir, list);
  }

  /// Menyalin [sourcePath] ke penyimpanan aplikasi dan mendaftarkannya.
  /// Mengembalikan null jika format tidak didukung.
  Future<Book?> importFile(String sourcePath) async {
    final ext = p.extension(sourcePath).toLowerCase();
    final BookFormat format;
    switch (ext) {
      case '.pdf':
        format = BookFormat.pdf;
      case '.epub':
        format = BookFormat.epub;
      default:
        return null;
    }

    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final target = p.join(_booksDir.path, '$id$ext');
    await File(sourcePath).copy(target);

    final book = Book(
      id: id,
      title: p.basenameWithoutExtension(sourcePath),
      path: target,
      format: format,
    );
    _books.insert(0, book);
    await _save();
    notifyListeners();
    return book;
  }

  Future<void> updateProgress(Book book, int page) async {
    book.lastPage = page;
    await _save();
  }

  Future<void> updateEpubProgress(Book book, String cfi, double progress) async {
    book.lastCfi = cfi;
    book.progress = progress;
    await _save();
  }

  Future<void> addBookmark(Book book, Bookmark bookmark) async {
    book.bookmarks.insert(0, bookmark);
    await _save();
    notifyListeners();
  }

  Future<void> removeBookmark(Book book, Bookmark bookmark) async {
    book.bookmarks.removeWhere((b) => b.key == bookmark.key);
    await _save();
    notifyListeners();
  }

  Future<void> remove(Book book) async {
    _books.removeWhere((b) => b.id == book.id);
    final file = File(book.path);
    if (await file.exists()) await file.delete();
    await _save();
    notifyListeners();
  }

  Future<void> _save() => _prefs.setString(
        _key,
        jsonEncode(_books.map((b) => b.toJson()).toList()),
      );
}
