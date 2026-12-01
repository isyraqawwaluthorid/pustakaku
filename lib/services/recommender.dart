import 'dart:math' as math;

import '../models/book.dart';

/// Buku yang menjadi dasar minat pengguna: favorit (bobot 1) dan buku yang
/// diulas dengan bintang 4–5 (bobot 1,5). Keduanya dijumlahkan.
final class Seed {
  const Seed({
    required this.workId,
    required this.title,
    this.authors = const [],
    this.subjects = const [],
    this.weight = 1,
  });

  final String workId;
  final String title;
  final List<String> authors;
  final List<String> subjects;
  final double weight;

  Seed copyWith({String? title, List<String>? subjects, double? weight}) => Seed(
        workId: workId,
        title: title ?? this.title,
        authors: authors,
        subjects: subjects ?? this.subjects,
        weight: weight ?? this.weight,
      );
}

/// Rata-rata dan jumlah ulasan pembaca Pustakaku untuk satu buku.
typedef CommunityStat = ({double avg, int count});

/// Satu hasil rekomendasi beserta skor dan alasannya.
final class Recommendation {
  const Recommendation({required this.book, required this.score, required this.reason});
  final Book book;
  final double score;
  final String reason;
}

/// Profil minat: bobot tiap subjek dan penulis.
final class InterestProfile {
  const InterestProfile({required this.subjects, required this.authors, required this.seeds});

  final Map<String, double> subjects;
  final Map<String, double> authors;
  final List<Seed> seeds;

  bool get isEmpty => seeds.isEmpty;

  List<(String, double)> topSubjects([int n = 5]) => _top(subjects, n);
  List<(String, double)> topAuthors([int n = 3]) => _top(authors, n);

  static List<(String, double)> _top(Map<String, double> m, int n) =>
      (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .take(n)
          .map((e) => (e.key, e.value))
          .toList();
}

final class RecommendationResult {
  const RecommendationResult({required this.profile, required this.items});
  final InterestProfile profile;
  final List<Recommendation> items;

  static const empty = RecommendationResult(
    profile: InterestProfile(subjects: {}, authors: {}, seeds: []),
    items: [],
  );
}

/// Rekomendasi berbasis konten (content-based filtering), dalam tiga langkah:
///
/// 1. **Profil minat**: subjek dan penulis dari buku favorit dan buku yang
///    diulas tinggi diberi bobot. Bobot subjek dibagi akar jumlah subjek buku
///    itu, supaya buku dengan puluhan subjek tidak mendominasi.
/// 2. **Kandidat**: subjek dan penulis teratas dicari di Open Library
///    ([queries]).
/// 3. **Skor** ([rank]): kecocokan subjek + kecocokan penulis + rating Open
///    Library + rating pembaca Pustakaku. Paling banyak dua buku per penulis
///    supaya hasilnya beragam.
abstract final class Recommender {
  static const subjectWeight = 1.0;
  static const authorWeight = 1.5;
  static const qualityWeight = 0.4;
  static const communityWeight = 0.6;
  static const maxPerAuthor = 2;

  // Label katalog, bukan minat (mis. "Accessible book", "nyt:...").
  static const _noise = [
    'accessible book', 'protected daisy', 'in library', 'lending library',
    'large type', 'staff picks', 'reading level', 'overdrive', 'wishlist',
    'print disabled', 'bestseller', 'long now',
  ];
  // Terlalu umum untuk membedakan selera.
  static const _generic = {
    'fiction', 'general', 'literature', 'novel', 'novels', 'english literature',
    'american literature', 'english fiction', 'american fiction', 'juvenile fiction',
    'juvenile literature', 'fiction, general', 'literary fiction', 'drama',
  };

  static String norm(String s) => s.trim().toLowerCase();

