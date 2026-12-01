import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/extensions.dart';
import '../providers/providers.dart';
import '../widgets/empty_state.dart';

/// Membaca buku domain publik lewat pembaca Internet Archive, sekaligus
/// menghitung durasi membaca aktual secara real-time saat layar aktif.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.title, required this.url});

  final String title;
  final Uri url;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> with WidgetsBindingObserver {
  late final WebViewController _web;
  late final ReadingTrackerNotifier _tracker;
  int _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tracker = ref.read(readingTrackerProvider.notifier);

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: (_) => setState(() => _failed = false),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? false) setState(() => _failed = true);
        },
      ))
      ..loadRequest(widget.url);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tracker.startSession(sourceLabel: widget.title);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tracker.startSession(sourceLabel: widget.title);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      unawaited(_tracker.stopSession(force: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_tracker.stopSession());
    super.dispose();
  }

  Future<void> _openInBrowser() async {
    final ok = await launchUrl(widget.url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) context.showSnack(context.s.cannotOpenBrowser, error: true);
  }

  String _formatClock(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final reading = ref.watch(readingTrackerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _web.canGoBack()) {
          await _web.goBack();
        } else if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleLarge,
          ),
          actions: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: p.primary),
                    const SizedBox(width: 4),
                    Text(
                      _formatClock(reading.secondsToday),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: s.reloadTooltip,
              onPressed: _web.reload,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: s.openInBrowserTooltip,
              onPressed: _openInBrowser,
              icon: const Icon(Icons.open_in_new_rounded),
            ),
          ],
          bottom: _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _progress / 100, minHeight: 3),
                )
              : null,
        ),
        body: _failed
            ? EmptyState(
                icon: Icons.wifi_off_rounded,
                title: s.bookLoadFailed,
                message: s.checkConnection,
                action: FilledButton.tonal(
                  onPressed: _web.reload,
                  child: Text(s.retry),
                ),
              )
            : WebViewWidget(controller: _web),
      ),
    );
  }
}
