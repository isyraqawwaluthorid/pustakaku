import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import 'auth_provider.dart';
import 'service_providers.dart';

/// Mengelola bahasa aktif aplikasi (`id` / `en`) untuk semua role,
/// tersinkron ke Firestore `users/{uid}.languageCode` saat login.
class LanguageNotifier extends Notifier<AppLanguage> {
  AppLanguage? _localOverride;
  String? _lastUid;

  @override
  AppLanguage build() {
    final user = ref.watch(appUserProvider).value;
    if (user == null) {
      _lastUid = null;
      return _localOverride ?? AppLanguage.id;
    }

    if (_lastUid != user.uid) {
      _lastUid = user.uid;
      _localOverride = null;
    }

    return _localOverride ?? AppLanguage.parse(user.languageCode);
  }

  Future<void> setLanguage(AppLanguage lang) async {
    _localOverride = lang;
    state = lang;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid != null) {
      try {
        await ref.read(firestoreServiceProvider).setLanguage(uid, lang.code);
      } catch (_) {
        // Tetap simpan secara lokal untuk sesi ini bila offline.
      }
    }
  }
}

final languageProvider =
    NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);
