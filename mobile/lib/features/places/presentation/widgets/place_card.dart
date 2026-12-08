import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../data/models/place.dart';

/// Жагсаалтад харагдах газрын карт.
///
/// Бүтэц нь MonLok-ийнхтэй адил: дээр нь зураг, доор нь нэр ба хадгалах товч,
/// ангилал, үнэлгээ ба зай, хамгийн доор нь үйлдлийн мөр.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    super.key,
    required this.place,
    this.onTap,
    this.onFavoriteTap,
    this.onMapTap,
    this.showRank = false,
    this.fillHeight = false,
    this.showActions = false,
  });

  final Place place;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onMapTap;

  /// Рэнкийн жагсаалтад байрлалын дугаар харуулах эсэх.
  final bool showRank;

  /// Өндөр нь хязгаарлагдсан саванд (нүүр хуудасны карусель) байрлах үед
  /// `true` болгоно: зураг үлдсэн зайг эзэлж агшина. Ингэснээр текст томрох
  /// үед ч карт давж гарахгүй.
  ///
  /// Босоо жагсаалтад (өндөр нь хязгааргүй) `false` байх ёстой — эс бөгөөс
  /// Expanded нь хязгааргүй өндөрт унана.
  final bool fillHeight;

  /// Доод талын "Газрын зураг · Залгах · Хуваалцах" мөрийг харуулах эсэх.
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final image = _Cover(place: place, height: fillHeight ? null : 182);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  13,
                  16,
                  showActions ? 10 : 15,
                ),
                child: _Details(
                  place: place,
                  showRank: showRank,
                  onFavoriteTap: onFavoriteTap,
                ),
              ),
              if (showActions) ...[
                const Divider(height: 1),
                _ActionRow(place: place, onMapTap: onMapTap),
              ],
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
  const _Cover({required this.place, this.height});

  final Place place;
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

          Positioned(
            top: 10,
            left: 10,
            child: Row(
              children: [
                if (place.isFeatured) ...[
                  const BadgePill(
                    label: 'Онцлох',
                    color: AppTheme.brandAmber,
                    onColor: AppTheme.onAmber,
                    icon: Icons.star_rounded,
                  ),
                  const SizedBox(width: 6),
                ],
                if (place.isOpenNow)
                  BadgePill(
                    label: 'Нээлттэй',
                    color: AppTheme.open(context),
                    onColor: Colors.white,
                    icon: Icons.schedule_rounded,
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

// ---------------------------------------------------------------------------
// Зургийн доорх мэдээлэл
// ---------------------------------------------------------------------------

class _Details extends StatelessWidget {
  const _Details({
    required this.place,
    required this.showRank,
    this.onFavoriteTap,
  });

  final Place place;
  final bool showRank;
  final VoidCallback? onFavoriteTap;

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
            if (onFavoriteTap != null)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: _BookmarkButton(
                  isSaved: place.isFavorited,
                  onTap: onFavoriteTap!,
                ),
              ),
          ],
        ),

        if (place.category.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            place.category,
            style: theme.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],

        const SizedBox(height: 8),

        // Үнэлгээний мөр. Үнэлгээний тоо ба баруун талын зай/дүүрэг нь
        // `Flexible` — нарийн дэлгэц дээр эдгээр нь богиносож мөрийг
        // давахаас сэргийлнэ.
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
              Flexible(
                child: Text(
                  ' (${place.ratingCount})',
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            _dot(theme),
            Text(
              place.priceLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            if (place.distanceKm != null) ...[
              Icon(
                Icons.near_me_rounded,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  place.distanceLabel,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ] else if (place.district.isNotEmpty) ...[
              Icon(
                Icons.place_rounded,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  place.district,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _dot(ThemeData theme) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 7),
    child: Text(
      '\u00B7',
      style: TextStyle(color: theme.colorScheme.outline, fontSize: 13),
    ),
  );
}

// ---------------------------------------------------------------------------
// Үйлдлийн мөр
// ---------------------------------------------------------------------------

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.place, this.onMapTap});

  final Place place;
  final VoidCallback? onMapTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              icon: Icons.map_outlined,
              label: 'Газрын зураг',
              onTap: onMapTap,
            ),
          ),
          Expanded(
            child: _ActionButton(
              icon: Icons.star_outline_rounded,
              label: place.ratingCount == 0
                  ? 'Үнэлгээ алга'
                  : '${place.ratingCount} үнэлгээ',
              onTap: null,
            ),
          ),
          Expanded(
            child: _ActionButton(
              icon: Icons.bookmark_border_rounded,
              label: '${place.favoriteCount} хадгалсан',
              onTap: null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = onTap == null
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Жижиг хэсгүүд
// ---------------------------------------------------------------------------

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton({required this.isSaved, required this.onTap});

  final bool isSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: 21,
          color: isSaved ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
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
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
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

// ---------------------------------------------------------------------------
// Нягт хэлбэр — хэвтээ хэсэг ба хадгалсан жагсаалтад
// ---------------------------------------------------------------------------

/// Зөвхөн зураг, нэр, ангилал, үнэлгээтэй нарийн карт.
class PlaceTile extends StatelessWidget {
  const PlaceTile({
    super.key,
    required this.place,
    this.onTap,
    this.width = 168,
  });

  final Place place;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 118,
                width: double.infinity,
                child: place.coverImage != null
                    ? AppNetworkImage(url: place.coverImage!)
                    : ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.restaurant_rounded,
                          size: 30,
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.35),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              place.name,
              style: theme.textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 14, color: AppTheme.star),
                const SizedBox(width: 2),
                Text(
                  place.ratingLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (place.category.isNotEmpty) ...[
                  Text(
                    '  \u00B7  ',
                    style: TextStyle(
                      color: theme.colorScheme.outline,
                      fontSize: 11,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      place.category,
                      style: theme.textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Хэвтээ мөр хэлбэрийн карт — хадгалсан газрууд, хайлтын үр дүнд.
class PlaceRow extends StatelessWidget {
  const PlaceRow({
    super.key,
    required this.place,
    this.onTap,
    this.trailing,
    this.subtitle,
  });

  final Place place;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: place.coverImage != null
                        ? AppNetworkImage(url: place.coverImage!)
                        : ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              Icons.restaurant_rounded,
                              size: 24,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        place.name,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle ??
                            [
                              if (place.category.isNotEmpty) place.category,
                              if (place.district.isNotEmpty) place.district,
                            ].join(', '),
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
