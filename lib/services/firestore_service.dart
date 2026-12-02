import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/result.dart';
import '../models/announcement.dart';
import '../models/app_user.dart';
import '../models/book.dart';
import '../models/curated_home.dart';
import '../models/reading_progress.dart';
import '../models/review.dart';

/// Dokumen khusus di `announcements` untuk menyimpan kurasi beranda oleh admin
/// sehingga tetap mengikuti Firestore Security Rules `announcements` yang aktif.
/// Catatan: Firestore melarang ID dokumen dengan pola `__nama__` (reserved).
const _curatedDocId = 'curated_home_config';

/// Semua akses Cloud Firestore dikumpulkan di satu tempat.
final class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  // ---------- Users ----------

  Stream<AppUser?> watchUser(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);

  Stream<List<AppUser>> watchAllUsers() => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  Future<void> saveFcmToken(String uid, String token) => _db
      .collection('users')
      .doc(uid)
      .set({'fcmToken': token}, SetOptions(merge: true));

  Future<void> saveInstallationId(String uid, String fid) => _db
      .collection('users')
      .doc(uid)
      .set({'fid': fid}, SetOptions(merge: true));

  /// Hanya admin (diverifikasi Firestore rules).
  Future<Result<void>> setRole(String uid, UserRole role) => guard(
        () => _db.collection('users').doc(uid).update({'role': role.name}),
        onError: _message,
      );

  /// Admin menangguhkan atau mengaktifkan kembali akun pengguna.
  Future<Result<void>> setSuspended(String uid, bool suspended) => guard(
        () => _db
            .collection('users')
            .doc(uid)
            .set({'isSuspended': suspended}, SetOptions(merge: true)),
        onError: _message,
      );

  /// Target baca harian pengguna (dalam menit).
  Future<Result<void>> setDailyGoal(String uid, int minutes) => guard(
        () => _db
            .collection('users')
            .doc(uid)
            .set({'dailyGoalMinutes': minutes}, SetOptions(merge: true)),
        onError: _message,
      );

  /// Bahasa pilihan pengguna (`id` | `en`).
  Future<void> setLanguage(String uid, String languageCode) => _db
      .collection('users')
      .doc(uid)
      .set({'languageCode': languageCode}, SetOptions(merge: true));

  /// Simpan progres durasi membaca hari ini & streak ke profil pengguna.
  Future<void> saveReadingProgress({
    required String uid,
    required int readingSecondsToday,
    required String readingDate,
    required int streakDays,
  }) =>
      _db.collection('users').doc(uid).set({
        'readingSecondsToday': readingSecondsToday,
        'readingDate': readingDate,
        'streakDays': streakDays,
      }, SetOptions(merge: true));

  /// Simpan progres aktivitas membaca terakhir per buku gratis (`EbookAccess.public`).
  Future<void> saveFreeBookProgress(String uid, FreeBookProgress progress) =>
      _db.collection('users').doc(uid).set({
        'freeBookProgress': {progress.workId: progress.toMap()},
      }, SetOptions(merge: true));

  /// Sinkronkan daftar buku favorit ke ringkasan dokumen pengguna untuk statistik Admin.
  Future<void> syncFavoriteSummaries(String uid, List<Book> books) =>
      _db.collection('users').doc(uid).set({
        'favoriteSummaries': [
          for (final b in books.take(30)) b.toMap(),
        ],
        'favoriteCount': books.length,
      }, SetOptions(merge: true));

  // ---------- Favorites ----------

  CollectionReference<Map<String, dynamic>> _favs(String uid) =>
      _db.collection('users').doc(uid).collection('favorites');

  Stream<List<Book>> watchFavorites(String uid) => _favs(uid)
      .orderBy('savedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Book.fromMap(d.data())).toList());

  Future<Result<void>> toggleFavorite(String uid, Book book) => guard(
        () async {
          final ref = _favs(uid).doc(book.workId);
          final snap = await ref.get();
          if (snap.exists) {
            await ref.delete();
          } else {
            await ref.set({
              ...book.toMap(),
              'savedAt': FieldValue.serverTimestamp(),
            });
          }
          // Sinkronkan ringkasan buku tersimpan ke dokumen pengguna agar Panel Admin
          // dapat menghitung statistik buku populer komunitas tanpa melanggar rules.
          final allFavs = await _favs(uid).orderBy('savedAt', descending: true).get();
          final favBooks = [for (final doc in allFavs.docs) Book.fromMap(doc.data())];
          await syncFavoriteSummaries(uid, favBooks);
        },
        onError: _message,
      );

  // ---------- Reviews ----------

  Stream<List<Review>> watchReviews(String bookId) => _db
      .collection('reviews')
      .where('bookId', isEqualTo: bookId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Review.fromDoc).toList());

  /// Seluruh ulasan terbaru untuk moderasi admin & statistik buku.
  Stream<List<Review>> watchAllReviews() => _db
      .collection('reviews')
      .orderBy('createdAt', descending: true)
      .limit(80)
      .snapshots()
      .map((s) => s.docs.map(Review.fromDoc).toList());

  Future<Result<void>> addReview(Review review) => guard(
        () => _db.collection('reviews').add(review.toMap()),
        onError: _message,
      );

  Future<Result<void>> deleteReview(String id) => guard(
        () => _db.collection('reviews').doc(id).delete(),
        onError: _message,
      );

  // ---------- Announcements & Curated Home ----------

  Stream<List<Announcement>> watchAnnouncements() => _db
      .collection('announcements')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (s) => s.docs
            .where((d) =>
                d.id != _curatedDocId &&
                d.id != '__curated_home__' &&
                d.data()['kind'] != 'curated')
            .map(Announcement.fromDoc)
            .toList(),
      );

  Future<Result<void>> addAnnouncement({
    required String title,
    required String body,
    required AppUser author,
    bool isPinned = false,
    String category = 'Info',
  }) =>
      guard(
        () => _db.collection('announcements').add({
          'title': title.trim(),
          'body': body.trim(),
          'authorName': author.displayName,
          'authorUid': author.uid,
          'isPinned': isPinned,
          'category': category,
          'createdAt': FieldValue.serverTimestamp(),
        }),
        onError: _message,
      );

  Future<Result<void>> toggleAnnouncementPin(String id, bool isPinned) => guard(
        () => _db.collection('announcements').doc(id).update({'isPinned': isPinned}),
        onError: _message,
      );

  Future<Result<void>> deleteAnnouncement(String id) => guard(
        () => _db.collection('announcements').doc(id).delete(),
        onError: _message,
      );

  Stream<CuratedHome> watchCuratedHome() => _db
      .collection('announcements')
      .doc(_curatedDocId)
      .snapshots()
      .map((doc) => doc.exists ? CuratedHome.fromMap(doc.data()) : CuratedHome.empty);

  Future<Result<void>> saveCuratedHome(CuratedHome curated) => guard(
        () => _db.collection('announcements').doc(_curatedDocId).set({
          ...curated.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        onError: _message,
      );

  String _message(Object e) => switch (e) {
        FirebaseException(code: 'permission-denied') =>
          'Anda tidak memiliki izin untuk aksi ini.',
        FirebaseException(code: 'unavailable') =>
          'Tidak ada koneksi ke server.',
        FirebaseException(:final message) => message ?? 'Kesalahan Firestore.',
        _ => 'Terjadi kesalahan.',
      };
}
