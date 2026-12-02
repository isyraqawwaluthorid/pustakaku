import 'package:flutter/material.dart';

/// Gaya "Perpustakaan Editorial" terinspirasi Readwell & Lumo:
/// latar gading hangat (#FAF6F0), kartu putih bersih berbayang lembut,
/// aksen marun-burgundy (#6B1D2F) & kuning madu (#DE8B32), judul serif Fraunces,
/// dan teks Plus Jakarta Sans.
///
/// Warna di luar [ColorScheme] disimpan di [AppPalette], sebuah [ThemeExtension],
/// sehingga mode terang dan gelap tetap konsisten via `context.palette`.
abstract final class AppTheme {
  static const serif = 'Fraunces';
  static const sans = 'PlusJakartaSans';

  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.primary,
      secondary: p.accent,
      onSecondary: p.onPrimary,
      secondaryContainer: p.accentSoft,
      onSecondaryContainer: p.onAccentSoft,
      tertiary: p.plum,
      onTertiary: Colors.white,
      error: p.error,
      onError: Colors.white,
      surface: p.paper,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.card,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.paperDeep,
      surfaceContainerHighest: p.paperDeep,
      outline: p.muted,
      outlineVariant: p.line,
      shadow: Colors.black,
      inverseSurface: p.ink,
      onInverseSurface: p.paper,
      inversePrimary: p.primarySoft,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: sans,
      scaffoldBackgroundColor: p.paper,
      extensions: [p],
    );

    TextStyle? serifStyle(TextStyle? s, {double? size, FontWeight w = FontWeight.w700}) =>
        s?.copyWith(fontFamily: serif, fontWeight: w, fontSize: size, color: p.ink, height: 1.15);

    final text = base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink);
    final textTheme = text.copyWith(
      displaySmall: serifStyle(text.displaySmall, size: 34),
      headlineLarge: serifStyle(text.headlineLarge, size: 32),
      headlineMedium: serifStyle(text.headlineMedium, size: 28),
      headlineSmall: serifStyle(text.headlineSmall, size: 24),
      titleLarge: serifStyle(text.titleLarge, size: 20),
      titleMedium: serifStyle(text.titleMedium, size: 17, w: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.5),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
    );

    final rounded18 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: TextStyle(color: p.muted, fontSize: 14),
        prefixIconColor: p.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: p.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          textStyle: const TextStyle(fontFamily: sans, fontSize: 15, fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(52, 52),
          foregroundColor: p.primary,
          side: BorderSide(color: p.lineStrong),
          textStyle: const TextStyle(fontFamily: sans, fontSize: 15, fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: const TextStyle(fontFamily: sans, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.paperDeep,
        labelStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600, fontFamily: sans),
        side: BorderSide(color: p.line),
        shape: const StadiumBorder(),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        extendedTextStyle: const TextStyle(fontFamily: sans, fontWeight: FontWeight.w700),
        shape: rounded18,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 70,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: sans,
            fontSize: 11.5,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.primary : p.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? p.primary : p.muted,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(iconColor: p.primary),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.paper, fontFamily: sans),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: textTheme.titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: p.primary,
          selectedForegroundColor: p.onPrimary,
          foregroundColor: p.ink,
          side: BorderSide(color: p.lineStrong),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}

