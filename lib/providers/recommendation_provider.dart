import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/result.dart';
import '../models/book.dart';
import '../models/review.dart';
import '../services/recommender.dart';
import 'auth_provider.dart';
import 'favorites_provider.dart';
import 'review_provider.dart';
import 'service_providers.dart';

/// Rekomendasi untuk pengguna yang login. Dihitung ulang otomatis saat rak
/// favorit berubah.
final recommendationsProvider = FutureProvider<RecommendationResult>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return RecommendationResult.empty;

  final favs = await ref.watch(favoritesProvider.future);
  final fs = ref.read(firestoreServiceProvider);
  final api = ref.read(openLibraryApiProvider);
  final mine = await fs.myReviews(user.uid);

  // 1. Seed: favorit (bobot 1) + ulasan bintang 4–5 (bobot 1,5).
  final seeds = <String, Seed>{
    for (final b in favs.take(12))
      b.workId: Seed(workId: b.workId, title: b.title, authors: b.authors, subjects: b.subjects),
  };
  final disliked = <String>{};
  for (final r in mine) {
    if (r.rating <= 2) {
      disliked.add(r.bookId);
      continue;
    }
    if (r.rating < 4) continue;
    final s = seeds[r.bookId];
    seeds[r.bookId] = s == null
        ? Seed(workId: r.bookId, title: '', weight: 1.5)
        : s.copyWith(weight: s.weight + 1.5);
  }

  // Favorit lama dan buku yang hanya diulas belum punya subjek: ambil dari detail karya.
  final missing = seeds.values.where((s) => s.subjects.isEmpty).take(8).toList();
  final details = await Future.wait(missing.map((s) => api.detail(s.workId)));
  for (final (i, s) in missing.indexed) {
    if (details[i] case Success(:final data)) {
      seeds[s.workId] = s.copyWith(
        subjects: data.subjects,
        title: s.title.isEmpty ? data.title : s.title,
      );
    }
  }

  final profile = Recommender.buildProfile(seeds.values.where((s) => s.title.isNotEmpty).toList());
  if (profile.isEmpty) return RecommendationResult(profile: profile, items: const []);

  // 2. Kandidat dari Open Library, diurutkan dari yang paling banyak dibaca.
  final pages = await Future.wait(
    Recommender.queries(profile).map((q) => api.search(q, sort: 'readinglog')),
  );
  final candidates = <Book>[
    for (final p in pages) ...p.getOrElse((books: const <Book>[], totalFound: 0)).books,
  ];

  // 3. Rating pembaca Pustakaku per buku.
  final reviews = await ref
      .read(recentReviewsProvider.future)
      .timeout(const Duration(seconds: 5), onTimeout: () => const [])
      .catchError((_) => const <Review>[]);
  final sums = <String, (int, int)>{};
  for (final r in reviews) {
    final (total, n) = sums[r.bookId] ?? (0, 0);
    sums[r.bookId] = (total + r.rating, n + 1);
  }
  final community = {
    for (final MapEntry(:key, value: (total, n)) in sums.entries) key: (avg: total / n, count: n),
  };

  return RecommendationResult(
    profile: profile,
    items: Recommender.rank(profile, candidates, community: community, exclude: disliked),
  );
});
