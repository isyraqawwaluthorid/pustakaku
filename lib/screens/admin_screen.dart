import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/app_user.dart';
import '../models/review.dart';
import '../providers/providers.dart';
import '../widgets/async_value_widget.dart';
import '../widgets/empty_state.dart';
import '../widgets/rating_stars.dart';
import 'announcements_screen.dart';

/// Panel admin: ringkasan aktivitas, moderasi ulasan, dan kelola role.
/// Tab ini hanya tampil untuk admin, dan Firestore rules menolak pembacaan
/// koleksi `users`, perubahan `role`, serta penghapusan ulasan orang lain
/// dari non-admin.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(allUsersProvider);
    final reviews = ref.watch(recentReviewsProvider).value ?? const <Review>[];
    final announcements = ref.watch(announcementsProvider).value ?? const [];
    final me = ref.watch(appUserProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Panel Admin')),
      body: AsyncValueWidget(
        value: users,
        onRetry: () => ref.invalidate(allUsersProvider),
        data: (list) {
          final admins = list.where((u) => u.isAdmin).length;
          final top = _topBooks(reviews);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(children: [
                _Stat(label: 'Pengguna', value: '${list.length}', icon: Icons.people_outline),
                const SizedBox(width: 12),
                _Stat(label: 'Admin', value: '$admins', icon: Icons.shield_outlined),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _Stat(label: 'Ulasan', value: '${reviews.length}', icon: Icons.rate_review_outlined),
                const SizedBox(width: 12),
                _Stat(label: 'Pengumuman', value: '${announcements.length}', icon: Icons.campaign_outlined),
              ]),
              const SizedBox(height: 16),
              if (me != null)
                FilledButton.icon(
                  onPressed: () => AnnouncementsScreen.compose(context, ref, me),
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('Buat pengumuman'),
                ),
              const SizedBox(height: 28),
              const SectionHeader('Buku paling banyak diulas'),
              const SizedBox(height: 8),
              if (top.isEmpty)
                const _Muted('Belum ada ulasan dari pembaca.')
              else
                Card(
                  child: Column(children: [
                    for (final (i, t) in top.indexed)
                      _TopBookTile(rank: i + 1, bookId: t.bookId, count: t.count, avg: t.avg),
                  ]),
                ),
              const SizedBox(height: 28),
              const SectionHeader('Ulasan terbaru · moderasi'),
              const SizedBox(height: 8),
              if (reviews.isEmpty)
                const _Muted('Belum ada ulasan untuk dimoderasi.')
              else
                for (final r in reviews.take(5)) _ModerationTile(review: r),
              const SizedBox(height: 28),
              const SectionHeader('Kelola peran'),
              const SizedBox(height: 8),
              for (final u in list) _RoleTile(user: u, isMe: u.uid == me?.uid),
            ],
          );
        },
      ),
    );
  }

  /// Lima buku dengan ulasan terbanyak (seri dipecah oleh rata-rata rating).
  static List<({String bookId, int count, double avg})> _topBooks(List<Review> reviews) {
    final agg = <String, (int, int)>{};
    for (final r in reviews) {
      final (n, sum) = agg[r.bookId] ?? (0, 0);
      agg[r.bookId] = (n + 1, sum + r.rating);
    }
    final rows = [
      for (final MapEntry(:key, value: (n, sum)) in agg.entries) (bookId: key, count: n, avg: sum / n),
    ]..sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : b.avg.compareTo(a.avg));
    return rows.take(5).toList();
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: context.colors.primary),
                const SizedBox(height: 8),
                Text(value, style: context.text.headlineSmall),
                Text(label, style: context.text.labelMedium),
              ],
            ),
          ),
        ),
      );
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, style: TextStyle(color: context.palette.muted)),
      );
}

class _TopBookTile extends ConsumerWidget {
  const _TopBookTile({required this.rank, required this.bookId, required this.count, required this.avg});
  final int rank;
  final String bookId;
  final int count;
  final double avg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final title = ref.watch(bookDetailProvider(bookId)).value?.title;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: p.primarySoft,
        foregroundColor: p.primary,
        child: Text('$rank', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      title: Text(title ?? 'Memuat judul…', maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('$count ulasan'),
      trailing: Text('★ ${avg.toStringAsFixed(1)}', style: TextStyle(fontWeight: FontWeight.w700, color: p.accent)),
    );
  }
}

class _ModerationTile extends ConsumerWidget {
  const _ModerationTile({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final book = ref.watch(bookDetailProvider(review.bookId)).value?.title;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: p.primarySoft,
            foregroundColor: p.primary,
            child: Text(review.authorName.initials, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(review.authorName, style: context.text.titleSmall),
              const SizedBox(height: 2),
              Row(children: [
                RatingStars(rating: review.rating.toDouble(), size: 14),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    book == null ? (review.createdAt?.timeAgo ?? '') : 'di $book',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(review.text, maxLines: 3, overflow: TextOverflow.ellipsis),
            ]),
          ),
          IconButton(
            tooltip: 'Hapus ulasan',
            color: p.muted,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ]),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus ulasan ini?'),
        content: Text('Ulasan dari ${review.authorName} akan dihapus untuk semua pengguna.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    final res = await ref.read(firestoreServiceProvider).deleteReview(review.id);
    if (!context.mounted) return;
    res.when(
      success: (_) => context.showSnack('Ulasan dihapus'),
      failure: (m) => context.showSnack(m, error: true),
    );
  }
}

class _RoleTile extends ConsumerWidget {
  const _RoleTile({required this.user, required this.isMe});
  final AppUser user;
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(child: Text(user.displayName.initials)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.displayName, style: context.text.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(user.email, style: TextStyle(fontSize: 13, color: p.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            if (isMe) const Chip(label: Text('Anda')),
          ]),
          if (!isMe) ...[
            const SizedBox(height: 10),
            SegmentedButton<UserRole>(
              showSelectedIcon: false,
              segments: [
                for (final r in UserRole.values) ButtonSegment(value: r, label: Text(r.label)),
              ],
              selected: {user.role},
              onSelectionChanged: (s) async {
                final res = await ref.read(firestoreServiceProvider).setRole(user.uid, s.first);
                if (!context.mounted) return;
                res.when(
                  success: (_) => context.showSnack('${user.displayName} sekarang ${s.first.label}'),
                  failure: (m) => context.showSnack(m, error: true),
                );
              },
            ),
          ],
        ]),
      ),
    );
  }
}