/// Token warna di luar ColorScheme bawaan Material.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.paper,
    required this.paperDeep,
    required this.card,
    required this.ink,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.primary,
    required this.primaryDeep,
    required this.onPrimary,
    required this.primarySoft,
    required this.plum,
    required this.plumSoft,
    required this.accent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.shadow,
    required this.error,
    required this.covers,
  });

  final Color paper; // latar gading hangat
  final Color paperDeep; // krem hangat untuk kotak ikon & backdrop sampul
  final Color card; // kartu putih bersih
  final Color ink; // teks utama coklat-arang hangat
  final Color muted; // teks sekunder
  final Color line; // garis tipis hangat
  final Color lineStrong; // garis tombol outline
  final Color primary; // marun burgundy (gaya Readwell)
  final Color primaryDeep; // marun gelap untuk gradasi hero banner
  final Color onPrimary;
  final Color primarySoft;
  final Color plum; // ungu editorial lembut (gaya Lumo)
  final Color plumSoft;
  final Color accent; // kuning madu/amber hangat (streak & progress goal)
  final Color accentSoft;
  final Color onAccentSoft;
  final Color shadow; // warna bayangan lembut kartu
  final Color error;

  /// Warna sampul cadangan saat buku tidak punya gambar sampul.
  final List<Color> covers;

  /// Bayangan kartu lembut ala Lumo & Readwell.
  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: shadow,
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static const light = AppPalette(
    paper: Color(0xFFFFF9ED),
    paperDeep: Color(0xFFF0F6F2),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF13221A),
    muted: Color(0xFF5D7066),
    line: Color(0xFFE3ECE6),
    lineStrong: Color(0xFFC9DDD0),
    primary: Color(0xFF027E38),
    primaryDeep: Color(0xFF014D22),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE3F5EB),
    plum: Color(0xFF0F766E),
    plumSoft: Color(0xFFE1F6F3),
    accent: Color(0xFFE08E26),
    accentSoft: Color(0xFFFDF2DF),
    onAccentSoft: Color(0xFF8C530A),
    shadow: Color(0x0D053B1D),
    error: Color(0xFFB3261E),
    covers: [
      Color(0xFF027E38),
      Color(0xFF0F766E),
      Color(0xFF1E3A5F),
      Color(0xFF8C530A),
      Color(0xFF3E4C5E),
      Color(0xFF0B5C4B),
    ],
  );

  static const dark = AppPalette(
    paper: Color(0xFF0B120E),
    paperDeep: Color(0xFF132019),
    card: Color(0xFF121C16),
    ink: Color(0xFFEEF7F1),
    muted: Color(0xFF9CB4A6),
    line: Color(0xFF1F3126),
    lineStrong: Color(0xFF2D4738),
    primary: Color(0xFF34D38B),
    primaryDeep: Color(0xFF064E29),
    onPrimary: Color(0xFF042112),
    primarySoft: Color(0xFF133022),
    plum: Color(0xFF38D4C2),
    plumSoft: Color(0xFF122C2A),
    accent: Color(0xFFF2B154),
    accentSoft: Color(0xFF2E2414),
    onAccentSoft: Color(0xFFF6C87E),
    shadow: Color(0x3D000000),
    error: Color(0xFFF2B8B5),
    covers: [
      Color(0xFF0B6E3A),
      Color(0xFF0F766E),
      Color(0xFF26496E),
      Color(0xFF9A6520),
      Color(0xFF2D5E4F),
      Color(0xFF1D4D4A),
    ],
  );

  /// Warna sampul cadangan yang stabil untuk sebuah kunci (judul/id buku).
  Color coverFor(String key) => covers[key.hashCode.abs() % covers.length];

  @override
  AppPalette copyWith({Color? primary, Color? accent}) => AppPalette(
        paper: paper,
        paperDeep: paperDeep,
        card: card,
        ink: ink,
        muted: muted,
        line: line,
        lineStrong: lineStrong,
        primary: primary ?? this.primary,
        primaryDeep: primaryDeep,
        onPrimary: onPrimary,
        primarySoft: primarySoft,
        plum: plum,
        plumSoft: plumSoft,
        accent: accent ?? this.accent,
        accentSoft: accentSoft,
        onAccentSoft: onAccentSoft,
        shadow: shadow,
        error: error,
        covers: covers,
      );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      paper: l(paper, other.paper),
      paperDeep: l(paperDeep, other.paperDeep),
      card: l(card, other.card),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      primary: l(primary, other.primary),
      primaryDeep: l(primaryDeep, other.primaryDeep),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      plum: l(plum, other.plum),
      plumSoft: l(plumSoft, other.plumSoft),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      onAccentSoft: l(onAccentSoft, other.onAccentSoft),
      shadow: l(shadow, other.shadow),
      error: l(error, other.error),
      covers: [for (var i = 0; i < covers.length; i++) l(covers[i], other.covers[i])],
    );
  }
}
