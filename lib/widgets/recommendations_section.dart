import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../services/recommender.dart';
import 'book_card.dart';
import 'empty_state.dart';
import 'skeleton.dart';

/// "Rekomendasi untukmu" di beranda: carousel sampul, masing-masing dengan
/// alasan mengapa buku itu direkomendasikan.
class RecommendationsSection extends ConsumerWidget {
  const RecommendationsSection({super.key, required this.onOpen});
  final void Function(Book book, {String heroTag}) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rec = ref.watch(recommendationsProvider);
    return switch (rec) {
      AsyncData(value: RecommendationResult(:final profile, :final items)) when items.isNotEmpty => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 12),
              child: SectionHeader(
                'Rekomendasi untukmu',
                trailing: IconButton(
                  tooltip: 'Cara kerja rekomendasi',
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => _showHow(context, profile),
                ),
              ),
            ),
            SizedBox(
              height: 320,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => _RecTile(rec: items[i], onTap: () => onOpen(items[i].book, heroTag: 'rec')),
              ),
            ),
          ],
        ),
      AsyncData(value: RecommendationResult(:final profile)) when profile.isEmpty => const _ColdStart(),
      AsyncLoading() => const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 210, height: 22),
              SizedBox(height: 16),
              Row(children: [
                Skeleton(width: 118, height: 177, radius: 8),
                SizedBox(width: 14),
                Skeleton(width: 118, height: 177, radius: 8),
                SizedBox(width: 14),
                Skeleton(width: 118, height: 177, radius: 8),
              ]),
            ],
          ),
        ),
      // Gagal atau tidak ada kandidat: beranda tetap menampilkan buku tren.
      _ => const SizedBox.shrink(),
    };
  }

  void _showHow(BuildContext context, InterestProfile profile) {
    final p = context.palette;
    String title(String s) => s.split(' ').map((w) => w.capitalized).join(' ');
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cara kerja rekomendasi', style: ctx.text.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Dihitung dari ${profile.seeds.length} buku di rak dan ulasan bintang 4–5 milikmu.',
                style: TextStyle(color: p.muted),
              ),
              const SizedBox(height: 18),
              Text('Minatmu', style: ctx.text.titleSmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (s, _) in profile.topSubjects()) Chip(label: Text(title(s))),
              ]),
              if (profile.topAuthors().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Penulis favorit', style: ctx.text.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (a, _) in profile.topAuthors()) Chip(label: Text(title(a))),
                ]),
              ],
              const SizedBox(height: 20),
              for (final (i, step) in const [
                'Profil minat: subjek dan penulis dari bukumu diberi bobot.',
                'Kandidat: minat teratas dicari di Open Library, buku di rakmu dikeluarkan.',
                'Skor: kecocokan subjek + penulis + rating Open Library + rating pembaca Pustakaku. Paling banyak 2 buku per penulis.',
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(step)),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecTile extends StatelessWidget {
  const _RecTile({required this.rec, required this.onTap});
  final Recommendation rec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverTile(book: rec.book, onTap: onTap, width: 130, heroPrefix: 'rec'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(6)),
            child: Text(
              rec.reason,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.primary, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColdStart extends StatelessWidget {
  const _ColdStart();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Icon(Icons.auto_awesome_rounded, color: p.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Simpan atau ulas beberapa buku, nanti rekomendasi yang pas untukmu muncul di sini.',
                style: TextStyle(color: p.muted),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
