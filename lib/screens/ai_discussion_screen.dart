import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart' as fai;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../core/extensions.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/book.dart';
import '../providers/providers.dart';
import '../widgets/book_cover.dart';
import '../widgets/editorial_card.dart';
import '../widgets/formatted_ai_text.dart';
import '../widgets/pustakaku_logo.dart';
import 'main_shell.dart';

// Ambil dari `--dart-define=GEMINI_API_KEY=...` saat menjalankan `flutter run`,
// atau isi nilai lokal secara privat tanpa di-commit ke repositori.
const _envApiKey = String.fromEnvironment('GEMINI_API_KEY');
const _fallbackApiKey = '';

String get _resolvedApiKey => _envApiKey.isNotEmpty ? _envApiKey : _fallbackApiKey;

bool get _hasValidApiKey => _resolvedApiKey.trim().isNotEmpty && _resolvedApiKey.trim() != 'API_KEY_KAMU_DISINI';

bool get _isVertexExpressKey => _resolvedApiKey.trim().startsWith('AQ.');

/// Tanpa `GEMINI_API_KEY` (misalnya APK rilis), Pustaka AI memakai Gemini lewat
/// Firebase AI Logic: tidak ada API key di dalam aplikasi, akses diatur oleh
/// proyek Firebase. Dengan key, jalur Gemini API langsung di bawah tetap dipakai.
bool get _useFirebaseAi => !_hasValidApiKey;

/// Urutan model Gemini yang dicoba lewat Firebase; model yang tidak tersedia dilewati.
const _firebaseModels = [
  'gemini-3.5-flash',
  'gemini-flash-latest',
  'gemini-3.8-flash',
  'gemini-3.5-flash-lite',
  'gemini-2.5-flash',
];

class AIDiscussionScreen extends ConsumerStatefulWidget {
  const AIDiscussionScreen({super.key, this.book, this.initialPrompt});

  /// Jika null, layar berperan sebagai asisten pustaka umum di tab bawah.
  final Book? book;

  /// Pertanyaan awal opsional.
  final String? initialPrompt;

  @override
  ConsumerState<AIDiscussionScreen> createState() => _AIDiscussionScreenState();
}

class _AIDiscussionScreenState extends ConsumerState<AIDiscussionScreen> {
  GenerativeModel? _model;
  ChatSession? _chat;
  AppLanguage? _chatLang;
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<({String role, String text, String? actionUrl, String? actionLabel})> _messages = [];
  bool _isLoading = false;
  String _activeModelId = _useFirebaseAi ? _firebaseModels.first : 'gemini-3.5-flash';

  String _systemInstructionFor(AppStrings s) {
    final book = widget.book;
    return book == null ? s.aiSystemGeneral() : s.aiSystemBook(book.title, book.authorLabelFor(s.unknownAuthor));
  }

  void _ensureSdkChat(AppStrings s) {
    if (!_hasValidApiKey || _isVertexExpressKey) return;
    if (_chat != null && _chatLang == s.lang) return;
    _model = GenerativeModel(
      model: _activeModelId,
      apiKey: _resolvedApiKey.trim(),
      systemInstruction: Content.system(_systemInstructionFor(s)),
    );
    final history = [
      for (final msg in _messages.skip(1).take(_messages.length > 1 ? _messages.length - 2 : 0))
        if (msg.actionUrl == null) msg.role == 'user' ? Content.text(msg.text) : Content.model([TextPart(msg.text)]),
    ];
    _chat = _model!.startChat(history: history.isEmpty ? null : history);
    _chatLang = s.lang;
  }

