import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../reviews/presentation/widgets/review_list.dart';
import '../../data/models/place.dart';
import '../providers/place_providers.dart';

class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(placeDetailProvider(slug));

    return Scaffold(
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: ErrorView(
            message: 'Энэ газрын мэдээлэл ачаалагдсангүй.',
            onRetry: () => ref.invalidate(placeDetailProvider(slug)),
          ),
        ),
        data: (data) => _Content(detail: data, slug: slug),
      ),
      floatingActionButton: detail.hasValue
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.writeReview(slug)),
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Үнэлгээ өгөх'),
            )
          : null,
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.detail, required this.slug});

  final PlaceDetail detail;
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final place = detail.place;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 280,
          pinned: true,
          backgroundColor: theme.colorScheme.surface,
          // Зураг дээрх товчнууд: бараан тунгалаг дугуй дотор цагаан икон —
          // цайвар зураг дээр ч уншигдана.
          leading: Padding(
            padding: const EdgeInsets.all(7),
            child: _GlassButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Буцах',
              onTap: () => context.canPop()
                  ? context.pop()
                  : context.go(Routes.home),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.all(7),
              child: _GlassButton(
                icon: place.isFavorited
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: place.isFavorited ? 'Хадгалсан' : 'Хадгалах',
                onTap: () => _toggleFavorite(context, ref),
              ),
            ),
            // Зөвхөн өөрийн нэмсэн газар дээр гарна.
            if (place.canEdit)
              Padding(
                padding: const EdgeInsets.all(7),
                child: _GlassButton(
                  icon: Icons.more_vert_rounded,
                  tooltip: 'Засах, устгах',
                  onTap: () => _openOwnerMenu(context, ref),
                ),
              ),
            const SizedBox(width: 4),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                _Gallery(photos: detail.photos, cover: place.coverImage),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Color(0x59000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.all(Gap.md),
          sliver: SliverList.list(
            children: [
              // --- Нэр ба үнэлгээ ---
              Row(
                children: [
                  Expanded(
                    child: Text(
                      place.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (place.isVerified)
                    Icon(Icons.verified, color: theme.colorScheme.primary),
                ],
              ),
              if (detail.nameEn.isNotEmpty)
                Text(
                  detail.nameEn,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),

              const SizedBox(height: Gap.sm),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: AppTheme.star,
                    size: 22,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    place.ratingLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '  (${place.ratingCount} үнэлгээ)',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: Gap.md),
                  Text(place.priceLabel, style: theme.textTheme.titleSmall),
                ],
              ),

              const SizedBox(height: Gap.md),
              Row(
                children: [
                  _StatusPill(isOpen: detail.isOpenNow),
                  const SizedBox(width: Gap.sm),
                  Flexible(
                    child: Text(
                      '${place.category} · ${place.district}',
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              if (detail.description.isNotEmpty) ...[
                const SizedBox(height: Gap.lg),
                Text(detail.description, style: theme.textTheme.bodyMedium),
              ],

              // --- Холбоо барих үйлдлүүд ---
              const SizedBox(height: Gap.lg),
              _ActionRow(detail: detail),

              // --- Онцлогууд ---
              if (detail.amenities.isNotEmpty) ...[
                const SizedBox(height: Gap.lg),
                _SectionTitle('Онцлог'),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final amenity in detail.amenities)
                      Chip(label: Text(amenity)),
                  ],
                ),
              ],

              // --- Цагийн хуваарь ---
              if (detail.openingHours.isNotEmpty) ...[
                const SizedBox(height: Gap.lg),
                _SectionTitle('Цагийн хуваарь'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.md,
                      vertical: Gap.sm,
                    ),
                    child: Column(
                      children: [
                        for (final hour in detail.openingHours)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(hour.weekdayName),
                                Text(
                                  hour.label,
                                  style: TextStyle(
                                    color: hour.isClosed
                                        ? theme.colorScheme.error
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              // --- Хаяг ---
              const SizedBox(height: Gap.lg),
              _SectionTitle('Байршил'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(place.address),
                  subtitle: Text('${place.district}, Улаанбаатар'),
                  trailing: const Icon(Icons.directions),
                  onTap: () => _openMap(place),
                ),
              ),

              // --- Үнэлгээнүүд ---
              const SizedBox(height: Gap.lg),
              _SectionTitle('Үнэлгээ (${place.ratingCount})'),
              ReviewList(placeSlug: slug),

              const SizedBox(height: 96),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _toggleFavorite(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(placeRepositoryProvider).toggleFavorite(slug);
      ref.invalidate(placeDetailProvider(slug));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Хадгалахын тулд нэвтэрнэ үү.')),
      );
    }
  }

  /// Өөрийн нэмсэн газрын засах / устгах цэс.
  Future<void> _openOwnerMenu(BuildContext context, WidgetRef ref) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Мэдээллийг засах'),
              subtitle: const Text('Нэр, хаяг, зураг нэмэх'),
              onTap: () => Navigator.pop(sheet, 'edit'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(sheet).colorScheme.error,
              ),
              title: Text(
                'Газрыг устгах',
                style: TextStyle(color: Theme.of(sheet).colorScheme.error),
              ),
              onTap: () => Navigator.pop(sheet, 'delete'),
            ),
            const SizedBox(height: Gap.sm),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;

    if (action == 'edit') {
      context.push(Routes.editPlace(slug));
      return;
    }
    await _confirmDelete(context, ref);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Газрыг устгах уу?'),
        content: const Text(
          'Энэ газар жагсаалт, хайлтаас алга болно. '
          'Сэргээхийн тулд админд хандана.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialog).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(placeRepositoryProvider).deletePlace(slug);
      // Жагсаалтууд хуучин бичлэгийг барьж үлдэхгүйн тулд бүгдийг шинэчилнэ.
      ref.invalidate(placeDetailProvider(slug));
      ref.invalidate(featuredPlacesProvider);
      ref.invalidate(trendingPlacesProvider);
      ref.read(placeListProvider.notifier).refresh();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Газар устлаа.')));
      context.go(Routes.home);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Устгаж чадсангүй. Дахин оролдоно уу.')),
      );
    }
  }

  Future<void> _openMap(Place place) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${place.latitude},${place.longitude}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.photos, this.cover});

  final List<String> photos;
  final String? cover;

  @override
  Widget build(BuildContext context) {
    final images = photos.isNotEmpty
        ? photos
        : (cover != null ? [cover!] : <String>[]);

    if (images.isEmpty) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.restaurant, size: 64),
      );
    }

    return PageView.builder(
      itemCount: images.length,
      itemBuilder: (context, index) => AppNetworkImage(url: images[index]),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isOpen});
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final color = isOpen
        ? AppTheme.open(context)
        : Theme.of(context).colorScheme.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isOpen ? 'Нээлттэй' : 'Хаалттай',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.detail});
  final PlaceDetail detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (detail.phone.isNotEmpty)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _launch('tel:${detail.phone}'),
              icon: const Icon(Icons.call),
              label: const Text('Залгах'),
            ),
          ),
        if (detail.phone.isNotEmpty && detail.website.isNotEmpty)
          const SizedBox(width: Gap.sm),
        if (detail.website.isNotEmpty)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _launch(detail.website),
              icon: const Icon(Icons.language),
              label: const Text('Вэб'),
            ),
          ),
      ],
    );
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

/// Хэсгийн гарчиг — Хадгалсан, Профайл хуудастай адил цэгтэй хэлбэр.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: BulletHeading(title: text),
    );
  }
}


/// Зураг дээр хөвөх дугуй товч.
///
/// Дэвсгэр нь бараан тунгалаг тул цагаан икон ямар ч зураг дээр уншигдана.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.42),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        iconSize: 20,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}
