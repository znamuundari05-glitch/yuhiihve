import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Нэвтрэх / бүртгүүлэх хуудсуудын хуваалцсан хэсгүүд.
///
/// Зохиомж нь Bootstrap-ийн формтой адил: голлуулсан нарийн карт, талбар
/// бүрийн дээр тэмдэглэгээ, бүтэн өргөнтэй үндсэн товч, алдаа тусдаа
/// хайрцагт. (Bootstrap бол CSS сан — Flutter-ийн зурмал дэлгэцэд
/// нөлөөлдөггүй тул зөвхөн харагдах байдлыг нь давтав.)
///
/// Өнгө: дээд талд налалттай өнгөт туузан толгой, доор нь цагаан карт.

/// Толгойн налалтын өнгө.
const _heroGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0070DC), Color(0xFF5B3A9E), Color(0xFFB52E33)],
  stops: [0.0, 0.58, 1.0],
);

/// Голлуулсан, өргөн нь хязгаарлагдсан хуудасны хүрээ.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.footer,
    this.highlights = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final Widget footer;

  /// Толгой дор харагдах богино давуу талууд.
  final List<AuthHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // Толгойн налалт дэлгэцийн хамгийн дээд ирмэг хүртэл үргэлжилнэ.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          const _HeroBand(),
          ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(height: MediaQuery.of(context).padding.top + 58),
              const _BrandMark(),
              const SizedBox(height: Gap.lg),
              Center(
                child: ConstrainedBox(
                  // Өргөн дэлгэц дээр форм тэлж уншихад хүндрэхээс сэргийлнэ.
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.md,
                      0,
                      Gap.md,
                      Gap.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(Gap.lg),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x2B101828),
                                blurRadius: 28,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(title, style: theme.textTheme.headlineSmall),
                              const SizedBox(height: 6),
                              Text(subtitle, style: theme.textTheme.bodySmall),
                              const SizedBox(height: Gap.lg),
                              ...children,
                            ],
                          ),
                        ),
                        const SizedBox(height: Gap.md),
                        footer,
                        if (highlights.isNotEmpty) ...[
                          const SizedBox(height: Gap.lg),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: Gap.sm,
                            runSpacing: Gap.sm,
                            children: highlights,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Дэлгэцийн дээд хэсгийг дүүргэх өнгөт налалт.
class _HeroBand extends StatelessWidget {
  const _HeroBand();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        height: 240,
        decoration: const BoxDecoration(
          gradient: _heroGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.explore_rounded,
            size: 30,
            color: AppTheme.brandBlue,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Юу хийх вэ?',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Монголын шилдэг газрууд',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Картын доорх жижиг өнгөт тэмдэглэгээ — "Хадгалах", "Үнэлэх" гэх мэт.
class AuthHighlight extends StatelessWidget {
  const AuthHighlight({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;

  /// Икон ба текстийн өнгө. Цайвар дэвсгэр дээр 4.5:1-ээс дээш байх ёстой.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.6)! : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Дээрээ тэмдэглэгээтэй талбар — Bootstrap-ийн `form-label` + `form-control`.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.icon,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.errorText,
    this.validator,
    this.onSubmitted,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final IconData? icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final String? errorText;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  /// Олон мөрт талбар (тайлбар гэх мэт).
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            textCapitalization: textCapitalization,
            validator: validator,
            onFieldSubmitted: onSubmitted,
            maxLines: obscure ? 1 : maxLines,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: errorText,
              filled: true,
              fillColor: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF7F8FA),
              prefixIcon: icon == null
                  ? null
                  : Icon(icon, size: 20, color: theme.colorScheme.primary),
              suffixIcon: suffix,
              // Талбарууд картын булантай зохицохоор 12px — pill хэлбэр энд
              // хэт дугуй харагдана.
              border: _border(theme.colorScheme.outlineVariant),
              enabledBorder: _border(theme.colorScheme.outlineVariant),
              focusedBorder: _border(theme.colorScheme.primary, width: 1.6),
              errorBorder: _border(theme.colorScheme.error),
              focusedErrorBorder: _border(theme.colorScheme.error, width: 1.6),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Алдааны хайрцаг — Bootstrap-ийн `alert-danger`.
class AuthAlert extends StatelessWidget {
  const AuthAlert({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: Gap.md),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 19,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Бүтэн өргөнтэй үндсэн товч, ачаалж байх төлөвтэй.
///
/// Налалттай дэвсгэртэй — картын цагаан дунд нүд унах цэг болно.
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: busy ? null : _heroGradient,
        color: busy ? const Color(0xFF9AA2AE) : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: SizedBox(
            height: 54,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Картын доорх "Бүртгэлгүй юу? Бүртгүүлэх" мөр.
class AuthFooter extends StatelessWidget {
  const AuthFooter({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Row биш Wrap: нарийн дэлгэц дээр асуулт ба товч хоёр мөр болж буудаг,
    // нэг мөрөнд шахагдаж давахгүй.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: theme.textTheme.bodySmall),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Нууц үг харуулах/нуух товч.
class ObscureToggle extends StatelessWidget {
  const ObscureToggle({
    super.key,
    required this.obscured,
    required this.onToggle,
  });

  final bool obscured;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onToggle,
      tooltip: obscured ? 'Нууц үг харах' : 'Нууц үг нуух',
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        size: 20,
      ),
    );
  }
}
