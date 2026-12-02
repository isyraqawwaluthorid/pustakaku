import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/extensions.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../widgets/empty_state.dart';

/// Membaca buku domain publik lewat pembaca Internet Archive, sekaligus:
/// - menyalakan stopwatch membaca harian hanya selama layar ini aktif (reset tiap hari),
/// - melacak halaman & persentase scroll terakhir secara real-time untuk buku gratis.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.title,
    required this.url,
    this.book,
    this.initialPage,
  });

  final String title;
  final Uri url;
  final Book? book;
  final int? initialPage;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> with WidgetsBindingObserver {
  late final WebViewController _web;
  late final ReadingTrackerNotifier _tracker;
  late final Future<void> Function({
    required Book book,
    required int currentPage,
    int? totalPages,
    required double progressPercent,
  }) _saveProgressFn;
  Timer? _pollTimer;

  int _loadProgress = 0;
  bool _failed = false;

  int _currentPage = 1;
  int? _totalPages;
  double _progressPercent = 0.0;
  bool _hasRecordedActivity = false;
  DateTime _lastSaveAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _seekGraceUntil;

  bool get _trackBookActivity =>
      widget.book != null && widget.book!.ebookAccess == EbookAccess.public;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tracker = ref.read(readingTrackerProvider.notifier);
    _saveProgressFn = ref.read(saveFreeBookProgressProvider);

    final startPage = widget.initialPage;
    if (startPage != null && startPage > 1) {
      _currentPage = startPage;
      _seekGraceUntil = DateTime.now().add(const Duration(seconds: 5));
    }
    _totalPages = widget.book?.pages;

    final existing = widget.book == null
        ? null
        : ref.read(freeBookProgressProvider(widget.book!.workId));
    if (existing != null) {
      _currentPage = startPage ?? existing.currentPage;
      _totalPages = existing.totalPages ?? widget.book?.pages;
      _progressPercent = existing.normalizedProgress;
    } else if (_totalPages != null && _totalPages! > 0 && _currentPage > 1) {
      _progressPercent = (_currentPage / _totalPages!).clamp(0.0, 1.0);
    }

    // Jika buku gratis ini sudah pernah dibaca, arahkan ke halaman terakhir.
    final initialUri =
        (startPage != null && startPage > 1 && widget.url.host.contains('archive.org'))
            ? widget.url.replace(fragment: 'page/n${(startPage - 1).clamp(0, 99999)}/mode/1up')
            : widget.url;

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _loadProgress = p);
        },
        onPageStarted: (_) {
          if (mounted) setState(() => _failed = false);
        },
        onPageFinished: (_) async {
          await _injectActivityListeners();
          await _pollReaderActivity(forceSave: true);
        },
        onUrlChange: (_) => unawaited(_pollReaderActivity()),
        onWebResourceError: (e) {
          if ((e.isForMainFrame ?? false) && mounted) {
            setState(() => _failed = true);
          }
        },
      ))
      ..loadRequest(initialUri);

    // Mulai stopwatch harian setelah frame awal selesai dibangun agar aman di Riverpod.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tracker.startSession(sourceLabel: widget.title);
    });

    // Pantau halaman & scroll secara berkala selama pembaca terbuka.
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => unawaited(_pollReaderActivity()),
    );
  }

  Future<void> _injectActivityListeners() async {
    if (!_trackBookActivity || _failed) return;
    try {
      await _web.runJavaScript(r'''
        (function() {
          if (window.__pustakakuHooked) return;
          window.__pustakakuHooked = true;
          window.__pustakakuActive = false;
          window.__pustakakuScrolled = false;
          var mark = function() {
            window.__pustakakuActive = true;
            window.__pustakakuScrolled = true;
          };
          window.addEventListener('scroll', mark, { passive: true, capture: true });
          window.addEventListener('touchmove', mark, { passive: true, capture: true });
          window.addEventListener('hashchange', mark, { passive: true });
        })();
      ''');
    } catch (_) {}
  }

  Future<void> _pollReaderActivity({bool forceSave = false}) async {
    if (!mounted || _failed || !_trackBookActivity) return;
    try {
      final raw = await _web.runJavaScriptReturningResult(r'''
        (function() {
          var page = 0;
          var total = 0;
          try {
            if (window.br && typeof window.br.currentIndex === 'function') {
              page = (window.br.currentIndex() || 0) + 1;
              if (typeof window.br.getNumLeafs === 'function') {
                total = window.br.getNumLeafs() || 0;
              }
            }
          } catch (_) {}

          var txt = (document.body && document.body.innerText) ? document.body.innerText : '';
          var mRatio = txt.match(/\((\d+)\s*\/\s*(\d+)\)/);
          if (mRatio) {
            var p1 = parseInt(mRatio[1], 10);
            var t1 = parseInt(mRatio[2], 10);
            if (p1 > 0) page = p1;
            if (t1 > 0) total = t1;
          }
          if (page <= 0) {
            var mHref = (window.location.href || '').match(/(?:#|\/)page\/n?(\d+)/i);
            if (mHref) page = parseInt(mHref[1], 10) + 1;
          }

          var scrollRatio = 0;
          try {
            var els = Array.prototype.slice.call(
              document.querySelectorAll('.BRcontainer, #BookReader, .BRonepageview, .BRtwopageview, main')
            );
            els.push(document.documentElement);
            els.push(document.body);
            var bestRange = 0;
            var bestTop = 0;
            for (var i = 0; i < els.length; i++) {
              var el = els[i];
              if (!el) continue;
              var range = (el.scrollHeight || 0) - (el.clientHeight || 0);
              if (range > bestRange) {
                bestRange = range;
                bestTop = el.scrollTop || 0;
              }
            }
            if (bestRange > 30) {
              scrollRatio = Math.max(0, Math.min(1, bestTop / bestRange));
            }
          } catch (_) {}

          return JSON.stringify({
            page: page,
            total: total,
            scroll: Math.round(scrollRatio * 1000) / 1000,
            scrolled: !!window.__pustakakuScrolled
          });
        })();
      ''');

      var jsonStr = raw.toString().trim();
      if (jsonStr.startsWith('"') && jsonStr.endsWith('"')) {
        jsonStr = jsonDecode(jsonStr) as String;
      }
      final data = jsonDecode(jsonStr);
      if (data is! Map<String, dynamic>) return;

      final detectedPage = (data['page'] as num?)?.toInt() ?? 0;
      final detectedTotal = (data['total'] as num?)?.toInt() ?? 0;
      final scrollRatio = ((data['scroll'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
      final userScrolled = data['scrolled'] == true;

      // Jangan timpa halaman lanjut baca selama Archive.org masih memuat posisi awal.
      final inGrace = _seekGraceUntil != null && DateTime.now().isBefore(_seekGraceUntil!);
      if (inGrace && detectedPage > 0 && detectedPage < _currentPage) {
        return;
      }
      if (detectedPage >= _currentPage) {
        _seekGraceUntil = null;
      }

      final nextTotal = detectedTotal > 0 ? detectedTotal : _totalPages;
      final nextPage = detectedPage > 0 ? detectedPage : _currentPage;

      double nextPercent = _progressPercent;
      if (nextTotal != null && nextTotal > 0) {
        final pageRatio = (nextPage / nextTotal).clamp(0.0, 1.0);
        // Jika pengguna mulai menggulir halaman 1 sebelum nomor halaman berpindah,
        // pastikan progres minimal mencerminkan aktivitas membaca (> 0%).
        if (nextPage <= 1 && (userScrolled || scrollRatio > 0.03)) {
          nextPercent = math.max(pageRatio, math.min(scrollRatio, 0.05)).clamp(0.01, 1.0);
        } else {
          // Gabungkan interpolasi halus antar-halaman jika pengguna aktif scroll.
          nextPercent = pageRatio;
          if (userScrolled && scrollRatio > 0.02 && (scrollRatio - pageRatio).abs() <= 0.12) {
            nextPercent = math.max(pageRatio, scrollRatio).clamp(0.0, 1.0);
          }
        }
      } else if (scrollRatio > 0) {
        nextPercent = scrollRatio;
      } else if (userScrolled && nextPercent == 0) {
        nextPercent = 0.01;
      }

      final changed = nextPage != _currentPage ||
          nextTotal != _totalPages ||
          (nextPercent - _progressPercent).abs() >= 0.004 ||
          userScrolled != _hasRecordedActivity;

      if (mounted && changed) {
        setState(() {
          _currentPage = nextPage;
          _totalPages = nextTotal;
          _progressPercent = nextPercent;
          if (userScrolled || nextPage > 1) _hasRecordedActivity = true;
        });
      }

      final now = DateTime.now();
      if ((changed || forceSave) && now.difference(_lastSaveAt) >= const Duration(seconds: 2)) {
        await _persistBookProgress();
      }
    } catch (_) {
      // Abaikan sementara saat halaman web belum selesai inisialisasi.
    }
  }

  Future<void> _persistBookProgress() async {
    if (!_trackBookActivity) return;
    _lastSaveAt = DateTime.now();
    await _saveProgressFn(
      book: widget.book!,
      currentPage: _currentPage,
      totalPages: _totalPages,
      progressPercent: _progressPercent,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tracker.startSession(sourceLabel: widget.title);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      unawaited(_tracker.stopSession(force: true));
      unawaited(_persistBookProgress());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    final tracker = _tracker;
    final saveFn = _saveProgressFn;
    final book = widget.book;
    final page = _currentPage;
    final total = _totalPages;
    final pct = _progressPercent;
    final shouldSave = _trackBookActivity;
    Future.microtask(() {
      unawaited(tracker.stopSession(force: true));
      if (shouldSave && book != null) {
        unawaited(saveFn(
          book: book,
          currentPage: page,
          totalPages: total,
          progressPercent: pct,
        ));
      }
    });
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
    final pct = (_progressPercent * 100).round().clamp(0, 100);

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
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleLarge,
              ),
              if (_trackBookActivity)
                Text(
                  s.lastReadPageSummary(_currentPage, _totalPages, pct),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.muted),
                ),
            ],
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
          bottom: _loadProgress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _loadProgress / 100, minHeight: 3),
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
