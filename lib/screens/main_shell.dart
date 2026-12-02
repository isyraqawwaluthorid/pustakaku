import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../providers/providers.dart';
import 'admin_screen.dart';
import 'ai_discussion_screen.dart';
import 'announcements_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Indeks tab aktif di [MainShell].
class ShellTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index;
}

final shellTabProvider = NotifierProvider<ShellTabNotifier, int>(ShellTabNotifier.new);

/// Sinyal double-tap pada tombol navigasi bawah agar halaman aktif kembali ke paling atas.
class TabScrollTopNotifier extends Notifier<({String tabId, int tick})> {
  @override
  ({String tabId, int tick}) build() => (tabId: '', tick: 0);

  void trigger(String tabId) => state = (tabId: tabId, tick: state.tick + 1);
}

final tabScrollTopProvider =
    NotifierProvider<TabScrollTopNotifier, ({String tabId, int tick})>(TabScrollTopNotifier.new);

/// Kerangka utama dengan bilah navigasi kapsul yang menyesuaikan role (User vs Admin)
/// serta mendukung double-tap tab bawah untuk scroll ke paling atas.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.uid});
  final String uid;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int? _lastTappedIndex;
  DateTime? _lastTappedAt;

  @override
  void initState() {
    super.initState();
    final notif = ref.read(notificationServiceProvider);
    notif.openedMessage.addListener(_onNotificationOpened);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onNotificationOpened());
  }

  @override
  void dispose() {
    ref.read(notificationServiceProvider).openedMessage.removeListener(_onNotificationOpened);
    super.dispose();
  }

  void _onNotificationOpened() {
    final message = ref.read(notificationServiceProvider).openedMessage.value;
    if (message != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
      );
    }
  }

  void _handleNavTap(int i, String tabId, int currentIndex) {
    final now = DateTime.now();
    final isDoubleTap = _lastTappedIndex == i &&
        _lastTappedAt != null &&
        now.difference(_lastTappedAt!) <= const Duration(milliseconds: 500);

    _lastTappedIndex = i;
    _lastTappedAt = now;

    if (i != currentIndex) {
      ref.read(shellTabProvider.notifier).setTab(i);
      if (isDoubleTap) {
        ref.read(tabScrollTopProvider.notifier).trigger(tabId);
      }
    } else if (isDoubleTap) {
      ref.read(tabScrollTopProvider.notifier).trigger(tabId);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(fcmRegistrationProvider(widget.uid));
    final appUser = ref.watch(appUserProvider).value;
    final favorites = ref.watch(favoritesProvider).value;
    if (appUser != null && favorites != null) {
      final syncedIds = [for (final b in appUser.favoriteSummaries) b.workId];
      final actualIds = [for (final b in favorites.take(30)) b.workId];
      final mismatch = appUser.favoriteCount != favorites.length ||
          syncedIds.length != actualIds.length ||
          Iterable<int>.generate(syncedIds.length).any((i) => syncedIds[i] != actualIds[i]);
      if (mismatch) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(firestoreServiceProvider).syncFavoriteSummaries(widget.uid, favorites);
        });
      }
    }
    final isAdmin = ref.watch(isAdminProvider);
    final rawIndex = ref.watch(shellTabProvider);
    final p = context.palette;
    final s = context.s;

    if (appUser != null && appUser.isSuspended && !isAdmin) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: context.colors.error.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.block_rounded, size: 40, color: context.colors.error),
                  ),
                  const SizedBox(height: 20),
                  Text(s.suspendedTitle, style: context.text.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    s.suspendedMessage(appUser.email),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, height: 1.45),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(s.signOutAccount),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final tabs = <({String id, Widget page, IconData icon, IconData activeIcon, String label})>[
      (
        id: 'home',
        page: const HomeScreen(),
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: s.navHome,
      ),
      (
        id: 'shelf',
        page: const FavoritesScreen(),
        icon: Icons.collections_bookmark_outlined,
        activeIcon: Icons.collections_bookmark_rounded,
        label: s.navShelf,
      ),
      if (isAdmin) ...[
        (
          id: 'announcements',
          page: const AnnouncementsScreen(),
          icon: Icons.campaign_outlined,
          activeIcon: Icons.campaign_rounded,
          label: s.navAnnouncements,
        ),
        (
          id: 'admin',
          page: const AdminScreen(),
          icon: Icons.admin_panel_settings_outlined,
          activeIcon: Icons.admin_panel_settings_rounded,
          label: s.navAdmin,
        ),
      ] else
        (
          id: 'ai',
          page: const AIDiscussionScreen(),
          icon: Icons.auto_awesome_outlined,
          activeIcon: Icons.auto_awesome_rounded,
          label: s.navAi,
        ),
      (
        id: 'profile',
        page: const ProfileScreen(),
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: s.navProfile,
      ),
    ];
    final index = rawIndex.clamp(0, tabs.length - 1);

    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: p.line),
              boxShadow: p.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: tabs[i].icon,
                        activeIcon: tabs[i].activeIcon,
                        label: tabs[i].label,
                        selected: i == index,
                        onTap: () => _handleNavTap(i, tabs[i].id, index),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.primary : p.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 8, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? p.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(selected ? activeIcon : icon, size: 20, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
