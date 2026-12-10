import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Дэлгэц бүрт давтагдах жижиг хэсгүүд.
///
/// MonLok-ийн хэв маягийн гол гурван элемент энд төвлөрнө:
///   • `TonalPill`     — өнгөт дэвсгэртэй шүүлтүүрийн товч
///   • `SelectChip`    — сонгогдвол бараан болдог chip
///   • `SearchPillBar` — бөөрөнхий том хайлтын мөр

// ---------------------------------------------------------------------------
// Өнгөт шүүлтүүрийн pill
// ---------------------------------------------------------------------------

/// Pill-ийн өнгөний багц: дэвсгэр, хүрээ, текст.
///
/// Текстийн өнгө бүр өөрийн дэвсгэр дээрээ 4.5:1-ээс дээш байхаар сонгогдсон
/// (ногоон 6.01 · цэнхэр 5.69 · улаан 5.48 · шар дээр хар 12+).
class PillTone {
  const PillTone._(this.bg, this.border, this.fg);

  final Color bg;
  final Color border;
  final Color fg;

  static const green = PillTone._(
    Color(0xFFEAF6EE),
    Color(0xFFA8D5B5),
    Color(0xFF0C6B31),
  );
  static const blue = PillTone._(
    Color(0xFFEFF5FE),
    Color(0xFFAECBF2),
    Color(0xFF0A5FBF),
  );
  static const rose = PillTone._(
    Color(0xFFFDEEEE),
    Color(0xFFF0B4B6),
    Color(0xFFB52E33),
  );

  /// Шар дэвсгэр дээр шар текст уншигдахгүй тул текст нь бараан.
  static const amber = PillTone._(
    Color(0xFFFFF6E0),
    Color(0xFFF0D48A),
    AppTheme.ink,
  );

  /// Хар горимд pill-үүд тунгалаг болж, текст нь цайвар болно.
  PillTone forBrightness(Brightness brightness) {
    if (brightness == Brightness.light) return this;
    return PillTone._(
      fg.withValues(alpha: 0.16),
      fg.withValues(alpha: 0.42),
      Color.lerp(fg, Colors.white, 0.62)!,
    );
  }
}

/// Өнгөт дэвсгэртэй, хүрээтэй шүүлтүүрийн товч.
///
/// `iconColor` нь зөвхөн од гэх мэт дүүргэлтэнд — текст нь үргэлж `tone.fg`.
class TonalPill extends StatelessWidget {
  const TonalPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.iconColor,
    this.onTap,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = tone.forBrightness(Theme.of(context).brightness);

    return Material(
      color: t.bg,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: t.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: iconColor ?? t.fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: t.fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Сонголтын chip
// ---------------------------------------------------------------------------

/// Сонгогдвол бараан дэвсгэртэй болдог chip.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Икон биш, өөр жижиг виджет (жишээ нь ногоон цэг).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = selected ? scheme.onSurface : scheme.surface;
    final fg = selected ? scheme.surface : scheme.onSurface;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected ? scheme.onSurface : scheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 6),
              ] else if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip дотор харуулах жижиг дугуй цэг (нээлттэй төлөвийн тэмдэг).
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ---------------------------------------------------------------------------
// Хайлтын мөр
// ---------------------------------------------------------------------------

/// Бөөрөнхий том хайлтын мөр. `onTap` өгвөл зөвхөн товшигдох хэлбэр болно.
class SearchPillBar extends StatelessWidget {
  const SearchPillBar({
    super.key,
    required this.hint,
    this.onTap,
    this.controller,
    this.onChanged,
    this.onClear,
    this.autofocus = false,
    this.trailing,
  });

