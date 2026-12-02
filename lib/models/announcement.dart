import 'package:cloud_firestore/cloud_firestore.dart';

/// Pengumuman dari admin (koleksi `announcements`).
final class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.authorName,
    this.authorUid,
    this.createdAt,
    this.isPinned = false,
    this.category = 'Info',
  });

  final String id;
  final String title;
  final String body;
  final String authorName;
  final String? authorUid;
  final DateTime? createdAt;
  final bool isPinned;
  final String category;

  factory Announcement.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Announcement(
      id: doc.id,
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      authorName: d['authorName'] as String? ?? 'Admin',
      authorUid: d['authorUid'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      isPinned: d['isPinned'] as bool? ?? false,
      category: d['category'] as String? ?? 'Info',
    );
  }
}