  /// Kunci longgar (hanya huruf): "J. K. Rowling" = "J.K. Rowling", "Pride and prejudice" = "Pride and Prejudice".
  static String looseKey(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  static bool isUseful(String subject) {
    final s = norm(subject);
    if (s.length < 3 || s.length > 40 || s.contains(':')) return false;
    if (_generic.contains(s)) return false;
    return !_noise.any(s.contains);
  }

  static Set<String> _subjectsOf(Iterable<String> raw) => raw.where(isUseful).map(norm).toSet();

  static InterestProfile buildProfile(List<Seed> seeds) {
    final subjects = <String, double>{};
    final authors = <String, double>{};
    for (final seed in seeds) {
      final useful = _subjectsOf(seed.subjects);
      if (useful.isNotEmpty) {
        final w = seed.weight / math.sqrt(useful.length);
        for (final s in useful) {
          subjects.update(s, (v) => v + w, ifAbsent: () => w);
        }
      }
      for (final a in seed.authors.map(norm).toSet()) {
        authors.update(a, (v) => v + seed.weight, ifAbsent: () => seed.weight);
      }
    }
    return InterestProfile(subjects: subjects, authors: authors, seeds: seeds);
  }

  /// Kueri Open Library untuk mencari kandidat: 3 subjek + 2 penulis teratas.
  static List<String> queries(InterestProfile p) => [
        for (final (s, _) in p.topSubjects(3)) 'subject:"$s"',
        for (final (a, _) in p.topAuthors(2)) 'author:"$a"',
      ];

  static List<Recommendation> rank(
    InterestProfile p,
    Iterable<Book> candidates, {
    Map<String, CommunityStat> community = const {},
    Set<String> exclude = const {},
    int limit = 10,
  }) {
    final skip = {...exclude, for (final s in p.seeds) s.workId};
    // Edisi lain dari buku yang sama sering punya workId berbeda.
    final seedTitles = {for (final s in p.seeds) looseKey(s.title)};
    final maxSubject = p.subjects.values.fold(0.0, math.max);
    final authorWeights = <String, double>{};
    for (final MapEntry(:key, :value) in p.authors.entries) {
      authorWeights.update(looseKey(key), (v) => v + value, ifAbsent: () => value);
    }
    final seen = <String>{};
    final scored = <Recommendation>[];

    for (final b in candidates) {
      if (skip.contains(b.workId) || !seen.add(b.workId)) continue;
      if (seedTitles.contains(looseKey(b.title))) continue;
      final subs = _subjectsOf(b.subjects);
      final subjectMatch = maxSubject == 0
          ? 0.0
          : subs.fold(0.0, (sum, s) => sum + (p.subjects[s] ?? 0)) / maxSubject;
      // Tiga nama pertama saja: antologi bisa memuat puluhan penulis.
      final authorMatch = b.authors.take(3).map(looseKey).toSet().fold(0.0, (sum, a) => sum + (authorWeights[a] ?? 0));
      final quality = (b.rating ?? 0) / 5;
      final c = community[b.workId];
      // -1 (dinilai buruk) sampai 1 (dinilai sangat baik), makin yakin bila ulasannya banyak.
      final communityBoost = c == null ? 0.0 : (c.avg - 3) / 2 * math.min(1, c.count / 3);

      final score = subjectWeight * math.min(subjectMatch, 3) +
          authorWeight * math.min(authorMatch, 2) +
          qualityWeight * quality +
          communityWeight * communityBoost;
      if (subjectMatch == 0 && authorMatch == 0) continue;
      scored.add(Recommendation(book: b, score: score, reason: reasonFor(p, b, c)));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    final perAuthor = <String, int>{};
    final out = <Recommendation>[];
    for (final r in scored) {
      final a = r.book.authors.isEmpty ? '' : looseKey(r.book.authors.first);
      if ((perAuthor[a] ?? 0) >= maxPerAuthor) continue;
      perAuthor[a] = (perAuthor[a] ?? 0) + 1;
      out.add(r);
      if (out.length == limit) break;
    }
    return out;
  }

  /// Alasan yang ditampilkan di kartu: buku asal yang paling mirip.
  static String reasonFor(InterestProfile p, Book b, CommunityStat? c) {
    final authorsB = b.authors.take(3).map(looseKey).toSet();
    final subsB = _subjectsOf(b.subjects);
    Seed? best;
    var bestScore = 0.0;
    for (final s in p.seeds) {
      final sameAuthor = s.authors.map(looseKey).any(authorsB.contains);
      final overlap = _subjectsOf(s.subjects).where(subsB.contains).length;
      final sc = (sameAuthor ? 10.0 : 0.0) + overlap;
      if (sc > bestScore) {
        bestScore = sc;
        best = s;
      }
    }
    return switch ((best, bestScore)) {
      (final Seed s, >= 10) => 'Penulis sama dengan ${s.title}',
      (final Seed s, >= 1) => 'Karena kamu menyukai ${s.title}',
      _ when c != null && c.avg >= 4 => 'Disukai pembaca Pustakaku (★${c.avg.toStringAsFixed(1)})',
      _ => 'Sesuai minatmu',
    };
  }
}
