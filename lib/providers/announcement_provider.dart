import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/announcement.dart';
import '../models/app_user.dart';
import '../models/curated_home.dart';
import 'service_providers.dart';

final announcementsProvider = StreamProvider<List<Announcement>>(
  (ref) => ref.watch(firestoreServiceProvider).watchAnnouncements(),
);

/// Pengumuman yang disematkan (pin) untuk tampil di carousel banner beranda.
final pinnedAnnouncementsProvider = Provider<List<Announcement>>((ref) {
  final list = ref.watch(announcementsProvider).value ?? const [];
  return list.where((a) => a.isPinned).toList();
});

/// Kurasi beranda (Cerita Pilihan & Pilihan Editor) yang diatur oleh admin.
final curatedHomeProvider = StreamProvider<CuratedHome>(
  (ref) => ref.watch(firestoreServiceProvider).watchCuratedHome(),
);

/// Daftar seluruh pengguna — hanya boleh dibaca admin.
final allUsersProvider = StreamProvider<List<AppUser>>(
  (ref) => ref.watch(firestoreServiceProvider).watchAllUsers(),
);
