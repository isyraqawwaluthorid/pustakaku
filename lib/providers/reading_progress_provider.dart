import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book.dart';
import '../models/reading_progress.dart';
import 'auth_provider.dart';
import 'service_providers.dart';

/// Seluruh riwayat progres baca untuk buku gratis (`EbookAccess.public`).
final freeBookProgressMapProvider = Provider<Map<String, FreeBookProgress>>((ref) {
  return ref.watch(appUserProvider).value?.freeBookProgress ?? const {};
});

/// Progres terakhir dibaca untuk satu buku gratis (`workId`).
final freeBookProgressProvider = Provider.family<FreeBookProgress?, String>((ref, workId) {
  return ref.watch(freeBookProgressMapProvider)[workId];
});

/// Buku gratis yang paling terakhir dibuka/dibaca oleh pengguna aktif.
final latestFreeBookProgressProvider = Provider<FreeBookProgress?>((ref) {
  final map = ref.watch(freeBookProgressMapProvider);
  if (map.isEmpty) return null;
  final items = map.values.where((p) => p.title.isNotEmpty).toList();
  if (items.isEmpty) return null;
  items.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
  return items.first;
});

/// Menyimpan aktivitas & persentase baca terakhir untuk buku gratis (User & Admin).
final saveFreeBookProgressProvider = Provider<
    Future<void> Function({
      required Book book,
      required int currentPage,
      int? totalPages,
      required double progressPercent,
    })>((ref) {
  return ({
    required Book book,
    required int currentPage,
    int? totalPages,
    required double progressPercent,
  }) async {
    if (book.ebookAccess != EbookAccess.public) return;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    final existing = ref.read(freeBookProgressProvider(book.workId));
    final next = FreeBookProgress.fromBook(
      book,
      currentPage: currentPage,
      totalPages: totalPages ?? existing?.totalPages ?? book.pages,
      progressPercent: progressPercent,
    );
    try {
      await ref.read(firestoreServiceProvider).saveFreeBookProgress(uid, next);
    } catch (_) {
      // Abaikan gangguan jaringan sementara saat menyimpan progres baca.
    }
  };
});
