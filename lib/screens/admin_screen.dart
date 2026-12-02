import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../core/l10n.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../models/curated_home.dart';
import '../models/review.dart';
import '../providers/providers.dart';
import '../widgets/async_value_widget.dart';
import '../widgets/book_cover.dart';
import '../widgets/editorial_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/rating_stars.dart';
import 'book_detail_screen.dart';
import 'main_shell.dart';

Future<void> _refreshAdminData(WidgetRef ref) async {
  ref.invalidate(allUsersProvider);
  ref.invalidate(allReviewsProvider);
  ref.invalidate(curatedHomeProvider);
  await Future.wait([
    ref.read(allUsersProvider.future).catchError((_) => const <AppUser>[]),
    ref.read(allReviewsProvider.future).catchError((_) => const <Review>[]),
  ]);
}

void _openBookDetail(BuildContext context, Book book, {bool scrollToReviews = false}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BookDetailScreen(
        book: book,
        heroTag: 'admin-${book.workId}',
        scrollToReviews: scrollToReviews,
      ),
    ),
  );
}

enum _AdminTab {
  stats(Icons.analytics_outlined),
  curate(Icons.auto_stories_outlined),
  reviews(Icons.rate_review_outlined),
  users(Icons.people_outline_rounded);

  const _AdminTab(this.icon);
  final IconData icon;

  String labelFor(AppStrings s) => switch (this) {
        stats => s.adminTabStats,
        curate => s.adminTabCurate,
        reviews => s.adminTabReviews,
        users => s.adminTabUsers,
      };
}

