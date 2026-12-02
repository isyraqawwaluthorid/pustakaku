import 'package:cloud_firestore/cloud_firestore.dart';

/// Ulasan buku oleh pengguna (koleksi `reviews`).
final class Review {
  const Review({
    required this.id,
    required this.bookId,
    this.bookTitle,
    this.bookCoverId,
    this.bookAuthors = const [],
    required this.uid,
    required this.authorName,
    required this.rating,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String bookId;
  final String? bookTitle;
  final int? bookCoverId;
  final List<String> bookAuthors;
  final String uid;
  final String authorName;
  final int rating; // 1..5
  final String text;
  final DateTime? createdAt;

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Review(
      id: doc.id,
      bookId: d['bookId'] as String? ?? '',
      bookTitle: d['bookTitle'] as String?,
      bookCoverId: (d['bookCoverId'] as num?)?.toInt(),
      bookAuthors: (d['bookAuthors'] as List?)?.cast<String>() ?? const [],
      uid: d['uid'] as String? ?? '',
      authorName: d['authorName'] as String? ?? 'Pembaca',
      rating: (d['rating'] as num?)?.toInt() ?? 5,
      text: d['text'] as String? ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'bookId': bookId,
        if (bookTitle != null && bookTitle!.trim().isNotEmpty) 'bookTitle': bookTitle!.trim(),
        if (bookCoverId != null) 'bookCoverId': bookCoverId,
        if (bookAuthors.isNotEmpty) 'bookAuthors': bookAuthors,
        'uid': uid,
        'authorName': authorName,
        'rating': rating,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
