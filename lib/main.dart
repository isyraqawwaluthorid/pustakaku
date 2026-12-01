import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/demo_mode.dart';
import 'core/extensions.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Firebase (konfigurasi dihasilkan `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 1b. Mode demo: arahkan Auth & Firestore ke Local Emulator Suite.
  if (isDemoMode) {
    final host = !kIsWeb && Platform.isAndroid ? '10.0.2.2' : 'localhost';
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    debugPrint('[Pustakaku] MODE DEMO: memakai Firebase Emulator di $host');
  }

  // 2. Push notification.
  if (!isDemoMode && !kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await NotificationService.instance.init();
  }

  // 3. Format tanggal Bahasa Indonesia & English.
  await initializeDateFormatting('id_ID');
  await initializeDateFormatting('en_US');

  runApp(const ProviderScope(child: PustakakuApp()));
}

class PustakakuApp extends ConsumerWidget {
  const PustakakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);

    return MaterialApp(
      title: 'Pustakaku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: lang.locale,
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

/// Memilih layar berdasarkan status login (reaktif via Riverpod).
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final s = context.s;
    return auth.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('${s.sessionLoadFailed}: $e'))),
      data: (user) =>
          user == null ? const LoginScreen() : MainShell(key: ValueKey(user.uid), uid: user.uid),
    );
  }
}
