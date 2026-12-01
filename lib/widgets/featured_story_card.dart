import 'package:flutter/material.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import 'book_cover.dart';
import 'literary_illustrations.dart';

/// Banner hero "Cerita Pilihan" bergaya modern-futuristik dengan warna
/// hijau zamrud khas logo PustakaKu.
class FeaturedStoryCard extends StatelessWidget {
  const FeaturedStoryCard({
    super.key,
    required this.book,
    required this.onTap,
    this.curatorNote,
  });

  final Book book;
  final VoidCallback onTap;
  final String? curatorNote;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bgTop = dark ? const Color(0xFF0A6B37) : p.primary;
    final bgBottom = dark ? const Color(0xFF053820) : p.primaryDeep;
    const cream = Color(0xFFFFFBF2);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom, const Color(0xFF0B4F4A)],
        ),
        boxShadow: [
          BoxShadow(
            color: bgTop.withValues(alpha: dark ? 0.25 : 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                top: -36,
                right: -24,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF4ADE80).withValues(alpha: 0.26),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              CustomPaint(
                painter: const HeroSparklesPainter(color: cream),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: cream.withValues(alpha: 0.35)),
                                color: cream.withValues(alpha: 0.12),
                              ),
                              child: Text(
                                s.featuredStory,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: cream,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.headlineSmall?.copyWith(
                                color: cream,
                                fontSize: 21,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              curatorNote?.isNotEmpty == true
                                  ? curatorNote!
                                  : s.byAuthor(
                                      book.authorLabelFor(s.unknownAuthor),
                                      book.firstPublishYear,
                                    ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cream.withValues(alpha: 0.85),
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: cream,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    book.ebookAccess == EbookAccess.public
                                        ? s.readNow
                                        : s.viewBook,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: bgBottom,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(Icons.arrow_forward_rounded, size: 15, color: bgBottom),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 100,
                        height: 142,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Transform.rotate(
                                angle: -0.08,
                                child: Container(
                                  width: 82,
                                  height: 124,
                                  decoration: BoxDecoration(
                                    color: cream.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            Transform.rotate(
                              angle: 0.06,
                              child: BookCover.ofBook(
                                book,
                                width: 86,
                                height: 128,
                                heroTag: 'hero-${book.workId}',
                              ),
                            ),
                            Positioned(
                              bottom: 2,
                              right: 12,
                              child: Container(
                                width: 14,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(2),
                                    bottom: Radius.circular(4),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
