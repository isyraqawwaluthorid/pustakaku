import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../core/l10n.dart';
import '../providers/providers.dart';
import '../widgets/editorial_card.dart';
import 'main_shell.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _scroll = ScrollController();

  static const _goalPresets = <int>[10, 15, 20, 30, 45, 60];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _editDailyGoal(BuildContext context, WidgetRef ref, int currentGoal) async {
    final s = context.s;
    var selected = currentGoal.clamp(5, 120);
    final saved = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        final sheetS = ctx.s;
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, MediaQuery.viewInsetsOf(ctx).bottom + 24),
          child: StatefulBuilder(
            builder: (ctx, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(sheetS.setDailyGoalTitle, style: ctx.text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  sheetS.setDailyGoalSub,
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      sheetS.minutesPerDay(selected),
                      style: ctx.text.titleLarge?.copyWith(color: p.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Slider(
                  value: selected.toDouble(),
                  min: 5,
                  max: 120,
                  divisions: 23,
                  label: sheetS.minutesShortValue(selected),
                  activeColor: p.primary,
                  onChanged: (v) => setState(() => selected = (v / 5).round() * 5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final preset in _goalPresets)
                      ChoiceChip(
                        label: Text(sheetS.minutesShortValue(preset)),
                        selected: selected == preset,
                        selectedColor: p.primary,
                        labelStyle: TextStyle(
                          color: selected == preset ? p.onPrimary : p.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => selected = preset),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: Text(sheetS.saveGoalBtn),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (saved == null || saved == currentGoal) return;
    final res = await ref.read(dailyGoalOverrideProvider.notifier).updateGoal(saved);
    if (!context.mounted) return;
    res.when(
      success: (_) => context.showSnack(s.goalUpdatedSnack(saved)),
      failure: (m) => context.showSnack(m, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tabScrollTopProvider, (_, next) {
      if (next.tabId == 'profile' && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final p = context.palette;
    final s = context.s;
    final lang = ref.watch(languageProvider);
    final me = ref.watch(appUserProvider).value;
    final isAdmin = ref.watch(isAdminProvider);
    final favCount = ref.watch(favoritesProvider).value?.length ?? 0;
    final dailyGoal = ref.watch(dailyGoalMinutesProvider);
    final reading = ref.watch(readingTrackerProvider);
    final notif = ref.read(notificationServiceProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.profileTitle)),
      body: me == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                EditorialCard(
                  radius: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [p.primary, p.primaryDeep],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: p.primary.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            me.displayName.initials,
                            style: context.text.headlineSmall?.copyWith(color: p.onPrimary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(me.displayName, style: context.text.titleLarge),
                      const SizedBox(height: 2),
                      Text(me.email, style: TextStyle(color: p.muted, fontSize: 13.5)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: me.isAdmin ? p.primarySoft : p.plumSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              me.isAdmin ? Icons.shield_rounded : Icons.person_rounded,
                              size: 16,
                              color: me.isAdmin ? p.primary : p.plum,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              me.isAdmin ? s.roleAdmin : s.roleUser,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: me.isAdmin ? p.primary : p.plum,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Divider(color: p.line),
                      const SizedBox(height: 16),
                      if (isAdmin)
                        _ProfileStat(
                          value: '$favCount',
                          label: s.booksOnShelfStat,
                          icon: Icons.bookmark_rounded,
                          color: p.primary,
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: _ProfileStat(
                                value: '$favCount',
                                label: s.favoriteBooksStat,
                                icon: Icons.bookmark_rounded,
                                color: p.primary,
                              ),
                            ),
                            Container(width: 1, height: 38, color: p.line),
                            Expanded(
                              child: _ProfileStat(
                                value: s.streakDaysText(reading.streakDays),
                                label: s.readingStreakStat,
                                icon: Icons.local_fire_department_rounded,
                                color: p.accent,
                              ),
                            ),
                            Container(width: 1, height: 38, color: p.line),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _editDailyGoal(context, ref, dailyGoal),
                                child: _ProfileStat(
                                  value: s.minutesShortValue(dailyGoal),
                                  label: s.dailyGoalStat,
                                  icon: Icons.track_changes_rounded,
                                  color: p.plum,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (!isAdmin) ...[
                  const SizedBox(height: 18),
                  Text(s.readingPreferences, style: context.text.titleMedium),
                  const SizedBox(height: 10),
                  EditorialCard(
                    radius: 22,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: _TileIcon(
                        icon: Icons.track_changes_rounded,
                        bg: p.primarySoft,
                        fg: p.primary,
                      ),
                      title: Text(s.dailyReadingGoal),
                      trailing: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          backgroundColor: p.primarySoft,
                          foregroundColor: p.primary,
                        ),
                        onPressed: () => _editDailyGoal(context, ref, dailyGoal),
                        child: Text(s.edit, style: const TextStyle(fontSize: 13)),
                      ),
                      onTap: () => _editDailyGoal(context, ref, dailyGoal),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(s.appSettings, style: context.text.titleMedium),
                const SizedBox(height: 10),
                EditorialCard(
                  radius: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      _TileIcon(
                        icon: Icons.translate_rounded,
                        bg: p.plumSoft,
                        fg: p.plum,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          s.languageLabel,
                          style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: p.paperDeep,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final option in AppLanguage.values)
                              GestureDetector(
                                onTap: option == lang
                                    ? null
                                    : () async {
                                        await ref
                                            .read(languageProvider.notifier)
                                            .setLanguage(option);
                                        if (context.mounted) {
                                          context.showSnack(
                                            AppStrings.forLang(option).languageChangedSnack(option),
                                          );
                                        }
                                      },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: option == lang ? p.primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Text(
                                    option.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: option == lang ? p.onPrimary : p.muted,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(s.accountInfo, style: context.text.titleMedium),
                const SizedBox(height: 10),
                EditorialCard(
                  radius: 22,
                  child: Column(
                    children: [
                      ListTile(
                        leading: _TileIcon(
                          icon: Icons.calendar_month_outlined,
                          bg: p.paperDeep,
                          fg: p.primary,
                        ),
                        title: Text(s.joinedLabel),
                        trailing: Text(
                          me.createdAt?.formattedFor(lang) ?? '-',
                          style: TextStyle(color: p.muted, fontSize: 13),
                        ),
                      ),
                      Divider(color: p.line, indent: 64),
                      ListTile(
                        leading: _TileIcon(icon: Icons.fingerprint, bg: p.paperDeep, fg: p.plum),
                        title: const Text('UID'),
                        subtitle: Text(me.uid, style: context.text.labelSmall?.copyWith(color: p.muted)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(s.notificationsSection, style: context.text.titleMedium),
                const SizedBox(height: 10),
                EditorialCard(
                  radius: 22,
                  child: Column(
                    children: [
                      ListTile(
                        leading: _TileIcon(
                          icon: Icons.notifications_active_outlined,
                          bg: p.accentSoft,
                          fg: p.onAccentSoft,
                        ),
                        title: Text(s.testLocalNotif),
                        subtitle: Text(s.testLocalNotifSub),
                        onTap: () async {
                          await notif.showTest();
                          if (context.mounted) context.showSnack(s.testNotifSent);
                        },
                      ),
                      Divider(color: p.line, indent: 64),
                      ListTile(
                        leading: _TileIcon(
                          icon: Icons.topic_outlined,
                          bg: p.primarySoft,
                          fg: p.primary,
                        ),
                        title: Text(s.subscribeTopic),
                        subtitle: Text(s.subscribeTopicSub),
                        trailing: Icon(Icons.check_circle_rounded, color: p.primary),
                        onTap: () async {
                          await notif.subscribeAnnouncements();
                          if (context.mounted) context.showSnack(s.subscribedSnack);
                        },
                      ),
                      Divider(color: p.line, indent: 64),
                      ListTile(
                        leading: _TileIcon(icon: Icons.key_outlined, bg: p.plumSoft, fg: p.plum),
                        title: Text(s.copyFcmToken),
                        onTap: () async {
                          final token = await notif.getToken();
                          if (!context.mounted) return;
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(s.fcmTokenTitle),
                              content: SelectableText(token ?? s.tokenUnavailable),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(s.close)),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    foregroundColor: context.colors.error,
                    side: BorderSide(color: context.colors.error.withValues(alpha: 0.4)),
                  ),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(s.signOutConfirm, textAlign: TextAlign.center),
                        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        actions: [
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 46),
                                  ),
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(s.cancel),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 46),
                                  ),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(s.signOutBtn),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await ref.read(authControllerProvider.notifier).signOut();
                    }
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(s.signOutBtn),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    s.footerAttribution,
                    style: context.text.labelSmall?.copyWith(color: p.muted),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 6),
        Text(value, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: p.muted),
        ),
      ],
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.icon, required this.bg, required this.fg});

  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 20, color: fg),
    );
  }
}
