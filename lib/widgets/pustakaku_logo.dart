import 'package:flutter/material.dart';

import '../core/extensions.dart';

/// Logo resmi PustakaKu dari aset gambar pengguna, beradaptasi otomatis
/// antara mode terang (#027E38) dan mode gelap (#34D38B).
class PustakakuLogoMark extends StatelessWidget {
  const PustakakuLogoMark({super.key, this.size = 32, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor = color ?? (dark ? p.primary : null);

    return Image.asset(
      'assets/brand/logo_mark.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: effectiveColor,
      colorBlendMode: effectiveColor != null ? BlendMode.srcIn : null,
      semanticLabel: 'Logo PustakaKu',
    );
  }
}

/// Logo horizontal lengkap: ikon buku terbuka + tipografi "Pustakaku".
class PustakakuWordmark extends StatelessWidget {
  const PustakakuWordmark({super.key, this.iconSize = 28, this.fontSize = 20});

  final double iconSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        PustakakuLogoMark(size: iconSize),
        const SizedBox(width: 8),
        Text(
          'Pustakaku',
          maxLines: 1,
          softWrap: false,
          style: context.text.titleLarge?.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: p.primary,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}