  final String hint;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final bool autofocus;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final content = Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 21, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: onTap != null
                ? Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : TextField(
                    controller: controller,
                    onChanged: onChanged,
                    autofocus: autofocus,
                    textInputAction: TextInputAction.search,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: hint,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: Icon(
                Icons.cancel_rounded,
                size: 19,
                color: scheme.onSurfaceVariant,
              ),
              tooltip: 'Цэвэрлэх',
            ),
          if (trailing != null) ...[const SizedBox(width: 4), trailing!],
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

// ---------------------------------------------------------------------------
// Гарчиг ба тэмдэглэгээ
// ---------------------------------------------------------------------------

/// "• Таны жагсаалтууд" хэлбэрийн хэсгийн гарчиг.
class BulletHeading extends StatelessWidget {
  const BulletHeading({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          '\u2022  ',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(title, style: theme.textTheme.titleSmall),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '($count)',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Жижиг, тарсан үсэгтэй дээд гарчиг — "ГАРЫН АВЛАГА".
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
        color: color ?? theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Зураг дээр тавих жижиг тэмдэг.
///
/// `onColor`-ыг дуудагч нь зориудаар өгнө: шар дээр цагаан текст
/// уншигдахгүй (1.62:1).
class BadgePill extends StatelessWidget {
  const BadgePill({
    super.key,
    required this.label,
    required this.color,
    required this.onColor,
    this.icon,
  });

  final String label;
  final Color color;
  final Color onColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: onColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: onColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Дугуй товч — нүүр хуудасны баруун дээд булан гэх мэт.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  /// `true` бол бараан дэвсгэртэй.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: filled ? scheme.onSurface : scheme.surface,
      shape: CircleBorder(
        side: filled
            ? BorderSide.none
            : BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        iconSize: 20,
        icon: Icon(
          icon,
          color: filled ? scheme.surface : scheme.onSurface,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ангиллын өнгө
// ---------------------------------------------------------------------------

/// Ангилал бүрийн өнгөний багц.
///
/// `tint` нь сонгогдоогүй хавтангийн дэвсгэр, `solid` нь сонгогдсон үеийнх.
/// Текст ба икон нь `tint` дээр `solid`-оор, `solid` дээр цагаанаар гарна —
/// бүх хослол 4.5:1-ээс дээш шалгагдсан:
///
///   улбар шар 5.34 · бор 8.00 · ягаан-хөх 8.24 · улаан 6.17
///   алтан-бор 5.98 · ягаан 6.36 · цэнхэр 6.24 · саарал 8.30
class CategoryTone {
  const CategoryTone._(this.tint, this.solid);

  /// Сонгогдоогүй хавтангийн цайвар дэвсгэр.
  final Color tint;

  /// Сонгогдсон хавтангийн дүүргэлт, мөн tint дээрх текст/иконы өнгө.
  final Color solid;

  static const _blue = CategoryTone._(Color(0xFFEFF5FE), Color(0xFF0A5FBF));
  static const _orange = CategoryTone._(Color(0xFFFBF0E8), Color(0xFFB04E0F));
  static const _brown = CategoryTone._(Color(0xFFF4EDE6), Color(0xFF6B4A2F));
  static const _violet = CategoryTone._(Color(0xFFF1ECFA), Color(0xFF5B3A9E));
  static const _red = CategoryTone._(Color(0xFFFDEEEE), Color(0xFFB52E33));
  static const _gold = CategoryTone._(Color(0xFFFBF3E0), Color(0xFF8A5A00));
  static const _pink = CategoryTone._(Color(0xFFFBECF4), Color(0xFFA8306E));
  static const _slate = CategoryTone._(Color(0xFFEEF1F4), Color(0xFF41505F));

  /// Backend-ийн icon нэрээр өнгийг нь сонгоно. Танихгүй бол саарал.
  static CategoryTone forIcon(String icon) => const <String, CategoryTone>{
    'restaurant': _orange,
    'local_cafe': _brown,
    'sports_bar': _violet,
    'favorite': _red,
    'outdoor_grill': _gold,
    'cake': _pink,
    'nightlife': _violet,
    'spa': _pink,
    'fitness_center': _blue,
    'local_pharmacy': _red,
    'mic': _violet,
  }[icon] ?? _slate;

  /// "Бүгд" хавтангийнх.
  static const all = _blue;

  /// Хар горимд цайвар дэвсгэр нүд гялбуулдаг тул тунгалаг болгоно.
  CategoryTone forBrightness(Brightness brightness) {
    if (brightness == Brightness.light) return this;
    return CategoryTone._(
      solid.withValues(alpha: 0.20),
      Color.lerp(solid, Colors.white, 0.58)!,
    );
  }

  /// Эзлэхүүн мэдрүүлэх градиент: дээрээс гэрэлтэй, доошоо гүнзгий.
  ///
  /// Нэг өнгөөр дүүргэсэн хавтан хавтгай харагддаг. Дээд талыг нь цайруулж,
  /// доод талыг нь бараандуулахад гэрэл дээрээс тусч буй мэт уншигдана.
  /// `muted` нь сонгогдоогүй хавтангийнх — арай намуухан.
  LinearGradient surfaceGradient({bool muted = false}) {
    final base = muted ? Color.lerp(solid, Colors.white, 0.18)! : solid;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(base, Colors.white, 0.22)!,
        base,
        Color.lerp(base, Colors.black, 0.16)!,
      ],
      stops: const [0, 0.55, 1],
    );
  }

  /// Хавтангийн доорх өнгөт сүүдэр — саарал сүүдрээс илүү амьд.
  Color shadowColor(bool strong) =>
      solid.withValues(alpha: strong ? 0.42 : 0.26);
}

/// Дарахад доошоо суудаг өнгөт гадаргуу.
///
/// Ангиллын хавтан, chip хоёр ижил эффект хуваалцана: градиент дүүргэлт,
/// доорх өнгөт сүүдэр, дээд талын гэрэлтэй зураас, дарахад 2px доошилж
/// сүүдэр нь намсах. Энэ нь товчийг жинхэнэ дарж буй мэт мэдрүүлнэ.
class _PressableSurface extends StatefulWidget {
  const _PressableSurface({
    required this.tone,
    required this.selected,
    required this.radius,
    required this.onTap,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final CategoryTone tone;
  final bool selected;
  final double radius;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  State<_PressableSurface> createState() => _PressableSurfaceState();
}

class _PressableSurfaceState extends State<_PressableSurface> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone.forBrightness(Theme.of(context).brightness);
    final radius = BorderRadius.circular(widget.radius);
    final lifted = widget.selected && !_down;

    return GestureDetector(
      onTapDown: (_) => _setDown(true),
      onTapUp: (_) => _setDown(false),
      onTapCancel: () => _setDown(false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        decoration: BoxDecoration(
          gradient: tone.surfaceGradient(muted: !widget.selected),
          borderRadius: radius,
          border: Border.all(
            // Дээд ирмэг дээрх нимгэн цагаан зураас — гэрлийн тусгал.
            color: Colors.white.withValues(alpha: widget.selected ? 0.42 : 0.24),
          ),
          boxShadow: [
            BoxShadow(
              color: tone.shadowColor(lifted),
              blurRadius: _down ? 6 : (lifted ? 18 : 12),
              offset: Offset(0, _down ? 2 : (lifted ? 7 : 5)),
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // Дээд хагасын гэрэлтүүлэг — гадаргууг гүдгэр харагдуулна.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.20),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                      stops: const [0, 0.5],
                    ),
                  ),
                ),
              ),
              Padding(padding: widget.padding, child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Бүх өнгөт гадаргуун дээрх бичиг, икон — цагаан, бага зэрэг сүүдэртэй.
const _onToneShadows = <Shadow>[
  Shadow(color: Color(0x4D000000), blurRadius: 3, offset: Offset(0, 1)),
];

/// Өнгөт ангиллын хавтан — ангиллын дэлгэцийн сүлжээнд.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final CategoryTone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PressableSurface(
      tone: tone,
      selected: selected,
      radius: 18,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 25, color: Colors.white, shadows: _onToneShadows),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                shadows: _onToneShadows,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Өнгөт ангиллын chip — хэвтээ мөрөнд.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final CategoryTone tone;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return _PressableSurface(
      tone: tone,
      selected: selected,
      radius: 30,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white, shadows: _onToneShadows),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              shadows: _onToneShadows,
            ),
          ),
        ],
      ),
    );
  }
}

/// Backend-ээс ирсэн ангиллын icon нэрийг Flutter-ийн IconData руу хөрвүүлнэ.
IconData categoryIcon(String name) => const <String, IconData>{
  'restaurant': Icons.restaurant_rounded,
  'local_cafe': Icons.local_cafe_rounded,
  'sports_bar': Icons.sports_bar_rounded,
  'favorite': Icons.favorite_rounded,
  'outdoor_grill': Icons.outdoor_grill_rounded,
  'cake': Icons.cake_rounded,
  'nightlife': Icons.nightlife_rounded,
  'spa': Icons.spa_rounded,
  'fitness_center': Icons.fitness_center_rounded,
  'local_pharmacy': Icons.local_pharmacy_rounded,
  'mic': Icons.mic_rounded,
}[name] ?? Icons.place_rounded;
