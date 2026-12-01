import 'package:flutter_test/flutter_test.dart';
import 'package:pustakaku/core/extensions.dart';
import 'package:pustakaku/core/result.dart';
import 'package:pustakaku/models/book.dart';
import 'package:pustakaku/services/cover_cache_manager.dart';
import 'package:pustakaku/services/recommender.dart';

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

  group('Algoritma rekomendasi', () {
    const pride = Seed(
      workId: 'OL1W',
      title: 'Pride and Prejudice',
      authors: ['Jane Austen'],
      subjects: ['Love stories', 'Courtship', 'Accessible book', 'Fiction', 'nyt:bestseller'],
    );
    Book book(String id, String title, String author, List<String> subjects, {double? rating}) =>
        Book(workId: id, title: title, authors: [author], subjects: subjects, rating: rating);

    test('profil mengabaikan label katalog dan subjek terlalu umum', () {
      final p = Recommender.buildProfile([pride]);
      expect(p.subjects.keys, unorderedEquals(['love stories', 'courtship']));
      expect(p.authors['jane austen'], 1);
      expect(Recommender.queries(p), contains('author:"jane austen"'));
    });

    test('buku di rak tidak direkomendasikan, penulis sama diutamakan', () {
      final p = Recommender.buildProfile([pride]);
      final recs = Recommender.rank(p, [
        book('OL1W', 'Pride and Prejudice', 'Jane Austen', ['Love stories']),
        book('OL9W', 'Pride and prejudice', 'Jane Austen', ['Courtship']),
        book('OL2W', 'Emma', 'Jane Austen', ['Courtship']),
        book('OL3W', 'The Notebook', 'Nicholas Sparks', ['Love stories']),
        book('OL4W', 'Dune', 'Frank Herbert', ['Science fiction']),
      ]);
      expect(recs.map((r) => r.book.workId), ['OL2W', 'OL3W']);
      expect(recs.first.reason, 'Penulis sama dengan Pride and Prejudice');
      expect(recs.last.reason, 'Karena kamu menyukai Pride and Prejudice');
    });

    test('paling banyak dua buku per penulis', () {
      final p = Recommender.buildProfile([pride]);
      final recs = Recommender.rank(p, [
        for (var i = 0; i < 5; i++) book('A$i', 'Austen $i', 'Jane Austen', ['Courtship']),
      ]);
      expect(recs, hasLength(2));
      final mixed = Recommender.rank(p, [
        book('B1', 'Satu', 'J. K. Rowling', ['Courtship']),
        book('B2', 'Dua', 'J.K. Rowling', ['Courtship']),
        book('B3', 'Tiga', 'J K ROWLING', ['Courtship']),
      ]);
      expect(mixed, hasLength(2), reason: 'ejaan nama penulis yang berbeda tetap dihitung satu penulis');
    });

    test('rating pembaca Pustakaku menaikkan urutan', () {
      final p = Recommender.buildProfile([pride]);
      final candidates = [
        book('X', 'Buku X', 'Penulis X', ['Love stories']),
        book('Y', 'Buku Y', 'Penulis Y', ['Love stories']),
      ];
      final recs = Recommender.rank(p, candidates, community: {'Y': (avg: 5.0, count: 3)});
      expect(recs.first.book.workId, 'Y');
    });
  });
}
