import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../widgets/book_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/skeleton.dart';
import 'book_detail_screen.dart';

/// Definisi kategori koleksi untuk dijelajahi dari beranda.
typedef BookCategory = ({
  String label,
  String query,
  IconData icon,
  Color tint,
  Color iconColor,
});

/// Halaman khusus daftar buku untuk satu kategori koleksi yang dipilih dari beranda.
class CategoryBooksScreen extends ConsumerStatefulWidget {
  const CategoryBooksScreen({
    super.key,
    required this.category,
    required this.allCategories,
  });

  final BookCategory category;
  final List<BookCategory> allCategories;

  @override
  ConsumerState<CategoryBooksScreen> createState() => _CategoryBooksScreenState();
}

class _CategoryBooksScreenState extends ConsumerState<CategoryBooksScreen> {
  final _scroll = ScrollController();
  late BookCategory _current;
  List<Book> _books = const [];
  int _totalFound = 0;
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _current = widget.category;
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 350) {
        _loadMore();
      }
    });
    _fetchFirst();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _fetchFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });

    final res = await ref.read(openLibraryApiProvider).search(_current.query, page: 1);
    if (!mounted) return;

    res.when(
      success: (data) => setState(() {
        _books = data.books;
        _totalFound = data.totalFound;
        _loading = false;
      }),
      failure: (msg) => setState(() {
        _error = msg;
        _loading = false;
      }),
    );
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _books.length >= _totalFound) return;
    setState(() => _loadingMore = true);
    final nextPage = _page + 1;
    final res = await ref.read(openLibraryApiProvider).search(_current.query, page: nextPage);
    if (!mounted) return;

    res.when(
      success: (data) => setState(() {
        _books = [..._books, ...data.books];
        _page = nextPage;
        _loadingMore = false;
      }),
      failure: (_) => setState(() => _loadingMore = false),
    );
  }

  void _selectCategory(BookCategory cat) {
    if (cat.label == _current.label) return;
    setState(() => _current = cat);
    _fetchFirst();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.collectionTitle(s.categoryLabel(_current.label)),
              style: context.text.titleLarge,
            ),
            if (!_loading && _error == null)
              Text(
                s.booksAvailable(_totalFound),
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              itemCount: widget.allCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = widget.allCategories[i];
                final selected = cat.label == _current.label;
                return Material(
                  color: selected ? p.primary : p.card,
                  shape: StadiumBorder(side: BorderSide(color: selected ? p.primary : p.line)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _selectCategory(cat),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: selected ? Colors.white.withValues(alpha: 0.2) : cat.tint,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              cat.icon,
                              size: 13,
                              color: selected ? p.onPrimary : cat.iconColor,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            s.categoryLabel(cat.label),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              color: selected ? p.onPrimary : p.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const HomeSkeleton()
                : _error != null
                    ? EmptyState(
                        icon: Icons.wifi_off_rounded,
                        title: s.loadCategoryFailed,
                        message: _error,
                        action: FilledButton.tonal(
                          onPressed: _fetchFirst,
                          child: Text(s.retry),
                        ),
                      )
                    : _books.isEmpty
                        ? EmptyState(
                            icon: Icons.menu_book_outlined,
                            title: s.noBooksYet,
                            message: s.tryAnotherCategory,
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              const gap = 14.0;
                              final tileWidth = (constraints.maxWidth - 40 - gap) / 2;
                              final mainExtent = tileWidth * 1.18 + 114;

                              return RefreshIndicator(
                                onRefresh: _fetchFirst,
                                child: CustomScrollView(
                                  controller: _scroll,
                                  slivers: [
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                                      sliver: SliverGrid(
                                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          crossAxisSpacing: gap,
                                          mainAxisSpacing: gap,
                                          mainAxisExtent: mainExtent,
                                        ),
                                        delegate: SliverChildBuilderDelegate(
                                          (context, i) => BookGridCard(
                                            book: _books[i],
                                            heroPrefix: 'cat-${_current.label}',
                                            onTap: () => Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => BookDetailScreen(
                                                  book: _books[i],
                                                  heroTag: 'cat-${_current.label}-${_books[i].workId}',
                                                ),
                                              ),
                                            ),
                                          ),
                                          childCount: _books.length,
                                        ),
                                      ),
                                    ),
                                    SliverToBoxAdapter(
                                      child: _loadingMore
                                          ? const Padding(
                                              padding: EdgeInsets.all(16),
                                              child: Center(child: CircularProgressIndicator()),
                                            )
                                          : const SizedBox(height: 24),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