/// Panel Admin terpadu: Statistik Buku & Pengguna Aktif, Kurasi Beranda,
/// Moderasi Ulasan, serta Pencarian & Penangguhan Akun Pengguna.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  final _scroll = ScrollController();
  _AdminTab _tab = _AdminTab.stats;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tabScrollTopProvider, (_, next) {
      if (next.tabId == 'admin' && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final p = context.palette;
    final s = context.s;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 74,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.adminPanelTitle, style: context.text.headlineSmall),
            const SizedBox(height: 2),
            Text(
              s.adminPanelSub,
              style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              itemCount: _AdminTab.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = _AdminTab.values[i];
                final selected = t == _tab;
                return Material(
                  color: selected ? p.primary : p.card,
                  shape: StadiumBorder(side: BorderSide(color: selected ? p.primary : p.line)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() => _tab = t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            t.icon,
                            size: 16,
                            color: selected ? p.onPrimary : p.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.labelFor(s),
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
            child: switch (_tab) {
              _AdminTab.stats => _StatsTab(scrollController: _scroll),
              _AdminTab.curate => _CurateTab(scrollController: _scroll),
              _AdminTab.reviews => _ReviewsModerationTab(scrollController: _scroll),
              _AdminTab.users => _UsersTab(scrollController: _scroll),
            },
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 1. STATISTIK BUKU & PENGGUNA PALING AKTIF
// =============================================================================

class _StatsTab extends ConsumerWidget {
  const _StatsTab({required this.scrollController});
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final usersAsync = ref.watch(allUsersProvider);
    final reviewsAsync = ref.watch(allReviewsProvider);
    final todayKey = dateKeyOf(DateTime.now());

    return AsyncValueWidget(
      value: usersAsync,
      onRetry: () => ref.invalidate(allUsersProvider),
      data: (users) {
        final reviews = reviewsAsync.value ?? const <Review>[];
        final readerUsers = users.where((u) => !u.isAdmin).toList();
        final activeTodayCount = readerUsers
            .where((u) => u.readingDate == todayKey && u.readingSecondsToday > 0)
            .length;
        int shelfCountOf(AppUser u) =>
            u.favoriteCount > u.favoriteSummaries.length ? u.favoriteCount : u.favoriteSummaries.length;
        int minsTodayOf(AppUser u) {
          if (u.readingDate != todayKey || u.readingSecondsToday <= 0) return 0;
          return u.readingSecondsToday < 60 ? 1 : u.readingSecondsToday ~/ 60;
        }
        final totalSavedCount = users.fold<int>(0, (sum, u) => sum + shelfCountOf(u));

        // Agregasi statistik buku populer dari simpanan pengguna + ulasan komunitas
        final bookCounts = <String, ({Book book, int saves, int reviewCount, int ratingSum})>{};
        for (final u in users) {
          for (final b in u.favoriteSummaries) {
            final cur = bookCounts[b.workId];
            bookCounts[b.workId] = (
              book: cur?.book ?? b,
              saves: (cur?.saves ?? 0) + 1,
              reviewCount: cur?.reviewCount ?? 0,
              ratingSum: cur?.ratingSum ?? 0,
            );
          }
        }
        for (final r in reviews) {
          final cur = bookCounts[r.bookId];
          final existing = cur?.book;
          final fallbackBook = Book(
            workId: r.bookId,
            title: existing?.title ??
                (r.bookTitle?.isNotEmpty == true
                    ? r.bookTitle!
                    : (s.en ? 'Book (${r.bookId})' : 'Buku (${r.bookId})')),
            authors: (existing != null && existing.authors.isNotEmpty)
                ? existing.authors
                : r.bookAuthors,
            firstPublishYear: existing?.firstPublishYear,
            coverId: existing?.coverId ?? r.bookCoverId,
            rating: existing?.rating,
            pages: existing?.pages,
            ebookAccess: existing?.ebookAccess ?? EbookAccess.unavailable,
            iaId: existing?.iaId,
          );
          bookCounts[r.bookId] = (
            book: fallbackBook,
            saves: cur?.saves ?? 0,
            reviewCount: (cur?.reviewCount ?? 0) + 1,
            ratingSum: (cur?.ratingSum ?? 0) + r.rating,
          );
        }

        final popularBooks = bookCounts.values.toList()
          ..sort((a, b) {
            final scoreA = a.saves * 2 + a.reviewCount;
            final scoreB = b.saves * 2 + b.reviewCount;
            return scoreB.compareTo(scoreA);
          });

        // Pengguna paling aktif (berdasarkan durasi baca hari ini, streak, & koleksi)
        final activeReaders = [...readerUsers]
          ..sort((a, b) {
            final secsA = a.readingDate == todayKey ? a.readingSecondsToday : 0;
            final secsB = b.readingDate == todayKey ? b.readingSecondsToday : 0;
            final cmpSecs = secsB.compareTo(secsA);
            if (cmpSecs != 0) return cmpSecs;
            final cmpStreak = b.streakDays.compareTo(a.streakDays);
            if (cmpStreak != 0) return cmpStreak;
            return shelfCountOf(b).compareTo(shelfCountOf(a));
          });

        return RefreshIndicator(
          onRefresh: () => _refreshAdminData(ref),
          child: ListView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
            // Kartu ringkasan 2x2
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: s.totalUsers,
                    value: '${users.length}',
                    icon: Icons.people_outline_rounded,
                    bg: p.primarySoft,
                    fg: p.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryStatCard(
                    label: s.activeToday,
                    value: '$activeTodayCount',
                    icon: Icons.auto_stories_rounded,
                    bg: p.plumSoft,
                    fg: p.plum,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryStatCard(
                    label: s.savedBooks,
                    value: '$totalSavedCount',
                    icon: Icons.bookmark_added_outlined,
                    bg: p.accentSoft,
                    fg: p.onAccentSoft,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryStatCard(
                    label: s.totalReviews,
                    value: '${reviews.length}',
                    icon: Icons.reviews_outlined,
                    bg: p.paperDeep,
                    fg: p.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),
            Text(s.popularBooksStats, style: context.text.titleMedium),
            const SizedBox(height: 10),
            if (popularBooks.isEmpty)
              EditorialCard(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Text(
                  s.noPopularBooksYet,
                  style: TextStyle(color: p.muted),
                ),
              )
            else
              for (final (idx, item) in popularBooks.take(6).indexed)
                _PopularBookTile(
                  rank: idx + 1,
                  book: item.book,
                  saves: item.saves,
                  reviewCount: item.reviewCount,
                  ratingSum: item.ratingSum,
                ),

            const SizedBox(height: 16),
            Text(s.mostActiveUsers, style: context.text.titleMedium),
            const SizedBox(height: 10),
            if (activeReaders.isEmpty)
              EditorialCard(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Text(
                  s.noRegisteredUsers,
                  style: TextStyle(color: p.muted),
                ),
              )
            else
              for (final (idx, u) in activeReaders.take(8).indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EditorialCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: idx == 0 ? p.accentSoft : p.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              u.displayName.initials,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: idx == 0 ? p.onAccentSoft : p.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                u.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              s.minsReadToday(minsTodayOf(u)),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.streakAndShelf(u.streakDays, shelfCountOf(u)),
                              style: TextStyle(fontSize: 11, color: p.muted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          ),
        );
      },
    );
  }
}

class _PopularBookTile extends ConsumerWidget {
  const _PopularBookTile({
    required this.rank,
    required this.book,
    required this.saves,
    required this.reviewCount,
    required this.ratingSum,
  });

  final int rank;
  final Book book;
  final int saves;
  final int reviewCount;
  final int ratingSum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final needsResolve = book.coverId == null ||
        book.title.startsWith('Buku (') ||
        book.title.startsWith('Book (');
    final resolved = needsResolve ? ref.watch(workBookProvider(book.workId)).value : null;
    final displayBook = resolved ?? book;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: EditorialCard(
        radius: 20,
        padding: const EdgeInsets.all(12),
        onTap: () => _openBookDetail(context, displayBook),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: rank == 1 ? p.primary : p.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: rank == 1 ? p.onPrimary : p.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            BookCover.ofBook(displayBook, width: 40, height: 58, elevated: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayBook.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.bookStatLine(
                      saves,
                      reviewCount,
                      reviewCount > 0 ? ratingSum / reviewCount : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return EditorialCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 21, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: context.text.headlineSmall?.copyWith(fontSize: 22)),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: p.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 2. KURASI CERITA PILIHAN & PILIHAN EDITOR
// =============================================================================

class _CurateTab extends ConsumerStatefulWidget {
  const _CurateTab({required this.scrollController});
  final ScrollController scrollController;

  @override
  ConsumerState<_CurateTab> createState() => _CurateTabState();
}

class _CurateTabState extends ConsumerState<_CurateTab> {
  final _queryCtrl = TextEditingController();
  List<Book> _results = const [];
  bool _searching = false;
  String? _searchError;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _queryCtrl.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searchError = null;
    });

    final res = await ref.read(openLibraryApiProvider).search(q, page: 1);
    if (!mounted) return;
    res.when(
      success: (page) => setState(() {
        _results = page.books.take(12).toList();
        _searching = false;
      }),
      failure: (msg) => setState(() {
        _searchError = msg;
        _searching = false;
      }),
    );
  }

  Future<void> _setFeatured(Book book, CuratedHome current) async {
    final s = context.s;
    final noteCtrl = TextEditingController(text: current.featuredNote ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = ctx.s;
        return AlertDialog(
          title: Text(cs.setFeaturedBtn),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(book.title, style: ctx.text.titleSmall),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: cs.librarianNoteLabel,
                  hintText: cs.librarianNoteHint,
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(cs.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(cs.save),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    if (ok != true) return;

    final next = CuratedHome(
      featuredBook: book,
      featuredNote: noteCtrl.text,
      editorPicks: current.editorPicks,
    );
    final res = await ref.read(firestoreServiceProvider).saveCuratedHome(next);
    if (!mounted) return;
    res.when(
      success: (_) => context.showSnack(s.featuredSavedSnack(book.title)),
      failure: (m) => context.showSnack(m, error: true),
    );
  }

  Future<void> _toggleEditorPick(Book book, CuratedHome current) async {
    final s = context.s;
    final exists = current.editorPicks.any((b) => b.workId == book.workId);
    final nextList = exists
        ? current.editorPicks.where((b) => b.workId != book.workId).toList()
        : [book, ...current.editorPicks].take(6).toList();
    final next = CuratedHome(
      featuredBook: current.featuredBook,
      featuredNote: current.featuredNote,
      editorPicks: nextList,
    );
    final res = await ref.read(firestoreServiceProvider).saveCuratedHome(next);
    if (!mounted) return;
    res.when(
      success: (_) => context.showSnack(
        exists ? s.editorPickRemoved : s.editorPickAdded,
      ),
      failure: (m) => context.showSnack(m, error: true),
    );
  }

  Future<void> _clearFeatured(CuratedHome current) async {
    final s = context.s;
    final next = CuratedHome(
      featuredBook: null,
      featuredNote: null,
      editorPicks: current.editorPicks,
    );
    final res = await ref.read(firestoreServiceProvider).saveCuratedHome(next);
    if (!mounted) return;
    res.when(
      success: (_) => context.showSnack(s.featuredResetSnack),
      failure: (m) => context.showSnack(m, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final curated = ref.watch(curatedHomeProvider).value ?? CuratedHome.empty;

    return RefreshIndicator(
      onRefresh: () => _refreshAdminData(ref),
      child: ListView(
        controller: widget.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
        Text(s.activeFeaturedStory, style: context.text.titleMedium),
        const SizedBox(height: 8),
        EditorialCard(
          radius: 22,
          padding: const EdgeInsets.all(14),
          child: curated.featuredBook == null
              ? Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: p.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.autoFeaturedHint,
                        style: TextStyle(fontSize: 13, color: p.muted),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    BookCover.ofBook(curated.featuredBook!, width: 48, height: 70, elevated: false),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            curated.featuredBook!.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall,
                          ),
                          if (curated.featuredNote?.isNotEmpty == true) ...[
                            const SizedBox(height: 2),
                            Text(
                              curated.featuredNote!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: p.primary),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: s.resetToAuto,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => _clearFeatured(curated),
                    ),
                  ],
                ),
        ),

        if (curated.editorPicks.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(s.editorPicksTitle(curated.editorPicks.length), style: context.text.titleMedium),
          const SizedBox(height: 8),
          for (final b in curated.editorPicks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: EditorialCard(
                radius: 18,
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                child: Row(
                  children: [
                    BookCover.ofBook(b, width: 34, height: 50, elevated: false),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(
                            b.authorLabelFor(s.unknownAuthor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      color: p.muted,
                      tooltip: s.removeEditorPickTooltip,
                      onPressed: () => _toggleEditorPick(b, curated),
                    ),
                  ],
                ),
              ),
            ),
        ],

        const SizedBox(height: 20),
        Text(s.searchBooksToCurate, style: context.text.titleMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _queryCtrl,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.searchTitleOrAuthorHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onSubmitted: (_) => _search(),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: _searching ? null : _search,
              child: _searching
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(s.search),
            ),
          ],
        ),
        if (_searchError != null) ...[
          const SizedBox(height: 12),
          Text(_searchError!, style: TextStyle(color: context.colors.error)),
        ],
        const SizedBox(height: 14),
        for (final b in _results)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EditorialCard(
              radius: 20,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BookCover.ofBook(b, width: 46, height: 68, elevated: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.authorLabelFor(s.unknownAuthor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                backgroundColor: p.primarySoft,
                                foregroundColor: p.primary,
                              ),
                              onPressed: () => _setFeatured(b, curated),
                              child: Text(s.featuredStory, style: const TextStyle(fontSize: 11.5)),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () => _toggleEditorPick(b, curated),
                              child: Text(
                                curated.editorPicks.any((e) => e.workId == b.workId)
                                    ? s.removeEditorBtn
                                    : s.addEditorBtn,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ],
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
    );
  }
}

// =============================================================================
// 3. PUSAT MODERASI ULASAN KOMUNITAS
// =============================================================================

class _ReviewsModerationTab extends ConsumerStatefulWidget {
  const _ReviewsModerationTab({required this.scrollController});
  final ScrollController scrollController;

  @override
  ConsumerState<_ReviewsModerationTab> createState() => _ReviewsModerationTabState();
}

class _ReviewsModerationTabState extends ConsumerState<_ReviewsModerationTab> {
  bool _lowOnly = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final lang = ref.watch(languageProvider);
    final reviewsAsync = ref.watch(allReviewsProvider);

    return AsyncValueWidget(
      value: reviewsAsync,
      onRetry: () => ref.invalidate(allReviewsProvider),
      data: (list) {
        final filtered = _lowOnly ? list.where((r) => r.rating <= 2).toList() : list;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(s.allReviewsFilter(list.length)),
                    selected: !_lowOnly,
                    selectedColor: p.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: !_lowOnly ? p.onPrimary : p.ink,
                    ),
                    onSelected: (_) => setState(() => _lowOnly = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(s.lowRatingFilter),
                    selected: _lowOnly,
                    selectedColor: p.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _lowOnly ? p.onPrimary : p.ink,
                    ),
                    onSelected: (_) => setState(() => _lowOnly = true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refreshAdminData(ref),
                child: filtered.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 60),
                          EmptyState(
                            icon: Icons.rate_review_outlined,
                            title: s.noReviewsYet,
                            message: s.noMatchingReviews,
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: widget.scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final r = filtered[i];
                          return _AdminReviewCard(
                            review: r,
                            timeAgoText: r.createdAt?.timeAgoFor(lang) ?? s.justNow,
                            onDelete: () async {
                              final res = await ref
                                  .read(firestoreServiceProvider)
                                  .deleteReview(r.id);
                              if (!context.mounted) return;
                              res.when(
                                success: (_) => context.showSnack(s.reviewDeleted),
                                failure: (m) => context.showSnack(m, error: true),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AdminReviewCard extends ConsumerWidget {
  const _AdminReviewCard({
    required this.review,
    required this.timeAgoText,
    required this.onDelete,
  });

  final Review review;
  final String timeAgoText;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final resolved = (review.bookTitle == null || review.bookCoverId == null)
        ? ref.watch(workBookProvider(review.bookId)).value
        : null;
    final book = resolved ??
        Book(
          workId: review.bookId,
          title: review.bookTitle ?? (s.en ? 'Book (${review.bookId})' : 'Buku (${review.bookId})'),
          authors: review.bookAuthors,
          coverId: review.bookCoverId,
        );

    return EditorialCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      onTap: () => _openBookDetail(context, book, scrollToReviews: true),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover.ofBook(book, width: 42, height: 62, elevated: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(review.authorName, style: context.text.titleSmall),
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    RatingStars(rating: review.rating.toDouble(), size: 15),
                    const SizedBox(width: 8),
                    Text(
                      timeAgoText,
                      style: TextStyle(fontSize: 11.5, color: p.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(review.text, style: context.text.bodyMedium),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: context.colors.error),
            tooltip: s.deleteReviewTooltip,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. PENCARIAN PENGGUNA & PENANGGUHAN AKUN (SUSPEND)
// =============================================================================

class _UsersTab extends ConsumerStatefulWidget {
  const _UsersTab({required this.scrollController});
  final ScrollController scrollController;

  @override
  ConsumerState<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<_UsersTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final usersAsync = ref.watch(allUsersProvider);
    final me = ref.watch(appUserProvider).value;
    final todayKey = dateKeyOf(DateTime.now());

    return AsyncValueWidget(
      value: usersAsync,
      onRetry: () => ref.invalidate(allUsersProvider),
      data: (list) {
        final q = _query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? list
            : list
                .where((u) =>
                    u.displayName.toLowerCase().contains(q) || u.email.toLowerCase().contains(q))
                .toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: s.searchUserHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refreshAdminData(ref),
                child: filtered.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 60),
                          EmptyState(
                            icon: Icons.person_search_outlined,
                            title: s.userNotFound,
                            message: s.tryAnotherUserKeyword,
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: widget.scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final u = filtered[i];
                          final isMe = u.uid == me?.uid;
                          final minsToday = (u.readingDate == todayKey && u.readingSecondsToday > 0)
                              ? (u.readingSecondsToday < 60 ? 1 : u.readingSecondsToday ~/ 60)
                              : 0;
                          final shelfCount = u.favoriteCount > u.favoriteSummaries.length
                              ? u.favoriteCount
                              : u.favoriteSummaries.length;

                        return EditorialCard(
                          radius: 22,
                          borderColor:
                              u.isSuspended ? context.colors.error.withValues(alpha: 0.4) : null,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: u.isSuspended
                                      ? context.colors.error.withValues(alpha: 0.12)
                                      : (u.isAdmin ? p.primarySoft : p.paperDeep),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    u.displayName.initials,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: u.isSuspended
                                          ? context.colors.error
                                          : (u.isAdmin ? p.primary : p.ink),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            u.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.text.titleSmall,
                                          ),
                                        ),
                                        if (u.isSuspended) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: context.colors.error.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              s.suspendedBadge,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: context.colors.error,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      u.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 12, color: p.muted),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.userActivityLine(minsToday, shelfCount),
                                      style: TextStyle(fontSize: 11, color: p.muted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isMe || u.isAdmin)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: p.primarySoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    isMe ? s.youBadge : s.roleAdmin,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.primary,
                                    ),
                                  ),
                                )
                              else
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    foregroundColor:
                                        u.isSuspended ? p.primary : context.colors.error,
                                    side: BorderSide(
                                      color: u.isSuspended
                                          ? p.primary
                                          : context.colors.error.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final next = !u.isSuspended;
                                    final res = await ref
                                        .read(firestoreServiceProvider)
                                        .setSuspended(u.uid, next);
                                    if (!context.mounted) return;
                                    res.when(
                                      success: (_) => context.showSnack(
                                        s.userSuspendedSnack(u.displayName, next),
                                      ),
                                      failure: (m) => context.showSnack(m, error: true),
                                    );
                                  },
                                  child: Text(
                                    u.isSuspended ? s.activateBtn : s.suspendBtn,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}
