import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import 'book_cover.dart';
import 'editorial_card.dart';

/// Kartu buku 2-kolom dengan sampul besar di atas dan informasi buku di bawahnya.
class BookGridCard extends ConsumerWidget {
  const BookGridCard({
    super.key,
    required this.book,
    required this.onTap,
    this.heroPrefix = 'cover',
    this.reason,
  });

  final Book book;
  final VoidCallback onTap;
  final String heroPrefix;
  final String? reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final isFav = ref.watch(isFavoriteProvider(book.workId));
    final freeProgress = book.ebookAccess == EbookAccess.public
        ? ref.watch(freeBookProgressProvider(book.workId))
        : null;
    final hasLastRead =
        freeProgress != null && (freeProgress.percentInt > 0 || freeProgress.currentPage > 1);

    return EditorialCard(
      radius: 20,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final coverHeight = width * 1.18;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: BookCover.ofBook(
                      book,
                      width: width - 20,
                      height: coverHeight - 10,
                      heroTag: '$heroPrefix-${book.workId}',
                      elevated: true,
                    ),
                  ),
                  if (book.ebookAccess == EbookAccess.public)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          s.freeTag,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: p.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Material(
                      color: p.card.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      elevation: 1,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () async {
                          final result = await ref.read(toggleFavoriteProvider)(book);
                          if (!context.mounted) return;
                          result.when(
                            success: (_) {},
                            failure: (m) => context.showSnack(m, error: true),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            isFav ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                            size: 18,
                            color: isFav ? p.primary : p.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: context.text.titleMedium?.copyWith(fontSize: 14, height: 1.2),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        book.authorLabelFor(s.unknownAuthor),
                        style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 11.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (hasLastRead) ...[
                        const SizedBox(height: 4),
                        Text(
                          s.lastReadShort(freeProgress.currentPage, freeProgress.percentInt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: p.primary,
                          ),
                        ),
                      ] else if (reason != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          reason!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: p.primary,
                          ),
                        ),
                      ],
                      const Spacer(),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (book.firstPublishYear case final year?) ...[
                              _Badge('$year'),
                              const SizedBox(width: 5),
                            ],
                            if (book.pages case final pages?) ...[
                              _Badge(s.pagesShort(pages)),
                              const SizedBox(width: 5),
                            ],
                            if (book.rating case final rating?)
                              _Badge('★ ${rating.toStringAsFixed(1)}', warm: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kartu buku horizontal (cadangan bila dibutuhkan).
class BookCard extends ConsumerWidget {
  const BookCard({super.key, required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final isFav = ref.watch(isFavoriteProvider(book.workId));
    final freeProgress = book.ebookAccess == EbookAccess.public
        ? ref.watch(freeBookProgressProvider(book.workId))
        : null;
    final hasLastRead =
        freeProgress != null && (freeProgress.percentInt > 0 || freeProgress.currentPage > 1);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: EditorialCard(
        radius: 22,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
        child: Row(
          children: [
            BookCover.ofBook(book, width: 62, height: 92, heroTag: 'cover-${book.workId}'),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: context.text.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    book.authorLabelFor(s.unknownAuthor),
                    style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (book.firstPublishYear case final year?) _Badge('$year'),
                      if (book.pages case final pages?) _Badge(s.pagesShort(pages)),
                      if (book.rating case final rating?)
                        _Badge('★ ${rating.toStringAsFixed(1)}', warm: true),
                      if (book.ebookAccess == EbookAccess.public)
                        _Badge(
                          hasLastRead
                              ? s.lastReadShort(freeProgress.currentPage, freeProgress.percentInt)
                              : s.freeToRead,
                          highlight: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isFav ? s.removeFromShelf : s.saveToShelf,
              icon: Icon(
                isFav ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                color: isFav ? p.primary : p.muted,
              ),
              onPressed: () async {
                final result = await ref.read(toggleFavoriteProvider)(book);
                if (!context.mounted) return;
                result.when(
                  success: (_) {},
                  failure: (m) => context.showSnack(m, error: true),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.highlight = false, this.warm = false});
  final String label;
  final bool highlight;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = highlight
        ? p.primarySoft
        : warm
            ? p.accentSoft
            : p.paperDeep;
    final fg = highlight
        ? p.primary
        : warm
            ? p.onAccentSoft
            : p.muted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Sampul besar dengan judul, penulis, dan pill tag di bawahnya untuk carousel horizontal.
class CoverTile extends ConsumerWidget {
  const CoverTile({
    super.key,
    required this.book,
    required this.onTap,
    this.width = 122,
    this.heroPrefix = 'tile',
    this.showBadge = false,
  });

  final Book book;
  final VoidCallback onTap;
  final double width;
  final String heroPrefix;
  final bool showBadge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final freeProgress = book.ebookAccess == EbookAccess.public
        ? ref.watch(freeBookProgressProvider(book.workId))
        : null;
    final hasLastRead =
        freeProgress != null && (freeProgress.percentInt > 0 || freeProgress.currentPage > 1);
    final pillText = hasLastRead
        ? s.lastReadShort(freeProgress.currentPage, freeProgress.percentInt)
        : book.ebookAccess == EbookAccess.public
            ? s.freeTag
            : book.rating != null
                ? '★ ${book.rating!.toStringAsFixed(1)}'
                : book.firstPublishYear?.toString();

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                BookCover.ofBook(
                  book,
                  width: width,
                  height: width * 1.46,
                  heroTag: '$heroPrefix-${book.workId}',
                ),
                if (showBadge && book.ebookAccess == EbookAccess.public)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        s.freeTag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: p.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.25),
            ),
            const SizedBox(height: 2),
            Text(
              book.authorLabelFor(s.unknownAuthor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: p.muted),
            ),
            if (pillText != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.lineStrong),
                ),
                child: Text(
                  pillText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: p.muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
