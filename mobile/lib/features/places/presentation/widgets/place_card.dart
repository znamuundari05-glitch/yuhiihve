import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../data/models/place.dart';

/// Жагсаалтад харагдах газрын карт.
///
/// Зураг давамгайлсан, зөөлөн сүүдэртэй, хүрээгүй — тухтай мэдрэмж.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    super.key,
    required this.place,
    this.onTap,
    this.onFavoriteTap,
    this.showRank = false,
    this.fillHeight = false,
  });

  final Place place;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  /// Рэнкийн жагсаалтад байрлалын дугаар харуулах эсэх.
  final bool showRank;

  /// Өндөр нь хязгаарлагдсан саванд (нүүр хуудасны карусель) байрлах үед
  /// `true` болгоно: зураг үлдсэн зайг эзэлж агшина. Ингэснээр текст томрох
  /// үед ч карт давж гарахгүй.
  ///
  /// Босоо жагсаалтад (өндөр нь хязгааргүй) `false` байх ёстой — эс бөгөөс
  /// Expanded нь хязгааргүй өндөрт унана.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final image = _Cover(
      place: place,
      onFavoriteTap: onFavoriteTap,
      height: fillHeight ? null : 184,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (fillHeight) Expanded(child: image) else image,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: _Details(place: place, showRank: showRank),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Зураг ба түүн дээрх тэмдгүүд
// ---------------------------------------------------------------------------

class _Cover extends StatelessWidget {
  const _Cover({required this.place, this.onFavoriteTap, this.height});

  final Place place;
  final VoidCallback? onFavoriteTap;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (place.coverImage != null)
            AppNetworkImage(url: place.coverImage!)
          else
            _placeholder(theme),

          // Доод талын бараан налалт — цагаан тэмдэг уншигдахуйц болгоно
          const _BottomScrim(),

          Positioned(
            top: 10,
            left: 10,
            child: Row(
              children: [
                if (place.isFeatured) ...[
                  const _Pill(
                    label: 'Онцлох',
                    color: AppTheme.brandAmber,
                    onColor: AppTheme.onAmber,
                    icon: Icons.star_rounded,
                  ),
                  const SizedBox(width: 6),
                ],
                if (place.isOpenNow)
                  _Pill(
                    label: 'Нээлттэй',
                    color: AppTheme.open(context),
                    onColor: Colors.white,
                    icon: Icons.schedule_rounded,
                  ),
              ],
            ),
          ),

          Positioned(
            top: 6,
            right: 6,
            child: _FavoriteButton(
              isFavorited: place.isFavorited,
              onTap: onFavoriteTap,
            ),
          ),

          if (place.distanceKm != null)
            Positioned(
              bottom: 10,
              right: 12,
              child: Row(
                children: [
                  const Icon(
                    Icons.near_me_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    place.distanceLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _placeholder(ThemeData theme) {
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.restaurant_rounded,
        size: 44,
        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
      ),
    );
  }
}

class _BottomScrim extends StatelessWidget {
  const _BottomScrim();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.center,
          colors: [Color(0x66000000), Color(0x00000000)],
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorited, this.onTap});

  final bool isFavorited;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            isFavorited
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            size: 20,
            color: isFavorited ? const Color(0xFFFF6B6B) : Colors.white,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Зургийн доорх мэдээлэл
// ---------------------------------------------------------------------------

class _Details extends StatelessWidget {
  const _Details({required this.place, required this.showRank});

  final Place place;
  final bool showRank;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showRank && place.rank != null) ...[
              _RankBadge(rank: place.rank!),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                place.name,
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (place.isVerified)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2),
                child: Icon(
                  Icons.verified_rounded,
                  size: 17,
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),

        const SizedBox(height: 7),

        Row(
          children: [
            const Icon(Icons.star_rounded, size: 17, color: AppTheme.star),
            const SizedBox(width: 3),
            Text(
              place.ratingLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (place.ratingCount > 0)
              Text('  ${place.ratingCount}', style: theme.textTheme.bodySmall),
            _dot(theme),
            Text(
              place.priceLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (place.category.isNotEmpty) ...[
              _dot(theme),
              Flexible(
                child: Text(
                  place.category,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),

        if (place.district.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.place_rounded,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  place.district,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dot(ThemeData theme) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 7),
    child: Text(
      '·',
      style: TextStyle(color: theme.colorScheme.outline, fontSize: 13),
    ),
  );
}

// ---------------------------------------------------------------------------
// Жижиг хэсгүүд
// ---------------------------------------------------------------------------

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.onColor,
    this.icon,
  });

  final String label;
  final Color color;

  /// Дэвсгэр өнгөнд тохирох текстийн өнгө. Шар дээр цагаан текст
  /// уншигдахгүй (1.62:1) тул үүнийг дуудагч нь зориудаар өгнө.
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
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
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

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Эхний гурав медалийн өнгөтэй. Гурвуулаа цайвар тул дээр нь ХАР текст
    // тавина — алтан дээр цагаан текст ердөө 2.1:1 бөгөөд уншигдахгүй.
    final color = switch (rank) {
      1 => AppTheme.brandAmber,
      2 => const Color(0xFFC3C8D0),
      3 => const Color(0xFFD9A066),
      _ => theme.colorScheme.surfaceContainerHighest,
    };
    final onColor = rank <= 3
        ? AppTheme.onAmber
        : theme.colorScheme.onSurfaceVariant;

    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$rank',
        style: TextStyle(
          color: onColor,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}
