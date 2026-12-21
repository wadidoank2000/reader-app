enum BookFormat { pdf, epub }

/// Penanda pada buku. EPUB memakai [cfi]; PDF memakai [page].
class Bookmark {
  Bookmark({
    this.cfi = '',
    this.page,
    required this.label,
    required this.progress,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String cfi;
  final int? page;
  final String label;
  final double progress;
  final DateTime createdAt;

  /// Pengenal unik sekaligus tujuan lompat: "page:N" untuk PDF, CFI untuk EPUB.
  String get key => page != null ? 'page:$page' : cfi;

  Map<String, dynamic> toJson() => {
        'cfi': cfi,
        'page': page,
        'label': label,
        'progress': progress,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
        cfi: (json['cfi'] as String?) ?? '',
        page: json['page'] as int?,
        label: (json['label'] as String?) ?? '',
        progress: (json['progress'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      );
}

class Book {
  Book({
    required this.id,
    required this.title,
    required this.path,
    required this.format,
    this.lastPage = 1,
    this.lastCfi,
    this.progress = 0,
    List<Bookmark>? bookmarks,
    DateTime? addedAt,
  })  : bookmarks = bookmarks ?? <Bookmark>[],
        addedAt = addedAt ?? DateTime.now();

  final String id;
  final String title;
  final String path;
  final BookFormat format;
  final DateTime addedAt;
  int lastPage;

  /// Posisi baca EPUB (CFI) dan persentase 0..1.
  String? lastCfi;
  double progress;

  final List<Bookmark> bookmarks;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'path': path,
        'format': format.name,
        'lastPage': lastPage,
        'lastCfi': lastCfi,
        'progress': progress,
        'bookmarks': bookmarks.map((b) => b.toJson()).toList(),
        'addedAt': addedAt.toIso8601String(),
      };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'] as String,
        title: json['title'] as String,
        path: json['path'] as String,
        format: BookFormat.values.byName(json['format'] as String),
        lastPage: (json['lastPage'] as int?) ?? 1,
        lastCfi: json['lastCfi'] as String?,
        progress: (json['progress'] as num?)?.toDouble() ?? 0,
        bookmarks: ((json['bookmarks'] as List<dynamic>?) ?? const [])
            .map((e) => Bookmark.fromJson(e as Map<String, dynamic>))
            .toList(),
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? ''),
      );
}
