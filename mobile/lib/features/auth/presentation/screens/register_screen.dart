import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscure = true;
  bool _submitting = false;

  /// Серверээс ирсэн талбарын алдаанууд.
  Map<String, List<String>>? _fieldErrors;
  String? _generalError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AuthScaffold(
        title: 'Бүртгүүлэх',
        subtitle: 'Хэдхэн секунд. Дараа нь газраа хадгалж, үнэлж эхэлнэ.',
        footer: AuthFooter(
          question: 'Бүртгэлтэй юу?',
          action: 'Нэвтрэх',
          onTap: () => context.go(Routes.login),
        ),
        highlights: const [
          AuthHighlight(
            icon: Icons.bolt_rounded,
            label: 'Үнэгүй',
            color: Color(0xFF5B3A9E),
          ),
          AuthHighlight(
            icon: Icons.lock_outline_rounded,
            label: 'Мэдээлэл нууц',
            color: AppTheme.brandBlue,
          ),
          AuthHighlight(
            icon: Icons.schedule_rounded,
            label: 'Хэдхэн секунд',
            color: AppTheme.brandGreen,
          ),
        ],
        children: [
          AuthField(
            label: 'Нэр',
            hint: 'Таныг хэн гэж дуудах вэ?',
            icon: Icons.person_outline_rounded,
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
          ),
          AuthField(
            label: 'И-мэйл',
            hint: 'name@example.com',
            icon: Icons.alternate_email_rounded,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            errorText: _fieldErrors?['email']?.first,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'И-мэйлээ оруулна уу';
              if (!text.contains('@')) return 'И-мэйл буруу байна';
              return null;
            },
          ),
          AuthField(
            label: 'Нууц үг',
            helper: 'Дор хаяж 8 тэмдэгт',
            icon: Icons.lock_outline_rounded,
            controller: _passwordController,
            obscure: _obscure,
            autofillHints: const [AutofillHints.newPassword],
            errorText: _fieldErrors?['password']?.first,
            suffix: ObscureToggle(
              obscured: _obscure,
              onToggle: () => setState(() => _obscure = !_obscure),
            ),
            validator: (value) =>
                (value?.length ?? 0) < 8 ? 'Дор хаяж 8 тэмдэгт' : null,
          ),
          AuthField(
            label: 'Нууц үг давтах',
            icon: Icons.lock_outline_rounded,
            controller: _confirmController,
            obscure: _obscure,
            errorText: _fieldErrors?['password_confirm']?.first,
            validator: (value) => value != _passwordController.text
                ? 'Нууц үг таарахгүй байна'
                : null,
            onSubmitted: (_) => _submit(),
          ),

          if (_generalError != null) AuthAlert(message: _generalError!),

          const SizedBox(height: 4),
          AuthSubmitButton(
            label: 'Бүртгүүлэх',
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
      _fieldErrors = null;
      _generalError = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            passwordConfirm: _confirmController.text,
            displayName: _nameController.text.trim(),
          );
      if (!mounted) return;
      context.go(Routes.home);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fieldErrors;
        _generalError = e.fieldErrors == null ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
