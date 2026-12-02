import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pustakaku/core/extensions.dart';
import 'package:pustakaku/core/l10n.dart';
import 'package:pustakaku/core/result.dart';
import 'package:pustakaku/models/book.dart';
import 'package:pustakaku/models/curated_home.dart';
import 'package:pustakaku/models/reading_progress.dart';
import 'package:pustakaku/providers/reading_tracker_provider.dart';
import 'package:pustakaku/services/cover_cache_manager.dart';
import 'package:pustakaku/services/recommendation_engine.dart';
import 'package:pustakaku/widgets/formatted_ai_text.dart';

void main() {
  group('Result<T> (sealed class)', () {
    test('map hanya mengubah Success', () {
      const Result<int> ok = Result.success(2);
      const Result<int> err = Result.failure('gagal');

      expect(ok.map((v) => v * 10).getOrElse(0), 20);
      expect(err.map((v) => v * 10).getOrElse(-1), -1);
    });

    test('guard membungkus exception menjadi Failure', () async {
      final r = await guard<int>(() async => throw const FormatException('x'));
      expect(r, isA<Failure<int>>());
      expect(r.when(success: (_) => 'ok', failure: (m) => m), contains('FormatException'));
    });

    test('getOrThrow melempar AppException dengan pesan bersih', () {
      const Result<int> err = Result.failure('Tidak ada koneksi');
      expect(
        () => err.getOrThrow(),
        throwsA(predicate((e) => e.toString() == 'Tidak ada koneksi')),
      );
    });
  });

  group('Extension methods', () {
    test('StringX', () {
      expect('isyraq'.capitalized, 'Isyraq');
      expect('Isyraq Awwal'.initials, 'IA');
      expect('abcdefghij'.truncate(5), 'abcde…');
      expect('a@b.co'.isValidEmail, isTrue);
      expect('bukan-email'.isValidEmail, isFalse);
    });

    test('DateTimeX.timeAgo', () {
      final now = DateTime.now();
      expect(now.timeAgo, 'baru saja');
      expect(now.subtract(const Duration(minutes: 5)).timeAgo, '5 menit lalu');
      expect(now.subtract(const Duration(hours: 3)).timeAgo, '3 jam lalu');
      expect(now.subtract(const Duration(days: 2)).timeAgo, '2 hari lalu');
    });

    test('IterableX', () {
      expect([1, 2, 3].separatedBy(0).toList(), [1, 0, 2, 0, 3]);
      expect(['a', 'A', 'b'].distinctBy((s) => s.toLowerCase()).toList(), ['a', 'b']);
    });
  });

  group('Model Book', () {
    test('fromJson membaca format Open Library', () {
      final book = Book.fromJson({
        'key': '/works/OL45804W',
        'title': 'Fantastic Mr Fox',
        'author_name': ['Roald Dahl'],
        'first_publish_year': 1970,
        'cover_i': 6498519,
        'ratings_average': 4.2,
      });
      expect(book.workId, 'OL45804W');
      expect(book.authorLabel, 'Roald Dahl');
      expect(book.coverUrl(), 'https://covers.openlibrary.org/b/id/6498519-M.jpg');
      expect(book.coverUrl(CoverSize.large), endsWith('-L.jpg'));
    });

    test('BookDetail menangani description String maupun objek', () {
      final a = BookDetail.fromJson({'key': '/works/X', 'description': 'teks'});
      final b = BookDetail.fromJson({
        'key': '/works/X',
        'description': {'type': '/type/text', 'value': 'objek'},
      });
      final c = BookDetail.fromJson({'key': '/works/X'});
      expect(a.description, 'teks');
      expect(b.description, 'objek');
      expect(c.description, 'Tidak ada deskripsi.');
    });

    test('Comparable: rating tertinggi lebih dulu', () {
      final books = [
        const Book(workId: 'a', title: 'A', authors: [], rating: 3),
        const Book(workId: 'b', title: 'B', authors: [], rating: 5),
      ]..sort();
      expect(books.first.workId, 'b');
    });
  });

  group('Validasi sampul', () {
    test('menolak isi kosong dan HTML, menerima JPEG/PNG', () {
      expect(looksLikeImage(const []), isFalse);
      expect(looksLikeImage('<!DOCTYPE html><html>'.codeUnits), isFalse);
      expect(looksLikeImage([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(20, 0)]), isTrue);
      expect(looksLikeImage([0x89, 0x50, 0x4E, 0x47, ...List.filled(20, 0)]), isTrue);
    });
  });

  group('Fitur baca', () {
    test('fromJson membaca ebook_access dan edisi Internet Archive', () {
      final book = Book.fromJson({
        'key': '/works/OL66554W',
        'title': 'Pride and Prejudice',
        'ebook_access': 'public',
        'lending_identifier_s': 'prideprejudice0000jane_u2q4',
      });
      expect(book.ebookAccess, EbookAccess.public);
      expect(book.iaId, 'prideprejudice0000jane_u2q4');
      expect(EbookAccess.fromApi('printdisabled'), EbookAccess.unavailable);
      expect(EbookAccess.fromApi(null), EbookAccess.unavailable);
    });

    test('status baca ikut tersimpan di favorit', () {
      const book = Book(
        workId: 'OL82563W',
        title: 'Harry Potter',
        authors: [],
        ebookAccess: EbookAccess.borrowable,
        iaId: 'isbn_9757501956008',
      );
      final copy = Book.fromMap(book.toMap());
      expect(copy.ebookAccess, EbookAccess.borrowable);
      expect(copy.iaId, 'isbn_9757501956008');
      expect(Book.fromMap({'workId': 'x', 'title': 'Lama'}).ebookAccess, EbookAccess.unavailable);
    });

    test('URL: gratis ke pembaca, pinjam ke halaman karya, lainnya tidak ada', () {
      const ReadingInfo free = (access: EbookAccess.public, iaId: 'abc');
      const ReadingInfo borrow = (access: EbookAccess.borrowable, iaId: 'zzz');
      const ReadingInfo none = (access: EbookAccess.unavailable, iaId: null);
      const ReadingInfo freeNoId = (access: EbookAccess.public, iaId: null);
      expect(free.url('OL1W').toString(), 'https://archive.org/details/abc?view=theater');
      expect(borrow.url('OL1W').toString(), 'https://openlibrary.org/works/OL1W');
      expect(none.url('OL1W'), isNull);
      expect(freeNoId.url('OL1W'), isNull);
    });
  });

  group('RecommendationEngine & ReadingTracker', () {
    test('pickFeaturedStory memprioritaskan buku gratis dibaca dan rating tinggi', () {
      const books = [
        Book(workId: 'W1', title: 'Biasa', authors: ['A'], rating: 3.5),
        Book(
          workId: 'W2',
          title: 'Gratis Populer',
          authors: ['B'],
          rating: 4.6,
          coverId: 123,
          pages: 250,
          ebookAccess: EbookAccess.public,
        ),
      ];
      final pick = RecommendationEngine.pickFeaturedStory(
        books,
        const [],
        now: DateTime(2026, 12, 2),
      );
      expect(pick.book.workId, 'W2');
      expect(pick.factors, isNotEmpty);
      expect(pick.reason, contains('Gratis dibaca'));
    });

    test('recommendBooks mempersonalisasi berdasarkan penulis dan subjek favorit', () {
      const favs = [
        Book(
          workId: 'F1',
          title: 'Favorit',
          authors: ['Tere Liye'],
          subjects: ['fiction', 'adventure'],
        ),
      ];
      const candidates = [
        Book(
          workId: 'C1',
          title: 'Lain',
          authors: ['Penulis Lain'],
          rating: 4.1,
        ),
        Book(
          workId: 'C2',
          title: 'Senada',
          authors: ['Tere Liye'],
          subjects: ['fiction'],
          rating: 4.3,
        ),
      ];
      final recs = RecommendationEngine.recommendBooks(candidates, favs);
      expect(recs.first.book.workId, 'C2');
      expect(recs.first.reason, 'Penulis favoritmu');
    });

    test('resolveDailyReading mereset detik saat berganti hari namun menjaga streak kemarin', () {
      final today = DateTime(2026, 12, 2);
      final sameDay = resolveDailyReading(
        storedSeconds: 300,
        storedDate: '2026-12-02',
        storedStreak: 5,
        now: today,
      );
      expect(sameDay.secondsToday, 300);
      expect(sameDay.streakDays, 5);

      final nextDay = resolveDailyReading(
        storedSeconds: 600,
        storedDate: '2026-12-01',
        storedStreak: 5,
        now: today,
      );
      expect(nextDay.secondsToday, 0);
      expect(nextDay.streakDays, 5);

      final brokenStreak = resolveDailyReading(
        storedSeconds: 600,
        storedDate: '2026-11-28',
        storedStreak: 5,
        now: today,
      );
      expect(brokenStreak.secondsToday, 0);
      expect(brokenStreak.streakDays, 0);
    });

    test('parseFormattedAiSpans menghapus tanda * dan memformat bold/italic dengan rapi', () {
      const sample = '1. **Fiksi:**\n'
          '***Funiculi Funicula* - Toshikazu Kawaguchi**\n'
          '* Tentang: *Cerita hangat*';
      final spans = parseFormattedAiSpans(sample, const TextStyle(fontSize: 14));
      final plain = spans.map((s) => s.text ?? '').join();
      expect(plain.contains('*'), isFalse);
      expect(plain, contains('• Tentang:'));
      expect(spans.any((s) => s.style?.fontWeight == FontWeight.w700), isTrue);
      expect(spans.any((s) => s.style?.fontStyle == FontStyle.italic), isTrue);
    });

    test('CuratedHome serializes featuredBook, note, and editorPicks cleanly', () {
      const book = Book(workId: 'OL1W', title: 'Laskar Pelangi', authors: ['Andrea Hirata']);
      const curated = CuratedHome(
        featuredBook: book,
        featuredNote: 'Pilihan minggu ini',
        editorPicks: [book],
      );
      final restored = CuratedHome.fromMap(curated.toMap());
      expect(restored.featuredBook?.workId, 'OL1W');
      expect(restored.featuredNote, 'Pilihan minggu ini');
      expect(restored.editorPicks.length, 1);
    });
  });

  group('Localization (AppLanguage & AppStrings)', () {
    test('AppLanguage.parse parses codes with Indonesian default', () {
      expect(AppLanguage.parse('en'), AppLanguage.en);
      expect(AppLanguage.parse('EN'), AppLanguage.en);
      expect(AppLanguage.parse('id'), AppLanguage.id);
      expect(AppLanguage.parse(null), AppLanguage.id);
      expect(AppLanguage.parse('fr'), AppLanguage.id);
    });

    test('AppStrings switches UI copy between Indonesia and English while keeping brand names', () {
      final id = AppStrings.forLang(AppLanguage.id);
      final en = AppStrings.forLang(AppLanguage.en);

      expect(id.navHome, 'Beranda');
      expect(en.navHome, 'Home');
      expect(id.navShelf, 'Rak Saya');
      expect(en.navShelf, 'My Shelf');
      expect(id.navAi, 'Pustaka AI');
      expect(en.navAi, 'Pustaka AI');
      expect(id.languageLabel, 'Bahasa');
      expect(en.languageLabel, 'Language');
      expect(id.adminPanelTitle, 'Panel Admin');
      expect(en.adminPanelTitle, 'Admin Panel');
      expect(id.categoryLabel('Fiksi'), 'Fiksi');
      expect(en.categoryLabel('Fiksi'), 'Fiction');
    });

    test('timeAgoFor and authorLabelFor follow active language', () {
      final past = DateTime.now().subtract(const Duration(minutes: 10));
      expect(past.timeAgoFor(AppLanguage.id), '10 menit lalu');
      expect(past.timeAgoFor(AppLanguage.en), '10 min ago');

      const anonymous = Book(workId: 'W1', title: 'Untranslated Title', authors: []);
      expect(anonymous.title, 'Untranslated Title');
      expect(anonymous.authorLabelFor(AppStrings.forLang(AppLanguage.en).unknownAuthor), 'Unknown author');
      expect(anonymous.authorLabelFor(AppStrings.forLang(AppLanguage.id).unknownAuthor), 'Penulis tidak diketahui');
    });
  });

  group('FreeBookProgress', () {
    test('serializes page and percentage accurately for public books', () {
      const book = Book(
        workId: 'OL66554W',
        title: 'Pride and Prejudice',
        authors: ['Jane Austen'],
        pages: 359,
        ebookAccess: EbookAccess.public,
        iaId: 'prideprejudice00aust',
      );
      final p = FreeBookProgress.fromBook(
        book,
        currentPage: 72,
        totalPages: 359,
        progressPercent: 72 / 359,
      );
      final restored = FreeBookProgress.fromMap(book.workId, p.toMap());
      expect(restored.workId, 'OL66554W');
      expect(restored.currentPage, 72);
      expect(restored.totalPages, 359);
      expect(restored.percentInt, 20);
      expect(restored.toBook().ebookAccess, EbookAccess.public);
    });
  });
}
