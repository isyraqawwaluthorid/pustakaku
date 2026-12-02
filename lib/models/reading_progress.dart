import 'book.dart';

/// Progres membaca aktual untuk satu buku gratis (`EbookAccess.public`).
final class FreeBookProgress {
  const FreeBookProgress({
    required this.workId,
    required this.title,
    this.authors = const [],
    this.firstPublishYear,
    this.coverId,
    this.rating,
    this.pages,
    this.iaId,
    this.currentPage = 1,
    this.totalPages,
    this.progressPercent = 0.0,
    this.updatedAtMs = 0,
  });

  final String workId;
  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final int? coverId;
  final double? rating;
  final int? pages;
  final String? iaId;
  final int currentPage;
  final int? totalPages;
  final double progressPercent;
  final int updatedAtMs;

  double get normalizedProgress {
    if (progressPercent > 0) return progressPercent.clamp(0.0, 1.0);
    final total = totalPages ?? pages;
    if (total != null && total > 0 && currentPage > 1) {
      return (currentPage / total).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  int get percentInt => (normalizedProgress * 100).round().clamp(0, 100);

  Book toBook() => Book(
        workId: workId,
        title: title,
        authors: authors,
        firstPublishYear: firstPublishYear,
        coverId: coverId,
        rating: rating,
        pages: totalPages ?? pages,
        ebookAccess: EbookAccess.public,
        iaId: iaId,
      );

  factory FreeBookProgress.fromBook(
    Book book, {
    int currentPage = 1,
    int? totalPages,
    double progressPercent = 0.0,
    int? updatedAtMs,
  }) =>
      FreeBookProgress(
        workId: book.workId,
        title: book.title,
        authors: book.authors,
        firstPublishYear: book.firstPublishYear,
        coverId: book.coverId,
        rating: book.rating,
        pages: book.pages,
        iaId: book.iaId,
        currentPage: currentPage < 1 ? 1 : currentPage,
        totalPages: totalPages ?? book.pages,
        progressPercent: progressPercent.clamp(0.0, 1.0),
        updatedAtMs: updatedAtMs ?? DateTime.now().millisecondsSinceEpoch,
      );

  factory FreeBookProgress.fromMap(String workId, Map<String, dynamic> map) {
    final rawPage = (map['currentPage'] as num?)?.toInt() ?? 1;
    final rawTotal = (map['totalPages'] as num?)?.toInt();
    final rawPct = (map['progressPercent'] as num?)?.toDouble() ?? 0.0;
    return FreeBookProgress(
      workId: workId,
      title: map['title'] as String? ?? '',
      authors: (map['authors'] as List?)?.cast<String>() ?? const [],
      firstPublishYear: (map['firstPublishYear'] as num?)?.toInt(),
      coverId: (map['coverId'] as num?)?.toInt(),
      rating: (map['rating'] as num?)?.toDouble(),
      pages: (map['pages'] as num?)?.toInt(),
      iaId: map['iaId'] as String?,
      currentPage: rawPage < 1 ? 1 : rawPage,
      totalPages: rawTotal != null && rawTotal > 0 ? rawTotal : null,
      progressPercent: rawPct.clamp(0.0, 1.0),
      updatedAtMs: (map['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'workId': workId,
        'title': title,
        'authors': authors,
        if (firstPublishYear != null) 'firstPublishYear': firstPublishYear,
        if (coverId != null) 'coverId': coverId,
        if (rating != null) 'rating': rating,
        if (pages != null) 'pages': pages,
        if (iaId != null) 'iaId': iaId,
        'currentPage': currentPage,
        if (totalPages != null) 'totalPages': totalPages,
        'progressPercent': progressPercent,
        'updatedAtMs': updatedAtMs,
      };
}
