import 'package:flutter/material.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import 'book_cover.dart';
import 'editorial_card.dart';

/// Kartu "Lanjutkan Membaca" / "Continue Reading".
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    super.key,
    required this.book,
    required this.progressPercent,
    required this.timeLeft,
    required this.onTap,
  });

  final Book book;
  final double progressPercent;
  final String timeLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final tagLabel = book.ebookAccess == EbookAccess.public
        ? s.freeEbook
        : book.firstPublishYear != null
            ? '${book.firstPublishYear}'
            : s.selectionTag;

    return EditorialCard(
      radius: 26,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover.ofBook(
            book,
            width: 82,
            height: 122,
            heroTag: 'continue-${book.workId}',
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.continueReading,
                  style: context.text.labelMedium?.copyWith(
                    color: p.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  book.title,
                  style: context.text.titleLarge?.copyWith(fontSize: 18, height: 1.18),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  book.authorLabelFor(s.unknownAuthor),
                  style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 12.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.plumSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tagLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.plum,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: progressPercent,
                                    backgroundColor: p.paperDeep,
                                    color: p.primary,
                                    minHeight: 6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${(progressPercent * 100).toInt()}%',
                                style: context.text.labelMedium?.copyWith(
                                  color: p.muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            timeLeft,
                            style: context.text.labelSmall?.copyWith(
                              color: p.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: p.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: p.primary.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(Icons.play_arrow_rounded, size: 22, color: p.onPrimary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
