import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';
import 'service_providers.dart';

/// Format tanggal YYYY-MM-DD untuk membandingkan hari membaca.
String dateKeyOf(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-'
    '${dt.month.toString().padLeft(2, '0')}-'
    '${dt.day.toString().padLeft(2, '0')}';

/// Menghitung ulang durasi & streak saat hari berganti.
({int secondsToday, int streakDays}) resolveDailyReading({
  required int storedSeconds,
  required String? storedDate,
  required int storedStreak,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final todayKey = dateKeyOf(today);
  final yesterdayKey = dateKeyOf(today.subtract(const Duration(days: 1)));

  if (storedDate == todayKey) {
    return (secondsToday: storedSeconds, streakDays: storedStreak);
  }
  if (storedDate == yesterdayKey) {
    return (secondsToday: 0, streakDays: storedStreak);
  }
  return (secondsToday: 0, streakDays: 0);
}

final class ReadingTrackerState {
  const ReadingTrackerState({
    this.secondsToday = 0,
    this.streakDays = 0,
    this.isTracking = false,
    this.activeLabel,
  });

  final int secondsToday;
  final int streakDays;
  final bool isTracking;
  final String? activeLabel;

  int get minutesToday => secondsToday ~/ 60;

  ReadingTrackerState copyWith({
    int? secondsToday,
    int? streakDays,
    bool? isTracking,
    String? activeLabel,
  }) =>
      ReadingTrackerState(
        secondsToday: secondsToday ?? this.secondsToday,
        streakDays: streakDays ?? this.streakDays,
        isTracking: isTracking ?? this.isTracking,
        activeLabel: activeLabel ?? this.activeLabel,
      );
}

/// Pelacak stopwatch membaca harian (hanya berjalan saat membaca buku di [ReaderScreen],
/// berhenti saat buku ditutup, reset setiap berganti hari, dan tersimpan ke Firestore).
class ReadingTrackerNotifier extends Notifier<ReadingTrackerState> {
  Timer? _timer;
  bool _initializedFromUser = false;
  String? _lastLoadedUid;
  DateTime? _sessionStart;
  int _sessionBaseSeconds = 0;
  String? _sessionDateKey;
  int _lastPersistedSeconds = -1;
  DateTime? _externalStart;

  @override
  ReadingTrackerState build() {
    ref.onDispose(() => _timer?.cancel());

    final user = ref.watch(appUserProvider).value;
    if (user == null) {
      _initializedFromUser = false;
      _lastLoadedUid = null;
      _timer?.cancel();
      _timer = null;
      _sessionStart = null;
      return const ReadingTrackerState();
    }

    if (!_initializedFromUser || _lastLoadedUid != user.uid) {
      _initializedFromUser = true;
      _lastLoadedUid = user.uid;
      final resolved = resolveDailyReading(
        storedSeconds: user.readingSecondsToday,
        storedDate: user.readingDate,
        storedStreak: user.streakDays,
      );
      _lastPersistedSeconds = resolved.secondsToday;
      return ReadingTrackerState(
        secondsToday: resolved.secondsToday,
        streakDays: resolved.streakDays,
      );
    }

    // Jika tidak sedang menghitung aktif, ikuti pembaruan dari Firestore.
    if (!state.isTracking) {
      final resolved = resolveDailyReading(
        storedSeconds: user.readingSecondsToday,
        storedDate: user.readingDate,
        storedStreak: user.streakDays,
      );
      if (resolved.secondsToday > state.secondsToday || resolved.streakDays != state.streakDays) {
        return state.copyWith(
          secondsToday: resolved.secondsToday,
          streakDays: resolved.streakDays,
        );
      }
    }

    return state;
  }

  /// Mulai stopwatch harian saat buku dibuka untuk dibaca (`ReaderScreen`).
  void startSession({String? sourceLabel}) {
    final now = DateTime.now();
    final todayKey = dateKeyOf(now);
    final user = ref.read(appUserProvider).value;

    // Reset otomatis bila berganti hari sejak pembacaan terakhir.
    final resolved = resolveDailyReading(
      storedSeconds: state.secondsToday,
      storedDate: _sessionDateKey ?? user?.readingDate,
      storedStreak: state.streakDays,
      now: now,
    );

    var nextStreak = resolved.streakDays;
    if (resolved.secondsToday == 0 && (user?.readingDate != todayKey)) {
      nextStreak = nextStreak + 1;
    } else if (nextStreak == 0) {
      nextStreak = 1;
    }

    _sessionDateKey = todayKey;
    _sessionBaseSeconds = resolved.secondsToday;
    _sessionStart = now;

    state = state.copyWith(
      secondsToday: resolved.secondsToday,
      streakDays: nextStreak,
      isTracking: true,
      activeLabel: sourceLabel,
    );

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final anchor = _sessionStart;
      if (anchor == null) return;
      final tickNow = DateTime.now();
      final tickKey = dateKeyOf(tickNow);

      // Reset otomatis tepat saat melewati tengah malam.
      if (tickKey != _sessionDateKey) {
        _sessionDateKey = tickKey;
        _sessionBaseSeconds = 0;
        _sessionStart = tickNow;
        final rolledStreak = state.streakDays + 1;
        state = state.copyWith(secondsToday: 0, streakDays: rolledStreak);
        _lastPersistedSeconds = -1;
        unawaited(_persist());
        return;
      }

      final elapsed = tickNow.difference(anchor).inSeconds;
      final totalSeconds = _sessionBaseSeconds + (elapsed < 0 ? 0 : elapsed);
      final streak = state.streakDays == 0 ? 1 : state.streakDays;
      if (totalSeconds != state.secondsToday || streak != state.streakDays) {
        state = state.copyWith(secondsToday: totalSeconds, streakDays: streak);
      }
      if (totalSeconds - _lastPersistedSeconds >= 5) {
        unawaited(_persist());
      }
    });
  }

  /// Hentikan stopwatch harian saat buku ditutup dan simpan durasi ke Firestore.
  Future<void> stopSession({bool force = false}) async {
    _timer?.cancel();
    _timer = null;

    final anchor = _sessionStart;
    _sessionStart = null;
    if (!state.isTracking && anchor == null) return;

    var finalSeconds = state.secondsToday;
    if (anchor != null) {
      final tickNow = DateTime.now();
      if (dateKeyOf(tickNow) == _sessionDateKey) {
        final elapsed = tickNow.difference(anchor).inSeconds;
        finalSeconds = _sessionBaseSeconds + (elapsed < 0 ? 0 : elapsed);
      }
    }

    state = ReadingTrackerState(
      secondsToday: finalSeconds,
      streakDays: state.streakDays == 0 && finalSeconds > 0 ? 1 : state.streakDays,
      isTracking: false,
    );
    await _persist();
  }

  /// Catat waktu keluar ke pembaca eksternal (Open Library / browser).
  void markExternalReadingStart() {
    _externalStart = DateTime.now();
  }

  /// Hitung selisih waktu sejak membuka pembaca eksternal (maks 60 menit/sesi).
  void commitExternalReadingIfAny() {
    final started = _externalStart;
    if (started == null) return;
    _externalStart = null;
    final elapsed = DateTime.now().difference(started).inSeconds;
    if (elapsed < 3) return;
    final capped = elapsed.clamp(0, 3600);
    final nextStreak = state.streakDays == 0 ? 1 : state.streakDays;
    state = state.copyWith(
      secondsToday: state.secondsToday + capped,
      streakDays: nextStreak,
    );
    unawaited(_persist());
  }

  Future<void> _persist() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    _lastPersistedSeconds = state.secondsToday;
    try {
      await ref.read(firestoreServiceProvider).saveReadingProgress(
            uid: uid,
            readingSecondsToday: state.secondsToday,
            readingDate: dateKeyOf(DateTime.now()),
            streakDays: state.streakDays,
          );
    } catch (_) {
      // Abaikan kegagalan sinkronisasi sementara saat offline.
    }
  }
}

final readingTrackerProvider =
    NotifierProvider<ReadingTrackerNotifier, ReadingTrackerState>(ReadingTrackerNotifier.new);
