import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.redirectTo});

  /// Нэвтэрсний дараа буцаж очих хуудас.
  final String? redirectTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AuthScaffold(
        title: 'Тавтай морил',
        subtitle:
            'Дуртай газруудаа хадгалж, үнэлгээ өгөхийн тулд нэвтэрнэ үү.',
        footer: AuthFooter(
          question: 'Бүртгэлгүй юу?',
          action: 'Бүртгүүлэх',
          onTap: () => context.push(Routes.register),
        ),
        highlights: const [
          AuthHighlight(
            icon: Icons.bookmark_rounded,
            label: 'Газраа хадгална',
            color: AppTheme.brandBlue,
          ),
          AuthHighlight(
            icon: Icons.star_rounded,
            label: 'Үнэлгээ бичнэ',
            color: Color(0xFF8A5A00),
          ),
          AuthHighlight(
            icon: Icons.list_alt_rounded,
            label: 'Жагсаалт үүсгэнэ',
            color: AppTheme.brandGreen,
          ),
        ],
        children: [
          AuthField(
            label: 'И-мэйл',
            hint: 'name@example.com',
            icon: Icons.alternate_email_rounded,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'И-мэйлээ оруулна уу';
              if (!text.contains('@')) return 'И-мэйл буруу байна';
              return null;
            },
          ),
          AuthField(
            label: 'Нууц үг',
            icon: Icons.lock_outline_rounded,
            controller: _passwordController,
            obscure: _obscure,
            autofillHints: const [AutofillHints.password],
            suffix: ObscureToggle(
              obscured: _obscure,
              onToggle: () => setState(() => _obscure = !_obscure),
            ),
            validator: (value) =>
                (value?.isEmpty ?? true) ? 'Нууц үгээ оруулна уу' : null,
            onSubmitted: (_) => _submit(),
          ),

          if (_error != null) AuthAlert(message: _error!),

          const SizedBox(height: 4),
          AuthSubmitButton(
            label: 'Нэвтрэх',
            busy: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .login(_emailController.text.trim(), _passwordController.text);
      if (!mounted) return;
      context.go(widget.redirectTo ?? Routes.home);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e.statusCode == 401
            ? 'И-мэйл эсвэл нууц үг буруу байна.'
            : e.message,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
