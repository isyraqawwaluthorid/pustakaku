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

/// Pelacak waktu membaca nyata (menghitung detik demi detik saat membaca
/// di [ReaderScreen] atau melalui timer baca di beranda, lalu menyimpannya ke Firestore).
class ReadingTrackerNotifier extends Notifier<ReadingTrackerState> {
  Timer? _timer;
  bool _initializedFromUser = false;
  String? _lastLoadedUid;
  int _unsavedTicks = 0;
  int _sessionDepth = 0;
  DateTime? _externalStart;

  @override
  ReadingTrackerState build() {
    ref.onDispose(() => _timer?.cancel());

    final user = ref.watch(appUserProvider).value;
    if (user == null) {
      _initializedFromUser = false;
      _lastLoadedUid = null;
      _sessionDepth = 0;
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

  /// Mulai menghitung durasi membaca setiap detik (otomatis di layar buku/pembaca).
  void startSession({String? sourceLabel}) {
    _sessionDepth++;
    if (state.isTracking) return;

    final user = ref.read(appUserProvider).value;
    final todayKey = dateKeyOf(DateTime.now());
    var nextStreak = state.streakDays;

    if (state.secondsToday == 0 && (user?.readingDate != todayKey)) {
      nextStreak = nextStreak + 1;
    } else if (nextStreak == 0 && state.secondsToday > 0) {
      nextStreak = 1;
    }

    state = state.copyWith(
      isTracking: true,
      streakDays: nextStreak,
      activeLabel: sourceLabel,
    );

    _unsavedTicks = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final nextSecs = state.secondsToday + 1;
      final streak = state.streakDays == 0 ? 1 : state.streakDays;
      state = state.copyWith(secondsToday: nextSecs, streakDays: streak);
      _unsavedTicks++;
      if (_unsavedTicks >= 15) {
        _unsavedTicks = 0;
        unawaited(_persist());
      }
    });
  }

  /// Hentikan penghitungan dan simpan durasi terkini ke Firestore.
  Future<void> stopSession({bool force = false}) async {
    if (!force) {
      _sessionDepth = (_sessionDepth - 1).clamp(0, 99);
      if (_sessionDepth > 0) return;
    }
    _timer?.cancel();
    _timer = null;
    if (!state.isTracking) return;
    state = ReadingTrackerState(
      secondsToday: state.secondsToday,
      streakDays: state.streakDays,
      isTracking: false,
    );
    await _persist();
  }

  /// Catat waktu keluar ke pembaca eksternal (Open Library / browser) agar durasi
  /// membaca di luar aplikasi tetap terhitung otomatis saat pengguna kembali.
  void markExternalReadingStart() {
    _externalStart = DateTime.now();
  }

  /// Hitung selisih waktu sejak membuka pembaca eksternal (dibatasi maks 60 menit/sesi).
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