  @override
  void initState() {
    super.initState();
    final lang = ref.read(languageProvider);
    final s = AppStrings.forLang(lang);
    final book = widget.book;
    _ensureSdkChat(s);

    _messages.add((
      role: 'model',
      text: book == null ? s.aiGreetingGeneral() : s.aiGreetingBook(book.title),
      actionUrl: null,
      actionLabel: null,
    ));

    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      if (_hasValidApiKey || _useFirebaseAi) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _sendText(prompt));
      } else {
        _controller.text = prompt;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<String?> _postGenerateContent(Uri uri, AppStrings s, {String? apiKey}) async {
    final contents = [
      for (final msg in _messages.skip(1))
        if (msg.actionUrl == null)
          {
            'role': msg.role,
            'parts': [
              {'text': msg.text},
            ],
          },
    ];

    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': ?apiKey},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _systemInstructionFor(s)},
              ],
            },
            'contents': contents,
          }),
        )
        .timeout(const Duration(seconds: 30));

    final bodyText = res.body.trim();
    if (bodyText.isEmpty) {
      throw _ApiException(
        res.statusCode,
        s.en
            ? 'Empty response from server (HTTP ${res.statusCode}).'
            : 'Respons kosong dari server (HTTP ${res.statusCode}).',
      );
    }

    final dynamic decodedRaw = jsonDecode(bodyText);
    if (decodedRaw is! Map<String, dynamic>) {
      throw _ApiException(res.statusCode, s.en ? 'Unrecognized response format.' : 'Format respons tidak dikenali.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final err = (decodedRaw['error'] as Map<String, dynamic>?)?['message'] as String?;
      throw _ApiException(res.statusCode, err ?? 'HTTP ${res.statusCode}');
    }

    final candidates = decodedRaw['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw _ApiException(
        200,
        s.en ? 'AI did not return a reply for this question.' : 'AI tidak mengembalikan jawaban untuk pertanyaan ini.',
      );
    }
    final first = candidates.first as Map<String, dynamic>;
    final parts = (first['content'] as Map<String, dynamic>?)?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      final reason = first['finishReason'] as String?;
      throw _ApiException(
        200,
        s.en ? 'Empty answer (${reason ?? 'no content'}).' : 'Jawaban kosong (${reason ?? 'tanpa konten'}).',
      );
    }
    return parts.map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '').join();
  }

  /// Cari daftar model `generateContent` yang aktif dan urutkan mulai dari flash terbaru.
  Future<List<String>> _discoverAvailableModels(String key) async {
    try {
      final uri = Uri.https('generativelanguage.googleapis.com', '/v1beta/models', {'key': key});
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) return const [];

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final models = (data['models'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      final supported = models.where((m) {
        final name = (m['name'] as String? ?? '').toLowerCase();
        final methods = (m['supportedGenerationMethods'] as List?)?.cast<String>() ?? const [];
        return methods.contains('generateContent') &&
            !name.contains('tts') &&
            !name.contains('image') &&
            !name.contains('embedding');
      }).toList();

      supported.sort((a, b) {
        final na = (a['name'] as String? ?? '').toLowerCase();
        final nb = (b['name'] as String? ?? '').toLowerCase();
        final fa = na.contains('flash') ? 0 : 1;
        final fb = nb.contains('flash') ? 0 : 1;
        if (fa != fb) return fa.compareTo(fb);
        return nb.compareTo(na);
      });

      return [for (final m in supported) (m['name'] as String? ?? '').replaceFirst('models/', '')]
          .where((id) => id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Kirim percakapan lewat Firebase AI Logic (Gemini Developer API).
  Future<String?> _sendViaFirebase(AppStrings s) async {
    final history = [
      for (final msg in _messages.skip(1).take(_messages.length - 2))
        if (msg.actionUrl == null)
          msg.role == 'user' ? fai.Content.text(msg.text) : fai.Content.model([fai.TextPart(msg.text)]),
    ];
    Object? lastError;
    for (final modelId in {_activeModelId, ..._firebaseModels}) {
      try {
        final model = fai.FirebaseAI.googleAI().generativeModel(
          model: modelId,
          systemInstruction: fai.Content.system(_systemInstructionFor(s)),
        );
        final chat = model.startChat(history: history);
        final res = await chat.sendMessage(fai.Content.text(_messages.last.text)).timeout(const Duration(seconds: 40));
        final text = res.text;
        if (text != null && text.trim().isNotEmpty) {
          _activeModelId = modelId;
          return text;
        }
      } catch (e) {
        lastError = e;
        final msg = e.toString().toLowerCase();
        // Model tidak ada / sibuk: coba model berikutnya. Selain itu langsung laporkan.
        if (msg.contains('not found') ||
            msg.contains('404') ||
            msg.contains('not supported') ||
            msg.contains('overloaded') ||
            msg.contains('503') ||
            msg.contains('429') ||
            msg.contains('exhausted')) {
          continue;
        }
        rethrow;
      }
    }
    if (lastError != null) throw lastError;
    throw _ApiException(503, s.aiAllBusy);
  }

  Future<String?> _sendWithAutoDiscovery(AppStrings s) async {
    if (_useFirebaseAi) return _sendViaFirebase(s);
    final key = _resolvedApiKey.trim();
    _ensureSdkChat(s);

    if (!_isVertexExpressKey && _chat != null) {
      try {
        final res = await _chat!.sendMessage(Content.text(_messages.last.text));
        if (res.text != null && res.text!.trim().isNotEmpty) return res.text;
      } catch (_) {
        // Lanjut ke fallback REST multi-model di bawah.
      }
    }

    // Urutan kandidat model: model aktif, flash-lite, lalu model yang ditemukan via API.
    final candidates = <String>[
      _activeModelId,
      'gemini-3.5-flash',
      'gemini-3.8-flash',
      'gemini-flash-latest',
      'gemini-3.5-flash-lite',
      'gemini-2.5-flash',
    ];
    final discovered = await _discoverAvailableModels(key);
    for (final d in discovered) {
      if (!candidates.contains(d)) candidates.add(d);
    }
    final uniqueModels = candidates.toSet().toList();

    _ApiException? lastError;

    // 1. Coba Generative Language API terlebih dahulu untuk setiap kandidat model
    //    (langsung melewati model yang sedang high demand / 503 / 429 / 404).
    models:
    for (final modelId in uniqueModels) {
      // Key dikirim lewat header (key baru `AQ.*` tidak diterima sebagai parameter URL);
      // model terbaru untuk sebagian akun hanya tersedia di endpoint v1.
      for (final version in const ['v1', 'v1beta']) {
        final studioUri = Uri.https('generativelanguage.googleapis.com', '/$version/models/$modelId:generateContent');
        try {
          final reply = await _postGenerateContent(studioUri, s, apiKey: key);
          if (reply != null && reply.trim().isNotEmpty) {
            _activeModelId = modelId;
            return reply;
          }
        } on _ApiException catch (e) {
          lastError = e;
          // Jika 400/404/429/500/503 (model sibuk/pensiun/high demand), lanjut ke model berikutnya.
          if (e.statusCode == 400 || e.statusCode == 404 || e.statusCode == 429 || e.statusCode >= 500) {
            continue;
          }
          // Jika 403/401 di AI Studio, coba endpoint Vertex AI Express Mode di bawah.
          break models;
        }
      }
    }

    // 2. Fallback ke Vertex AI Express Mode bila kunci AQ.* memakai endpoint GCP.
    for (final modelId in uniqueModels.take(3)) {
      final vertexUri = Uri.https(
        'aiplatform.googleapis.com',
        '/v1/publishers/google/models/$modelId:generateContent',
        {'key': key},
      );
      try {
        final reply = await _postGenerateContent(vertexUri, s);
        if (reply != null && reply.trim().isNotEmpty) {
          _activeModelId = modelId;
          return reply;
        }
      } on _ApiException catch (e) {
        lastError = e;
        if (e.statusCode == 429 || e.statusCode >= 500 || e.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }

    if (lastError != null) throw lastError;
    throw _ApiException(503, s.aiAllBusy);
  }

  Future<void> _sendMessage() => _sendText(_controller.text);

  Future<void> _sendText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isLoading) return;
    final s = AppStrings.forLang(ref.read(languageProvider));

    setState(() {
      _messages.add((role: 'user', text: text, actionUrl: null, actionLabel: null));
      _isLoading = true;
    });
    if (_controller.text.trim() == text) _controller.clear();
    _scrollToBottom();

    try {
      final reply = await _sendWithAutoDiscovery(s);
      if (reply != null && reply.trim().isNotEmpty && mounted) {
        setState(() {
          _messages.add((role: 'model', text: reply.trim(), actionUrl: null, actionLabel: null));
        });
      }
    } catch (e) {
      if (mounted) {
        final curS = AppStrings.forLang(ref.read(languageProvider));
        final raw = e.toString();
        final urlMatch = RegExp(r'https://[^\s]+').firstMatch(raw)?.group(0);
        final isDisabled =
            raw.contains('has not been used in project') ||
            raw.contains('is disabled') ||
            raw.contains('SERVICE_DISABLED');
        final isInvalid = raw.contains('API key not valid') || raw.contains('API_KEY_INVALID');

        final friendlyMsg = isDisabled
            ? curS.aiDisabledError
            : isInvalid
            ? curS.aiInvalidKeyError
            : curS.aiConnectError(raw.replaceFirst('Exception: ', ''));

        setState(() {
          _messages.add((
            role: 'model',
            text: friendlyMsg,
            actionUrl: isDisabled
                ? (urlMatch ?? 'https://aistudio.google.com/apikey')
                : (isInvalid ? 'https://aistudio.google.com/apikey' : null),
            actionLabel: isDisabled ? curS.aiOpenCloudBtn : (isInvalid ? curS.aiOpenStudioBtn : null),
          ));
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) context.showSnack(context.s.aiCantOpenLink, error: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppLanguage>(languageProvider, (_, next) {
      final ns = AppStrings.forLang(next);
      if (_messages.length == 1 && _messages.first.role == 'model') {
        setState(() {
          _messages[0] = (
            role: 'model',
            text: widget.book == null ? ns.aiGreetingGeneral() : ns.aiGreetingBook(widget.book!.title),
            actionUrl: null,
            actionLabel: null,
          );
        });
      }
    });

    if (widget.book == null) {
      ref.listen(tabScrollTopProvider, (_, next) {
        if (next.tabId == 'ai' && _scroll.hasClients) {
          _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
        }
      });
    }

    final p = context.palette;
    final s = context.s;
    final book = widget.book;
    final prompts = book == null ? s.aiGeneralPrompts : s.aiBookPrompts;

    final showBackButton = book != null && Navigator.canPop(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: showBackButton,
        titleSpacing: showBackButton ? 0 : 20,
        title: Row(
          children: [
            if (book != null)
              BookCover.ofBook(book, width: 32, height: 46, elevated: false)
            else
              Container(
                width: 36,
                height: 36,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [p.primarySoft, p.plumSoft],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const PustakakuLogoMark(size: 24),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          book == null ? 'Pustaka AI' : s.aiDiscussionTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.sans,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: p.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [p.primary, p.plum]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome_rounded, size: 11, color: p.onPrimary),
                            const SizedBox(width: 3),
                            Text(
                              s.aiBadge,
                              style: TextStyle(
                                fontFamily: AppTheme.sans,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: p.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    book?.title ?? s.aiSubtitleGeneral,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: p.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!_hasValidApiKey && !_useFirebaseAi)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: EditorialCard(
                radius: 18,
                color: p.accentSoft,
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.key_rounded, color: p.onAccentSoft, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.aiMissingKeySnack,
                        style: TextStyle(fontSize: 12.5, color: p.onAccentSoft, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final msg = _messages[i];
                final isUser = msg.role == 'user';
                return _ChatBubble(
                  text: msg.text,
                  isUser: isUser,
                  actionLabel: msg.actionLabel,
                  onAction: msg.actionUrl == null ? null : () => _openUrl(msg.actionUrl!),
                );
              },
            ),
          ),
          if (_messages.length == 1 && !_isLoading)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: prompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final prompt = prompts[i];
                  return ActionChip(
                    avatar: Icon(Icons.bolt_rounded, size: 16, color: p.primary),
                    label: Text(prompt, style: const TextStyle(fontSize: 12)),
                    backgroundColor: p.card,
                    side: BorderSide(color: p.lineStrong),
                    onPressed: () => _sendText(prompt),
                  );
                },
              ),
            ),
          if (_isLoading) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: CircularProgressIndicator()),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: _hasValidApiKey || _useFirebaseAi ? s.aiInputHint : s.aiInputMissingKey,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(26)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(color: p.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(color: p.primary),
                        ),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isLoading ? null : _sendMessage,
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApiException implements Exception {
  const _ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.isUser, this.actionLabel, this.onAction});

  final String text;
  final bool isUser;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? p.primary : p.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 6),
            bottomRight: Radius.circular(isUser ? 6 : 20),
          ),
          border: isUser ? null : Border.all(color: p.line),
        ),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormattedAiText(
              text: text,
              style: TextStyle(color: isUser ? p.onPrimary : p.ink, height: 1.45, fontSize: 14),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  backgroundColor: p.primarySoft,
                  foregroundColor: p.primary,
                ),
                onPressed: onAction,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(actionLabel!, style: const TextStyle(fontSize: 12.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
