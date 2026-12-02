import 'package:cloud_firestore/cloud_firestore.dart';

import 'book.dart';
import 'reading_progress.dart';

/// Peran pengguna (Authorization). Disimpan di Firestore `users/{uid}.role`
/// dan diperiksa juga oleh Firestore Security Rules.
enum UserRole {
  user('Pengguna'),
  admin('Admin');

  const UserRole(this.label);
  final String label;

  bool get canManage => this == UserRole.admin;

  static UserRole parse(String? value) => UserRole.values.firstWhere(
        (r) => r.name == value,
        orElse: () => UserRole.user,
      );
}

final class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = UserRole.user,
    this.fcmToken,
    this.createdAt,
    this.dailyGoalMinutes = 20,
    this.readingSecondsToday = 0,
    this.readingDate,
    this.streakDays = 0,
    this.isSuspended = false,
    this.favoriteSummaries = const [],
    this.favoriteCount = 0,
    this.languageCode = 'id',
    this.freeBookProgress = const {},
  });

  final String uid;
  final String email;
  final String displayName;
  final UserRole role;
  final String? fcmToken;
  final DateTime? createdAt;
  final int dailyGoalMinutes;
  final int readingSecondsToday;
  final String? readingDate;
  final int streakDays;
  final bool isSuspended;
  final List<Book> favoriteSummaries;
  final int favoriteCount;
  final String languageCode;
  final Map<String, FreeBookProgress> freeBookProgress;

  bool get isAdmin => role.canManage;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final email = d['email'] as String? ?? '';
    final roleValue = UserRole.parse(d['role'] as String?);
    final rawGoal = (d['dailyGoalMinutes'] as num?)?.toInt();
    final rawSecs = (d['readingSecondsToday'] as num?)?.toInt() ?? 0;
    final rawStreak = (d['streakDays'] as num?)?.toInt() ?? 0;
    final rawFavs = (d['favoriteSummaries'] as List?) ?? const [];
    final favs = [
      for (final item in rawFavs)
        if (item is Map<String, dynamic> && item['workId'] is String) Book.fromMap(item),
    ];
    final rawFavCount = (d['favoriteCount'] as num?)?.toInt();
    final rawProgress = d['freeBookProgress'];
    final parsedProgress = <String, FreeBookProgress>{};
    if (rawProgress is Map) {
      for (final entry in rawProgress.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is String && val is Map) {
          parsedProgress[key] = FreeBookProgress.fromMap(
            key,
            Map<String, dynamic>.from(val),
          );
        }
      }
    }

    final normalizedEmail = email.trim().toLowerCase();
    final role = (normalizedEmail == 'admin@pustakaku.id' ||
            normalizedEmail == 'admin@pustakaku.com')
        ? UserRole.admin
        : roleValue;

    return AppUser(
      uid: doc.id,
      email: email,
      displayName: d['displayName'] as String? ?? 'Pengguna',
      role: role,
      fcmToken: d['fcmToken'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      dailyGoalMinutes: rawGoal != null && rawGoal >= 5 ? rawGoal : 20,
      readingSecondsToday: rawSecs < 0 ? 0 : rawSecs,
      readingDate: d['readingDate'] as String?,
      streakDays: rawStreak < 0 ? 0 : rawStreak,
      isSuspended: d['isSuspended'] as bool? ?? false,
      languageCode: d['languageCode'] as String? ?? 'id',
      favoriteSummaries: favs,
      favoriteCount: rawFavCount ?? favs.length,
      freeBookProgress: parsedProgress,
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'displayName': displayName,
        'role': role.name,
        if (fcmToken != null) 'fcmToken': fcmToken,
        'dailyGoalMinutes': dailyGoalMinutes,
        'readingSecondsToday': readingSecondsToday,
        if (readingDate != null) 'readingDate': readingDate,
        'streakDays': streakDays,
        'isSuspended': isSuspended,
        'languageCode': languageCode,
        'favoriteCount': favoriteCount,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
      };

  AppUser copyWith({
    String? displayName,
    UserRole? role,
    String? fcmToken,
    int? dailyGoalMinutes,
    int? readingSecondsToday,
    String? readingDate,
    int? streakDays,
    bool? isSuspended,
    List<Book>? favoriteSummaries,
    int? favoriteCount,
    String? languageCode,
    Map<String, FreeBookProgress>? freeBookProgress,
  }) =>
      AppUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        role: role ?? this.role,
        fcmToken: fcmToken ?? this.fcmToken,
        createdAt: createdAt,
        dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
        readingSecondsToday: readingSecondsToday ?? this.readingSecondsToday,
        readingDate: readingDate ?? this.readingDate,
        streakDays: streakDays ?? this.streakDays,
        isSuspended: isSuspended ?? this.isSuspended,
        favoriteSummaries: favoriteSummaries ?? this.favoriteSummaries,
        favoriteCount: favoriteCount ?? this.favoriteCount,
        languageCode: languageCode ?? this.languageCode,
        freeBookProgress: freeBookProgress ?? this.freeBookProgress,
      );
}
