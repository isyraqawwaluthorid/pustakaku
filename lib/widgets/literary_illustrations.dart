import 'package:flutter/material.dart';

import '../core/extensions.dart';

/// Ilustrasi cangkir teh hangat dan tumpukan buku untuk kartu Target Hari Ini,
/// terinspirasi sudut kanan bawah kartu Today's Goal pada desain Lumo.
class CozyBooksTeaIllustration extends StatelessWidget {
  const CozyBooksTeaIllustration({super.key, this.size = const Size(96, 68)});

  final Size size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      size: size,
      painter: _CozyBooksTeaPainter(
        bookA: p.primary,
        bookB: p.accent,
        bookC: p.plum,
        page: p.paperDeep,
        cup: p.card,
        line: p.lineStrong,
        leaf: const Color(0xFF6B8E6E),
      ),
    );
  }
}

class _CozyBooksTeaPainter extends CustomPainter {
  _CozyBooksTeaPainter({
    required this.bookA,
    required this.bookB,
    required this.bookC,
    required this.page,
    required this.cup,
    required this.line,
    required this.leaf,
  });

  final Color bookA;
  final Color bookB;
  final Color bookC;
  final Color page;
  final Color cup;
  final Color line;
  final Color leaf;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Bayangan meja lembut
    final shadowPaint = Paint()..color = line.withValues(alpha: 0.45);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.84, w * 0.92, h * 0.13),
      shadowPaint,
    );

    // Tumpukan buku di kanan
    void drawBook(Rect rect, Color coverColor, Color spineTrim) {
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3.5));
      canvas.drawRRect(rrect, Paint()..color = coverColor);
      // Lembar halaman di tengah
      final pageRect = Rect.fromLTWH(
        rect.left + 6,
        rect.top + 2.5,
        rect.width - 10,
        rect.height - 5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pageRect, const Radius.circular(2)),
        Paint()..color = page,
      );
      // Garis tipis tulang buku
      canvas.drawLine(
        Offset(rect.left + 4, rect.top + 2),
        Offset(rect.left + 4, rect.bottom - 2),
        Paint()
          ..color = spineTrim
          ..strokeWidth = 1.4,
      );
    }

    drawBook(
      Rect.fromLTWH(w * 0.42, h * 0.71, w * 0.52, h * 0.17),
      bookA,
      page.withValues(alpha: 0.6),
    );
    drawBook(
      Rect.fromLTWH(w * 0.45, h * 0.55, w * 0.46, h * 0.16),
      bookC,
      page.withValues(alpha: 0.5),
    );
    drawBook(
      Rect.fromLTWH(w * 0.48, h * 0.40, w * 0.40, h * 0.15),
      bookB,
      page.withValues(alpha: 0.65),
    );

    // Tangkai daun kecil di belakang buku
    final stemPaint = Paint()
      ..color = leaf.withValues(alpha: 0.85)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final stemPath = Path()
      ..moveTo(w * 0.66, h * 0.40)
      ..quadraticBezierTo(w * 0.62, h * 0.22, w * 0.72, h * 0.08);
    canvas.drawPath(stemPath, stemPaint);

    final leafPaint = Paint()..color = leaf.withValues(alpha: 0.75);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.61, h * 0.24), width: 9, height: 5),
      leafPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.72, h * 0.18), width: 9, height: 5),
      leafPaint,
    );

    // Cangkir teh di kiri
    final saucerRect = Rect.fromLTWH(w * 0.07, h * 0.80, w * 0.34, h * 0.08);
    canvas.drawRRect(
      RRect.fromRectAndRadius(saucerRect, const Radius.circular(4)),
      Paint()..color = line,
    );

    final cupRect = Rect.fromLTWH(w * 0.10, h * 0.54, w * 0.26, h * 0.27);
    final cupPath = Path()
      ..moveTo(cupRect.left, cupRect.top)
      ..lineTo(cupRect.right, cupRect.top)
      ..quadraticBezierTo(cupRect.right - 2, cupRect.bottom, cupRect.center.dx, cupRect.bottom)
      ..quadraticBezierTo(cupRect.left + 2, cupRect.bottom, cupRect.left, cupRect.top)
      ..close();
    canvas.drawPath(cupPath, Paint()..color = cup);
    canvas.drawPath(
      cupPath,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // Gagang cangkir
    canvas.drawArc(
      Rect.fromLTWH(cupRect.right - 3, cupRect.top + 4, 9, 12),
      -1.3,
      2.6,
      false,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Permukaan teh hangat
    canvas.drawOval(
      Rect.fromLTWH(cupRect.left + 2, cupRect.top - 2, cupRect.width - 4, 5),
      Paint()..color = bookB.withValues(alpha: 0.7),
    );

    // Uap teh halus
    final steamPaint = Paint()
      ..color = line.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (final dx in [0.19, 0.26]) {
      final p = Path()
        ..moveTo(w * dx, h * 0.48)
        ..quadraticBezierTo(w * (dx - 0.03), h * 0.41, w * dx, h * 0.35);
      canvas.drawPath(p, steamPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CozyBooksTeaPainter old) =>
      old.bookA != bookA || old.bookB != bookB || old.cup != cup;
}

/// Aksen dekoratif buku terbuka & pita emas untuk banner Cerita Pilihan (gaya Readwell).
class HeroSparklesPainter extends CustomPainter {
  const HeroSparklesPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Lengkung halaman buku halus di latar belakang kanan
    for (var i = 0; i < 3; i++) {
      final r = size.height * (0.48 + i * 0.22);
      canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.56), r, p);
    }

    // Bintang kilau kecil
    final dot = Paint()..color = color.withValues(alpha: 0.28);
    canvas.drawCircle(Offset(size.width * 0.58, size.height * 0.22), 2.5, dot);
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.18), 3, dot);
    canvas.drawCircle(Offset(size.width * 0.64, size.height * 0.82), 2, dot);
  }

  @override
  bool shouldRepaint(covariant HeroSparklesPainter old) => old.color != color;
}
