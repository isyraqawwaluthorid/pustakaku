import '../models/book.dart';

/// Hasil seleksi algoritma untuk banner *Cerita Pilihan*.
typedef FeaturedPick = ({
  Book book,
  double score,
  String reason,
  List<String> factors,
});

/// Hasil skor algoritma personalisasi untuk bagian *Rekomendasi untukmu*.
typedef RecommendedBook = ({
  Book book,
  double score,
  String reason,
});

/// Mesin kurasi & rekomendasi buku berbasis skor tertimbang.
abstract final class RecommendationEngine {
  /// Memilih 1 buku terbaik untuk **Cerita Pilihan** berdasarkan:
  /// 1. Akses baca penuh di aplikasi (`public` +35, `borrowable` +15)
  /// 2. Rating pembaca (0–25 poin)
  /// 3. Kelengkapan sampul & metadata halaman (0–15 poin)
  /// 4. Kecocokan penulis/topik dengan koleksi *Rak Saya* (0–20 poin)
  /// 5. Rotasi harian deterministik agar tidak monoton (0–5 poin)
  static FeaturedPick pickFeaturedStory(
    List<Book> candidates,
    List<Book> favorites, {
    DateTime? now,
  }) {
    final favIds = {for (final b in favorites) b.workId};
    final pool = candidates.where((b) => !favIds.contains(b.workId)).toList();
    final effectivePool = pool.isNotEmpty ? pool : candidates;

    final favAuthors = {
      for (final b in favorites)
        for (final a in b.authors) a.trim().toLowerCase(),
    };
    final favSubjects = {
      for (final b in favorites)
        for (final s in b.subjects) s.trim().toLowerCase(),
    };

    final date = now ?? DateTime.now();
    final daySeed = date.year * 1000 + date.month * 31 + date.day;

    FeaturedPick? best;

    for (final book in effectivePool) {
      var score = 0.0;
      final factors = <String>[];
      final tags = <String>[];

      // 1. Ketersediaan baca
      if (book.ebookAccess == EbookAccess.public) {
        score += 35;
        factors.add('E-book gratis bisa langsung dibaca (+35)');
        tags.add('Gratis dibaca');
      } else if (book.ebookAccess == EbookAccess.borrowable) {
        score += 15;
        factors.add('Tersedia untuk dipinjam (+15)');
        tags.add('Bisa dipinjam');
      }

      // 2. Rating kualitas
      final ratingScore = ((book.rating ?? 3.5).clamp(0.0, 5.0)) * 5.0;
      score += ratingScore;
      if (book.rating != null) {
        factors.add('Rating pembaca ${book.rating!.toStringAsFixed(1)} ★ (+${ratingScore.toStringAsFixed(0)})');
        tags.add('★ ${book.rating!.toStringAsFixed(1)}');
      } else {
        factors.add('Skor dasar kualitas (+${ratingScore.toStringAsFixed(0)})');
      }

      // 3. Kelengkapan visual & halaman
      if (book.coverId != null) {
        score += 10;
        factors.add('Memiliki sampul resolusi baik (+10)');
      }
      if (book.pages != null) {
        score += 5;
        factors.add('Informasi jumlah halaman lengkap (+5)');
      }

      // 4. Kecocokan profil favorit pengguna
      final authorMatch = book.authors.any((a) => favAuthors.contains(a.trim().toLowerCase()));
      final subjectMatch = book.subjects.any((s) => favSubjects.contains(s.trim().toLowerCase()));
      if (authorMatch) {
        score += 15;
        factors.add('Penulis disukai di Rak Saya (+15)');
        tags.insert(0, 'Sesuai minatmu');
      }
      if (subjectMatch) {
        score += 10;
        factors.add('Topik selaras dengan Rak Saya (+10)');
        if (!tags.contains('Sesuai minatmu')) tags.insert(0, 'Topik favorit');
      }

      // 5. Rotasi harian deterministik
      final rotation = ((daySeed ^ book.workId.hashCode).abs() % 6).toDouble();
      score += rotation;
      factors.add('Rotasi kurasi harian (+${rotation.toStringAsFixed(0)})');

      final reason = tags.isEmpty ? 'Tren teratas hari ini' : tags.take(2).join(' · ');
      if (best == null || score > best.score) {
        best = (book: book, score: score, reason: reason, factors: factors);
      }
    }

    return best!;
  }

  /// Memberi peringkat buku untuk **Rekomendasi untukmu** berdasarkan profil
  /// penulis & topik dari *Rak Saya*, rating pembaca, dan akses e-book.
  static List<RecommendedBook> recommendBooks(
    List<Book> candidates,
    List<Book> favorites, {
    Set<String> excludeWorkIds = const {},
  }) {
    final favIds = {for (final b in favorites) b.workId};
    final pool = candidates
        .where((b) => !excludeWorkIds.contains(b.workId) && !favIds.contains(b.workId))
        .toList();
    final effectivePool =
        pool.isNotEmpty ? pool : candidates.where((b) => !excludeWorkIds.contains(b.workId)).toList();

    final favAuthors = {
      for (final b in favorites)
        for (final a in b.authors) a.trim().toLowerCase(),
    };
    final favSubjects = {
      for (final b in favorites)
        for (final s in b.subjects) s.trim().toLowerCase(),
    };

    final scored = <RecommendedBook>[];
    for (final book in effectivePool) {
      var score = 0.0;
      String? primaryReason;

      final authorMatch = book.authors.any((a) => favAuthors.contains(a.trim().toLowerCase()));
      if (authorMatch) {
        score += 35;
        primaryReason = 'Penulis favoritmu';
      }

      final subjectHits =
          book.subjects.where((s) => favSubjects.contains(s.trim().toLowerCase())).length;
      if (subjectHits > 0) {
        score += (subjectHits * 15).clamp(0, 30);
        primaryReason ??= 'Cocok dengan minatmu';
      }

      final rating = book.rating;
      score += ((rating ?? 3.4).clamp(0.0, 5.0)) * 5.0;

      if (book.ebookAccess == EbookAccess.public) {
        score += 15;
        primaryReason ??= 'Gratis dibaca';
      } else if (book.ebookAccess == EbookAccess.borrowable) {
        score += 6;
      }

      if (book.coverId != null) score += 6;
      if (book.pages != null) score += 4;

      primaryReason ??= rating != null && rating >= 4.0
          ? 'Rating tinggi ★ ${rating.toStringAsFixed(1)}'
          : 'Populer di pembaca';

      scored.add((book: book, score: score, reason: primaryReason));
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return (b.book.rating ?? 0).compareTo(a.book.rating ?? 0);
    });
    return scored;
  }
}
