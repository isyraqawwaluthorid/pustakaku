import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/announcement.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../services/recommendation_engine.dart';
import '../widgets/announcement_banner_card.dart';
import '../widgets/book_card.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/editorial_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/featured_story_card.dart';
import '../widgets/pustakaku_logo.dart';
import '../widgets/skeleton.dart';
import '../widgets/todays_goal_card.dart';
import 'announcements_screen.dart';
import 'book_detail_screen.dart';
import 'category_books_screen.dart';
import 'main_shell.dart';

/// Semua kategori koleksi buku yang bisa digeser horizontal di beranda.
const _collectionCategories = <BookCategory>[
  (
    label: 'Gratis',
    query: 'ebook_access:public',
    icon: Icons.menu_book_rounded,
    tint: Color(0xFFE1F6F3),
    iconColor: Color(0xFF0F766E),
  ),
  (
    label: 'Fiksi',
    query: 'subject:fiction',
    icon: Icons.eco_rounded,
    tint: Color(0xFFE8F6EA),
    iconColor: Color(0xFF15803D),
  ),
  (
    label: 'Klasik',
    query: 'subject:classics',
    icon: Icons.workspace_premium_rounded,
    tint: Color(0xFFFDF2DF),
    iconColor: Color(0xFFB36818),
  ),
  (
    label: 'Bisnis',
    query: 'subject:business',
    icon: Icons.lightbulb_outline_rounded,
    tint: Color(0xFFE6F1FA),
    iconColor: Color(0xFF1D4ED8),
  ),
  (
    label: 'Psikologi',
    query: 'subject:psychology',
    icon: Icons.psychology_outlined,
    tint: Color(0xFFE0F2FE),
    iconColor: Color(0xFF0284C7),
  ),
  (
    label: 'Sejarah',
    query: 'subject:history',
    icon: Icons.account_balance_outlined,
    tint: Color(0xFFF3EFE4),
    iconColor: Color(0xFF7C5A25),
  ),
  (
    label: 'Sains',
    query: 'subject:science',
    icon: Icons.science_outlined,
    tint: Color(0xFFECFDF5),
    iconColor: Color(0xFF047857),
  ),
  (
    label: 'Fantasi',
    query: 'subject:fantasy',
    icon: Icons.auto_fix_high_rounded,
    tint: Color(0xFFEAF3FA),
    iconColor: Color(0xFF2563EB),
  ),
  (
    label: 'Romansa',
    query: 'subject:romance',
    icon: Icons.favorite_outline_rounded,
    tint: Color(0xFFFCE7F3),
    iconColor: Color(0xFFBE185D),
  ),
];

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  final _searchFocus = FocusNode();
  final _scroll = ScrollController();
  final _homeScroll = ScrollController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 400) {
        ref.read(bookSearchProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    _homeScroll.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    for (final c in [_homeScroll, _scroll]) {
      if (c.hasClients) {
        c.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  void _open(Book book, {String heroTag = 'cover'}) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookDetailScreen(book: book, heroTag: '$heroTag-${book.workId}'),
        ),
      );

  void _openCategory(BookCategory category) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CategoryBooksScreen(
            category: category,
            allCategories: _collectionCategories,
          ),
        ),
      );

  void _openAnnouncements(bool isAdmin) {
    if (isAdmin) {
      // Tab Pengumuman admin ada di index 2
      ref.read(shellTabProvider.notifier).setTab(2);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
      );
    }
  }

  void _toggleSearch() {
    if (_showSearch) {
      _clear();
      setState(() => _showSearch = false);
      _searchFocus.unfocus();
    } else {
      setState(() => _showSearch = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  void _clear() {
    _controller.clear();
    ref.read(bookSearchProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tabScrollTopProvider, (_, next) {
      if (next.tabId == 'home') _scrollToTop();
    });

    final p = context.palette;
    final s = context.s;
    final search = ref.watch(bookSearchProvider);
    final user = ref.watch(appUserProvider).value;
    final isAdmin = ref.watch(isAdminProvider);
    final announcementsCount = ref.watch(announcementsProvider).value?.length ?? 0;
    final reading = ref.watch(readingTrackerProvider);

    // User: 0 Beranda, 1 Rak Saya, 2 Pustaka AI, 3 Profil
    // Admin: 0 Beranda, 1 Rak Saya, 2 Pengumuman, 3 Admin, 4 Profil
    final profileTabIndex = isAdmin ? 4 : 3;
    final searchVisible = _showSearch || search is! SearchIdle;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- Header ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: PustakakuWordmark(iconSize: 28, fontSize: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!isAdmin) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: p.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_fire_department_rounded, size: 16, color: p.accent),
                              const SizedBox(width: 4),
                              Text(
                                '${reading.streakDays}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.onAccentSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                      ],
                      _HeaderActionButton(
                        tooltip: _showSearch ? s.closeSearchTooltip : s.searchBooksTooltip,
                        icon: _showSearch ? Icons.close_rounded : Icons.search_rounded,
                        active: searchVisible,
                        onTap: _toggleSearch,
                      ),
                      const SizedBox(width: 7),
                      _HeaderActionButton(
                        tooltip: s.announcementsTitle,
                        icon: Icons.notifications_none_rounded,
                        showDot: announcementsCount > 0,
                        onTap: () => _openAnnouncements(isAdmin),
                      ),
                      const SizedBox(width: 7),
                      InkWell(
                        onTap: () => ref.read(shellTabProvider.notifier).setTab(profileTabIndex),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.lineStrong),
                          ),
                          child: Center(
                            child: user == null
                                ? Icon(Icons.person_outline_rounded, size: 20, color: p.primary)
                                : Text(
                                    user.displayName.initials,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.primary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: searchVisible
                        ? Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: p.cardShadow,
                              ),
                              child: TextField(
                                controller: _controller,
                                focusNode: _searchFocus,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: s.searchHint,
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(28),
                                    borderSide: BorderSide(color: p.line),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(28),
                                    borderSide: BorderSide(color: p.line),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(28),
                                    borderSide: BorderSide(color: p.primary, width: 1.5),
                                  ),
                                  suffixIcon: search is SearchIdle && _controller.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: s.clearSearchTooltip,
                                          icon: const Icon(Icons.close_rounded),
                                          onPressed: _clear,
                                        ),
                                ),
                                onChanged: ref.read(bookSearchProvider.notifier).onQueryChanged,
                                onSubmitted: ref.read(bookSearchProvider.notifier).search,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ---------- Konten Utama ----------
            Expanded(
              child: switch (search) {
                SearchIdle() => _TrendingHome(
                    scrollController: _homeScroll,
                    isAdmin: isAdmin,
                    onOpen: _open,
                    onOpenCategory: _openCategory,
                    onOpenAnnouncements: () => _openAnnouncements(isAdmin),
                  ),
                SearchLoading() => const HomeSkeleton(),
                SearchError(:final query, :final message) => EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: s.searchFailed,
                    message: message,
                    action: FilledButton.tonal(
                      onPressed: () => ref.read(bookSearchProvider.notifier).search(query),
                      child: Text(s.retry),
                    ),
                  ),
                SearchLoaded(books: []) => EmptyState(
                    icon: Icons.search_off_rounded,
                    title: s.noResults,
                    message: s.tryAnotherKeyword,
                  ),
                SearchLoaded(:final books, :final totalFound, :final isLoadingMore, :final query) =>
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 14.0;
                      final tileWidth = (constraints.maxWidth - 40 - gap) / 2;
                      final mainExtent = tileWidth * 1.18 + 114;

                      return CustomScrollView(
                        controller: _scroll,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                            sliver: SliverToBoxAdapter(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.resultsFor(totalFound, query),
                                      style: context.text.labelLarge?.copyWith(color: p.muted),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      _clear();
                                      setState(() => _showSearch = false);
                                    },
                                    child: Text(s.back),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: gap,
                                mainAxisSpacing: gap,
                                mainAxisExtent: mainExtent,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, i) => BookGridCard(
                                  book: books[i],
                                  onTap: () => _open(books[i]),
                                ),
                                childCount: books.length,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: isLoadingMore
                                ? const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(child: CircularProgressIndicator()),
                                  )
                                : const SizedBox(height: 24),
                          ),
                        ],
                      );
                    },
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.showDot = false,
    this.active = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: active ? p.primarySoft : p.card,
            shape: BoxShape.circle,
            border: Border.all(color: active ? p.primary : p.line),
            boxShadow: p.cardShadow,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 20, color: active ? p.primary : p.ink),
              if (showDot)
                Positioned(
                  top: 7,
                  right: 8,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: p.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.card, width: 1.2),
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

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final BookCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    return SizedBox(
      width: 92,
      child: EditorialCard(
        radius: 22,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: category.tint,
                shape: BoxShape.circle,
                border: Border.all(color: p.line),
              ),
              child: Icon(category.icon, size: 19, color: category.iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              s.categoryLabel(category.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carousel hero: jika ada pengumuman yang disematkan, bisa di-slide ke Cerita Pilihan
/// lengkap dengan indikator titik di bawahnya; jika tidak, tampil Cerita Pilihan saja.
class _HeroBannerCarousel extends StatefulWidget {
  const _HeroBannerCarousel({
    required this.pinnedAnnouncements,
    required this.featuredBook,
    required this.curatorNote,
    required this.onOpenBook,
    required this.onOpenAnnouncements,
  });

  final List<Announcement> pinnedAnnouncements;
  final Book featuredBook;
  final String? curatorNote;
  final VoidCallback onOpenBook;
  final VoidCallback onOpenAnnouncements;

  @override
  State<_HeroBannerCarousel> createState() => _HeroBannerCarouselState();
}

class _HeroBannerCarouselState extends State<_HeroBannerCarousel> {
  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pinned = widget.pinnedAnnouncements;

    if (pinned.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        child: FeaturedStoryCard(
          book: widget.featuredBook,
          curatorNote: widget.curatorNote,
          onTap: widget.onOpenBook,
        ),
      );
    }

    final slides = <Widget>[
      for (final a in pinned)
        AnnouncementBannerCard(
          announcement: a,
          onTap: widget.onOpenAnnouncements,
        ),
      FeaturedStoryCard(
        book: widget.featuredBook,
        curatorNote: widget.curatorNote,
        onTap: widget.onOpenBook,
      ),
    ];

    final activePage = _currentPage.clamp(0, slides.length - 1);

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      child: Column(
        children: [
          SizedBox(
            height: 196,
            child: PageView.builder(
              controller: _pageController,
              itemCount: slides.length,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: slides[i],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                  width: i == activePage ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == activePage ? p.primary : p.lineStrong,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendingHome extends ConsumerWidget {
  const _TrendingHome({
    required this.scrollController,
    required this.isAdmin,
    required this.onOpen,
    required this.onOpenCategory,
    required this.onOpenAnnouncements,
  });

  final ScrollController scrollController;
  final bool isAdmin;
  final void Function(Book book, {String heroTag}) onOpen;
  final void Function(BookCategory category) onOpenCategory;
  final VoidCallback onOpenAnnouncements;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = context.s;
    final trending = ref.watch(trendingBooksProvider);
    final favorites = ref.watch(favoritesProvider).value ?? const [];
    final dailyGoal = ref.watch(dailyGoalMinutesProvider);
    final reading = ref.watch(readingTrackerProvider);
    final curatedHome = ref.watch(curatedHomeProvider).value;
    final pinnedAnnouncements = ref.watch(pinnedAnnouncementsProvider);
    final latestFreeProgress = ref.watch(latestFreeBookProgressProvider);

    return trending.when(
      loading: () => const HomeSkeleton(),
      error: (e, _) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: s.loadBooksFailed,
        message: '$e',
        action: FilledButton.tonal(
          onPressed: () => ref.invalidate(trendingBooksProvider),
          child: Text(s.retry),
        ),
      ),
      data: (books) {
        if (books.isEmpty) {
          return EmptyState(
            icon: Icons.menu_book_outlined,
            title: s.noBooksYet,
            message: s.pullToRefresh,
          );
        }

        final heroBook = curatedHome?.featuredBook ??
            RecommendationEngine.pickFeaturedStory(books, favorites).book;
        final curatorNote = curatedHome?.featuredBook != null ? curatedHome?.featuredNote : null;

        // Lanjutkan Membaca hanya menampilkan buku gratis yang bisa diakses langsung.
        final freeCandidates = [
          for (final b in favorites)
            if (b.ebookAccess == EbookAccess.public) b,
          for (final b in books)
            if (b.ebookAccess == EbookAccess.public && b.workId != heroBook.workId) b,
        ];
        final Book? continueBook = latestFreeProgress != null
            ? freeCandidates.firstWhere(
                (b) => b.workId == latestFreeProgress.workId,
                orElse: latestFreeProgress.toBook,
              )
            : (freeCandidates.isNotEmpty ? freeCandidates.first : null);
        final continuePercent =
            latestFreeProgress?.normalizedProgress ?? 0.0;
        final continueSubtitle = latestFreeProgress != null
            ? s.lastReadPageSummary(
                latestFreeProgress.currentPage,
                latestFreeProgress.totalPages,
                latestFreeProgress.percentInt,
              )
            : s.notStartedReading;

        // Pilihan Editor dari admin didahulukan di Pilihan untukmu, sisanya dari tren.
        final editorPicks = curatedHome?.editorPicks ?? const <Book>[];
        final editorIds = {for (final b in editorPicks) b.workId};
        final curated = <Book>[
          ...editorPicks,
          for (final b in books)
            if (b.workId != heroBook.workId && !editorIds.contains(b.workId)) b,
        ].take(8).toList();

        final excludeIds = {
          heroBook.workId,
          for (final b in curated) b.workId,
        };
        final recommended = RecommendationEngine.recommendBooks(
          books,
          favorites,
          excludeWorkIds: excludeIds,
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            const gap = 14.0;
            final tileWidth = (constraints.maxWidth - 40 - gap) / 2;
            final mainExtent = tileWidth * 1.18 + 114;

            return RefreshIndicator(
              onRefresh: () => ref.refresh(trendingBooksProvider.future),
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Carousel Pengumuman Banner + Cerita Pilihan (atau Cerita Pilihan saja)
                        _HeroBannerCarousel(
                          pinnedAnnouncements: pinnedAnnouncements,
                          featuredBook: heroBook,
                          curatorNote: curatorNote,
                          onOpenBook: () => onOpen(heroBook, heroTag: 'hero'),
                          onOpenAnnouncements: onOpenAnnouncements,
                        ),

                        // 2. Jelajahi Koleksi + tombol Selengkapnya menuju halaman koleksi
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                          child: SectionHeader(
                            s.exploreCollections,
                            trailing: TextButton(
                              onPressed: () => onOpenCategory(_collectionCategories.first),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.seeMore,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _collectionCategories.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 10),
                            itemBuilder: (_, i) => _CategoryTile(
                              category: _collectionCategories[i],
                              onTap: () => onOpenCategory(_collectionCategories[i]),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 3. Lanjutkan Membaca (buku gratis) + Target Hari Ini (disembunyikan untuk Admin)
                        if (continueBook != null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(20, 0, 20, isAdmin ? 22 : 12),
                            child: ContinueReadingCard(
                              book: continueBook,
                              progressPercent: continuePercent,
                              timeLeft: continueSubtitle,
                              onTap: () => onOpen(continueBook, heroTag: 'continue'),
                            ),
                          ),
                        if (!isAdmin)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                            child: TodaysGoalCard(
                              readSeconds: reading.secondsToday,
                              goalMinutes: dailyGoal,
                            ),
                          ),

                        // 4. Pilihan untukmu
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: SectionHeader(
                            s.curatedForYou,
                            trailing: TextButton(
                              onPressed: () => onOpenCategory(_collectionCategories[1]),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.seeAll,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 304,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: curated.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (_, i) => CoverTile(
                              book: curated[i],
                              heroPrefix: 'tile',
                              showBadge: true,
                              onTap: () => onOpen(curated[i], heroTag: 'tile'),
                            ),
                          ),
                        ),

                        // 5. Rekomendasi untukmu
                        if (recommended.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                            child: SectionHeader(s.recommendedForYou),
                          ),
                      ],
                    ),
                  ),

                  // 6. Grid 2 Kolom Rekomendasi untukmu
                  if (recommended.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: gap,
                          mainAxisSpacing: gap,
                          mainAxisExtent: mainExtent,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) {
                            final item = recommended[i];
                            return BookGridCard(
                              book: item.book,
                              heroPrefix: 'rec',
                              onTap: () => onOpen(item.book, heroTag: 'rec'),
                            );
                          },
                          childCount: recommended.length,
                        ),
                      ),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
