enum BookFormat { pdf, epub }

class Book {
  Book({
    required this.id,
    required this.title,
    required this.path,
    required this.format,
    this.lastPage = 1,
    this.lastCfi,
    this.progress = 0,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  final String id;
  final String title;
  final String path;
  final BookFormat format;
  final DateTime addedAt;
  int lastPage;

  /// Posisi baca EPUB (CFI) dan persentase 0..1.
  String? lastCfi;
  double progress;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'path': path,
        'format': format.name,
        'lastPage': lastPage,
        'lastCfi': lastCfi,
        'progress': progress,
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
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? ''),
      );
}
