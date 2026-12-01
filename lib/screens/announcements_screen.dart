import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/extensions.dart';
import '../models/app_user.dart';
import '../providers/providers.dart';
import '../widgets/async_value_widget.dart';
import '../widgets/editorial_card.dart';
import '../widgets/empty_state.dart';
import 'main_shell.dart';

/// Daftar pengumuman (realtime). Admin mempunyai tab tersendiri untuk menulis
/// pengumuman, memilih kategori, dan menyematkannya ke banner beranda.
class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tabScrollTopProvider, (_, next) {
      if (next.tabId == 'announcements' && _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final items = ref.watch(announcementsProvider);
    final me = ref.watch(appUserProvider).value;
    final isAdmin = ref.watch(isAdminProvider);
    final lang = ref.watch(languageProvider);
    final s = context.s;
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 74,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.announcementsTitle, style: context.text.headlineSmall),
            const SizedBox(height: 2),
            Text(
              s.announcementsSub(isAdmin),
              style: context.text.bodySmall?.copyWith(color: p.muted, fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          if (isAdmin && me != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: p.primarySoft,
                  foregroundColor: p.primary,
                ),
                onPressed: () => _compose(context, ref, me),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(s.createBtn, style: const TextStyle(fontSize: 13)),
              ),
            ),
        ],
      ),
      body: AsyncValueWidget(
        value: items,
        onRetry: () => ref.invalidate(announcementsProvider),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.campaign_outlined,
                title: s.noAnnouncementsTitle,
                message: s.noAnnouncementsMsg,
              )
            : ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final a = list[i];
                  return EditorialCard(
                    radius: 22,
                    borderColor: a.isPinned ? p.primary.withValues(alpha: 0.35) : null,
                    padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: a.isPinned ? p.primarySoft : p.paperDeep,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            a.isPinned ? Icons.push_pin_rounded : Icons.campaign_rounded,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: p.plumSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      s.announcementCategory(a.category),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.plum,
                                      ),
                                    ),
                                  ),
                                  if (a.isPinned)
                                    Container(
                                      padding:
                                          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: p.primarySoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        s.homeBannerChip,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(a.title, style: context.text.titleMedium),
                              const SizedBox(height: 5),
                              Text(a.body, style: context.text.bodyMedium),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(Icons.schedule_rounded, size: 13, color: p.muted),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '${a.authorName} · ${a.createdAt?.timeAgoFor(lang) ?? s.sendingStatus}',
                                      style: TextStyle(fontSize: 12, color: p.muted),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (isAdmin)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  a.isPinned
                                      ? Icons.push_pin_rounded
                                      : Icons.push_pin_outlined,
                                ),
                                color: a.isPinned ? p.primary : p.muted,
                                tooltip: a.isPinned ? s.unpinTooltip : s.pinTooltip,
                                onPressed: () async {
                                  final r = await ref
                                      .read(firestoreServiceProvider)
                                      .toggleAnnouncementPin(a.id, !a.isPinned);
                                  if (!context.mounted) return;
                                  r.when(
                                    success: (_) => context.showSnack(
                                      a.isPinned ? s.unpinnedSnack : s.pinnedSnack,
                                    ),
                                    failure: (m) => context.showSnack(m, error: true),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                color: p.muted,
                                tooltip: s.deleteAnnouncementTooltip,
                                onPressed: () async {
                                  final r = await ref
                                      .read(firestoreServiceProvider)
                                      .deleteAnnouncement(a.id);
                                  if (!context.mounted) return;
                                  r.when(
                                    success: (_) => context.showSnack(s.announcementDeleted),
                                    failure: (m) => context.showSnack(m, error: true),
                                  );
                                },
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _compose(BuildContext context, WidgetRef ref, AppUser me) async {
    final s = context.s;
    final title = TextEditingController();
    final body = TextEditingController();
    var isPinned = true;
    var category = 'Info';
    const categories = ['Info', 'Penting', 'Event'];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final p = ctx.palette;
          final cs = ctx.s;
          return AlertDialog(
            title: Text(cs.newAnnouncementTitle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final cat in categories)
                        ChoiceChip(
                          label: Text(cs.announcementCategory(cat)),
                          selected: category == cat,
                          selectedColor: p.primary,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: category == cat ? p.onPrimary : p.ink,
                          ),
                          onSelected: (_) => setState(() => category = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: title,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: cs.titleLabel),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: body,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: cs.bodyLabel),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: isPinned,
                    activeTrackColor: p.primary,
                    title: Text(
                      cs.showOnHomeBanner,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      cs.showOnHomeBannerSub,
                      style: TextStyle(fontSize: 11.5, color: p.muted),
                    ),
                    onChanged: (v) => setState(() => isPinned = v),
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(cs.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(cs.send),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    if (ok != true) return;
    if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
      if (context.mounted) context.showSnack(s.titleBodyRequired, error: true);
      return;
    }
    final r = await ref.read(firestoreServiceProvider).addAnnouncement(
          title: title.text,
          body: body.text,
          author: me,
          isPinned: isPinned,
          category: category,
        );
    if (!context.mounted) return;
    r.when(
      success: (_) => context.showSnack(s.announcementSent),
      failure: (m) => context.showSnack(m, error: true),
    );
  }
}
