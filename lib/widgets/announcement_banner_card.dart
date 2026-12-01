import 'package:flutter/material.dart';

import '../core/extensions.dart';
import '../models/announcement.dart';
import 'literary_illustrations.dart';

/// Kartu banner pengumuman penting di beranda yang sejajar & dapat di-slide
/// bersama Cerita Pilihan.
class AnnouncementBannerCard extends StatelessWidget {
  const AnnouncementBannerCard({
    super.key,
    required this.announcement,
    required this.onTap,
  });

  final Announcement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bgTop = dark ? const Color(0xFF0E5A56) : const Color(0xFF0F766E);
    final bgBottom = dark ? const Color(0xFF073634) : const Color(0xFF0B4F4A);
    const cream = Color(0xFFFFFBF2);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom, const Color(0xFF063D28)],
        ),
        boxShadow: [
          BoxShadow(
            color: bgTop.withValues(alpha: dark ? 0.25 : 0.2),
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
                        const Color(0xFF5EEAD4).withValues(alpha: 0.22),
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
                                s.announcementBannerBadge(announcement.category),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: cream,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              announcement.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.headlineSmall?.copyWith(
                                color: cream,
                                fontSize: 20,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              announcement.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cream.withValues(alpha: 0.86),
                                height: 1.35,
                              ),
                            ),
                            const Spacer(),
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
                                    s.seeNotices,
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
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: cream.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: cream.withValues(alpha: 0.25)),
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          size: 40,
                          color: cream,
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
