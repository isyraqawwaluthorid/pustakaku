import 'package:flutter/foundation.dart';

import 'l10n.dart';

/// Advanced Dart: mixin untuk membagikan perilaku lintas class
/// tanpa pewarisan tunggal.

mixin LoggerMixin {
  String get tag => runtimeType.toString();

  void log(Object? message) {
    if (kDebugMode) debugPrint('[$tag] $message');
  }
}

/// Kumpulan validator form yang mendukung bahasa Indonesia & English.
mixin ValidatorsMixin {
  String? validateEmail(String? value, [AppStrings? s]) {
    final l = s ?? AppStrings.forLang(AppLanguage.id);
    final v = value?.trim() ?? '';
    if (v.isEmpty) return l.emailRequired;
    if (!RegExp(r'^[\w\.\-+]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(v)) {
      return l.emailInvalid;
    }
    return null;
  }

  String? validatePassword(String? value, [AppStrings? s]) {
    final l = s ?? AppStrings.forLang(AppLanguage.id);
    final v = value ?? '';
    if (v.isEmpty) return l.passwordRequired;
    if (v.length < 6) return l.passwordMin;
    return null;
  }

  String? validateRequired(String? value, {String label = 'Kolom ini', AppStrings? s}) {
    final l = s ?? AppStrings.forLang(AppLanguage.id);
    return (value?.trim().isEmpty ?? true) ? l.fieldRequired(label) : null;
  }
}
