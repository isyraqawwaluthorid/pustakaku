import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../widgets/async_value_widget.dart';
import '../widgets/book_cover.dart';
import '../widgets/empty_state.dart';
import 'book_detail_screen.dart';
import 'main_shell.dart';

/// Rak Saya bergaya rak buku kayu 3D: sampul buku tersusun berdiri di atas
/// papan rak kayu, dapat di-scroll ke bawah, dan saat ditekan memiliki animasi
/// buku terbuka & close-up 60fps menuju halaman detail (serta animasi menutup
/// kembali ke rak saat ditekan tombol kembali).
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openShelfBook(BuildContext context, Book book) {
    Navigator.of(context).push(
      _ShelfBookOpenRoute(
        builder: (_) => BookDetailScreen(
          book: book,
          heroTag: 'shelf-${book.workId}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tabScrollTopProvider, (_, next) {
      if (next.tabId == 'shelf' && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final p = context.palette;
    final s = context.s;
    final favorites = ref.watch(favoritesProvider);
    final count = favorites.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Text(s.myShelfTitle, style: context.text.headlineSmall),
        actions: [
          if (count > 0)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  s.bookCountPill(count),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: AsyncValueWidget(
        value: favorites,
        onRetry: () => ref.invalidate(favoritesProvider),
        data: (books) {
          if (books.isEmpty) {
            return EmptyState(
              icon: Icons.collections_bookmark_outlined,
              title: s.emptyShelfTitle,
              message: s.emptyShelfMessage,
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final perShelf = constraints.maxWidth >= 520 ? 5 : 4;
              final rows = <List<Book>>[
                for (var i = 0; i < books.length; i += perShelf)
                  books.sublist(i, math.min(i + perShelf, books.length)),
              ];

              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                itemCount: rows.length,
                itemBuilder: (context, rowIndex) => _WoodenShelfRow(
                  books: rows[rowIndex],
                  slotsPerShelf: perShelf,
                  onTapBook: (b) => _openShelfBook(context, b),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _WoodenShelfRow extends StatelessWidget {
  const _WoodenShelfRow({
    required this.books,
    required this.slotsPerShelf,
    required this.onTapBook,
  });

  final List<Book> books;
  final int slotsPerShelf;
  final void Function(Book book) onTapBook;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final woodTop = dark ? const Color(0xFF9F7340) : const Color(0xFFE7BF82);
    final woodMid = dark ? const Color(0xFF7B542A) : const Color(0xFFC58F4E);
    final woodEdge = dark ? const Color(0xFF56381A) : const Color(0xFF946129);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: LayoutBuilder(
              builder: (context, c) {
                const spacing = 10.0;
                final bookWidth = (c.maxWidth - spacing * (slotsPerShelf - 1)) / slotsPerShelf;
                final baseHeight = bookWidth * 1.44;

                return SizedBox(
                  height: baseHeight + 10,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < slotsPerShelf; i++) ...[
                        if (i > 0) const SizedBox(width: spacing),
                        SizedBox(
                          width: bookWidth,
                          child: i < books.length
                              ? _ShelfBookItem(
                                  book: books[i],
                                  width: bookWidth,
                                  // Variasi tinggi halus 0..6 px agar tampak alami seperti rak asli
                                  height: baseHeight + ((books[i].workId.hashCode.abs() % 3) * 3),
                                  onTap: () => onTapBook(books[i]),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          // Papan rak kayu 3D
          Container(
            height: 15,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [woodTop, woodMid, woodEdge],
                stops: const [0.0, 0.48, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.45 : 0.24),
                  blurRadius: 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelfBookItem extends StatelessWidget {
  const _ShelfBookItem({
    required this.book,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final Book book;
  final double width;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: RepaintBoundary(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 6,
                offset: const Offset(2, 2),
              ),
            ],
          ),
          child: Hero(
            tag: 'shelf-${book.workId}',
            flightShuttleBuilder: (
              flightContext,
              animation,
              flightDirection,
              fromHeroContext,
              toHeroContext,
            ) {
              // Animasi 60fps berbasis GPU: buku berayun terbuka di tulang kiri
              // saat close-up ke detail, dan menutup rapi saat kembali ke rak.
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final t = Curves.easeInOutCubic.transform(animation.value);
                  final openSwing = math.sin(t * math.pi) * 0.42;
                  final matrix = Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateY(-openSwing);
                  return Transform(
                    alignment: Alignment.centerLeft,
                    transform: matrix,
                    child: child,
                  );
                },
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: BookCover.ofBook(
                    book,
                    size: CoverSize.large,
                    width: 152,
                    height: 224,
                    elevated: false,
                  ),
                ),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                BookCover.ofBook(
                  book,
                  width: width,
                  height: height,
                  elevated: false,
                ),
                // Strip punggung buku tipis di sisi kiri (ala rak buku asli pada foto)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)),
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withValues(alpha: 0.42),
                          Colors.white.withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rute transisi khusus halaman Rak Saya: cepat, bebas lag, dengan fade lembut
/// agar fokus penuh pada animasi Hero buku yang terbuka & close-up.
class _ShelfBookOpenRoute<T> extends PageRouteBuilder<T> {
  _ShelfBookOpenRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 360),
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
}
