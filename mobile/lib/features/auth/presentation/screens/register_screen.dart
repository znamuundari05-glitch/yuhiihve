import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Gap.lg),
          children: [
            Text(
              'Бүртгүүлэх',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: Gap.xl),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Нэр',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),

            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'И-мэйл',
                prefixIcon: const Icon(Icons.alternate_email),
                errorText: _fieldErrors?['email']?.first,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'И-мэйлээ оруулна уу';
                if (!text.contains('@')) return 'И-мэйл буруу байна';
                return null;
              },
            ),

            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Нууц үг',
                prefixIcon: const Icon(Icons.lock_outline),
                helperText: 'Дор хаяж 8 тэмдэгт',
                errorText: _fieldErrors?['password']?.first,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (value) {
                if ((value?.length ?? 0) < 8) return 'Дор хаяж 8 тэмдэгт';
                return null;
              },
            ),

            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _confirmController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Нууц үг давтах',
                prefixIcon: const Icon(Icons.lock_outline),
                errorText: _fieldErrors?['password_confirm']?.first,
              ),
              validator: (value) {
                if (value != _passwordController.text) {
                  return 'Нууц үг таарахгүй байна';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),

            if (_generalError != null) ...[
              const SizedBox(height: Gap.md),
              Text(
                _generalError!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],

            const SizedBox(height: Gap.lg),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Бүртгүүлэх'),
            ),

            const SizedBox(height: Gap.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Бүртгэлтэй юу?'),
                TextButton(
                  onPressed: () => context.go(Routes.login),
                  child: const Text('Нэвтрэх'),
                ),
              ],
            ),
          ],
        ),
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
