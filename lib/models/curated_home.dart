import '../models/book.dart';

/// Data kurasi beranda yang ditetapkan admin (Cerita Pilihan & Pilihan Editor).
final class CuratedHome {
  const CuratedHome({
    this.featuredBook,
    this.featuredNote,
    this.editorPicks = const [],
  });

  final Book? featuredBook;
  final String? featuredNote;
  final List<Book> editorPicks;

  static const empty = CuratedHome();

  factory CuratedHome.fromMap(Map<String, dynamic>? d) {
    if (d == null) return empty;
    final rawFeatured = d['featuredBook'];
    final rawPicks = (d['editorPicks'] as List?) ?? const [];

    return CuratedHome(
      featuredBook:
          rawFeatured is Map<String, dynamic> && rawFeatured['workId'] is String
              ? Book.fromMap(rawFeatured)
              : null,
      featuredNote: d['featuredNote'] as String?,
      editorPicks: [
        for (final item in rawPicks)
          if (item is Map<String, dynamic> && item['workId'] is String) Book.fromMap(item),
      ],
    );
  }

  Map<String, dynamic> toMap() => {
        'kind': 'curated',
        'featuredBook': featuredBook?.toMap(),
        'featuredNote': featuredNote?.trim().isEmpty == true ? null : featuredNote?.trim(),
        'editorPicks': [for (final b in editorPicks) b.toMap()],
      };
}
