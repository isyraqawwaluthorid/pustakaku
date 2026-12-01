import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/demo_mode.dart';
import '../core/extensions.dart';
import '../core/l10n.dart';
import '../core/mixins.dart';
import '../providers/providers.dart';
import '../widgets/editorial_card.dart';
import '../widgets/pustakaku_logo.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with ValidatorsMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Mode demo (emulator lokal): isi akun contoh lalu langsung masuk.
  Future<void> _loginDemo(String email, String password) async {
    _email.text = email;
    _password.text = password;
    await _submit();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authControllerProvider.notifier)
        .signIn(_email.text, _password.text);
  }

  Future<void> _forgot() async {
    final s = context.s;
    if (validateEmail(_email.text, s) != null) {
      context.showSnack(s.enterValidEmailReset);
      return;
    }
    final ok =
        await ref.read(authControllerProvider.notifier).resetPassword(_email.text);
    if (ok && mounted) context.showSnack(s.resetLinkSent(_email.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    final lang = ref.watch(languageProvider);
    final auth = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (_, next) {
      if (next case AsyncError(:final error)) {
        context.showSnack('$error', error: true);
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.line),
                  boxShadow: p.cardShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final option in AppLanguage.values)
                      GestureDetector(
                        onTap: () => ref.read(languageProvider.notifier).setLanguage(option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: option == lang ? p.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            option.code.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: option == lang ? p.onPrimary : p.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _BrandHeader(subtitle: s.loginSubtitle),
                        const SizedBox(height: 28),
                        EditorialCard(
                          radius: 22,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                decoration: InputDecoration(
                                    labelText: s.emailLabel,
                                    prefixIcon: const Icon(Icons.mail_outline)),
                                validator: (v) => validateEmail(v, s),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _password,
                                obscureText: _obscure,
                                autofillHints: const [AutofillHints.password],
                                decoration: InputDecoration(
                                  labelText: s.passwordLabel,
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                        _obscure ? Icons.visibility : Icons.visibility_off),
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) => validatePassword(v, s),
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                    onPressed: auth.isLoading ? null : _forgot,
                                    child: Text(s.forgotPassword)),
                              ),
                              const SizedBox(height: 6),
                              FilledButton(
                                onPressed: auth.isLoading ? null : _submit,
                                child: auth.isLoading
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2))
                                    : Text(s.signIn),
                              ),
                            ],
                          ),
                        ),
                        if (isDemoMode) ...[
                          const SizedBox(height: 20),
                          Row(children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(s.demoModeLabel,
                                  style: context.text.labelSmall
                                      ?.copyWith(color: context.colors.outline)),
                            ),
                            const Expanded(child: Divider()),
                          ]),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: auth.isLoading
                                    ? null
                                    : () => _loginDemo('admin@pustakaku.id', 'admin123'),
                                icon: const Icon(Icons.shield_outlined, size: 18),
                                label: Text(s.demoAdmin),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: auth.isLoading
                                    ? null
                                    : () => _loginDemo('budi@pustakaku.id', 'budi123'),
                                icon: const Icon(Icons.person_outline, size: 18),
                                label: Text(s.demoUser),
                              ),
                            ),
                          ]),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(s.noAccount, style: TextStyle(color: p.muted)),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const RegisterScreen()),
                              ),
                              child: Text(s.signUp),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Logo resmi Pustakaku dengan wadah lembut futuristik.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.subtitle});
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.primarySoft, p.plumSoft],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: p.lineStrong),
            boxShadow: p.cardShadow,
          ),
          child: const PustakakuLogoMark(size: 56),
        ),
        const SizedBox(height: 20),
        Text(
          'Pustakaku',
          style: context.text.displaySmall?.copyWith(color: p.primary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: context.text.bodyMedium?.copyWith(color: p.muted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
