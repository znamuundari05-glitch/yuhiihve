import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../reviews/presentation/providers/review_providers.dart';
import '../../../reviews/presentation/widgets/review_list.dart';

/// Профайл — дээрээ хавтангийн сүлжээ, доор нь бичсэн үнэлгээнүүд.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Профайл')),
        body: EmptyView(
          icon: Icons.person_outline,
          message:
              'Нэвтэрч орвол хадгалсан газар,\nүнэлгээгээ харах боломжтой.',
          action: FilledButton(
            onPressed: () => context.push(Routes.login),
            child: const Text('Нэвтрэх'),
          ),
        ),
      );
    }

    final myReviews = ref.watch(myReviewsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myReviewsProvider),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Профайл',
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.logout_rounded,
                      tooltip: 'Гарах',
                      onTap: () => _confirmLogout(context, ref),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: Gap.lg),

            // --- Хэрэглэгчийн карт ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: _UserCard(
                name: user.displayName,
                email: user.email,
                initials: user.initials,
                avatar: user.avatar,
                isVerified: user.isVerified,
              ),
            ),

            const SizedBox(height: Gap.md),

            // --- Өнгөт хавтангууд ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: Row(
                children: [
                  Expanded(
                    child: _BentoTile(
                      title: 'Миний үнэлгээ',
                      subtitle: '${user.reviewCount} бичсэн',
                      icon: Icons.star_rounded,
                      background: AppTheme.brandAmber,
                      foreground: AppTheme.onAmber,
                      onTap: null,
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: _BentoTile(
                      title: 'Хадгалсан',
                      subtitle: 'Миний жагсаалтууд',
                      icon: Icons.bookmark_rounded,
                      background: AppTheme.ink,
                      foreground: Colors.white,
                      onTap: () => context.go(Routes.favorites),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: Gap.md),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: Row(
                children: [
                  Expanded(
                    child: _BentoTile(
                      title: 'Одоо нээлттэй',
                      subtitle: 'Яг одоо ажиллаж буй',
                      icon: Icons.schedule_rounded,
                      background: AppTheme.brandGreen,
                      foreground: Colors.white,
                      onTap: () => context.push(Routes.openNow),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: _BentoTile(
                      title: 'Шилдэг газрууд',
                      subtitle: 'Гарын авлага',
                      icon: Icons.workspace_premium_rounded,
                      background: AppTheme.indigo,
                      foreground: Colors.white,
                      onTap: () => context.push(Routes.ranking),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: Gap.md),

            // --- Газар санал болгох ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: _ActionRowCard(
                title: 'Шинэ газар санал болгох',
                subtitle: 'Дутуу байгаа газрыг бидэнд мэдэгдээрэй',
                icon: Icons.add_business_rounded,
                onTap: () => context.push(Routes.suggestPlace),
              ),
            ),

            if (user.bio.isNotEmpty) ...[
              const SizedBox(height: Gap.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Text(user.bio, style: theme.textTheme.bodyMedium),
                ),
              ),
            ],

            // --- Үнэлгээнүүд ---
            const Padding(
              padding: EdgeInsets.fromLTRB(Gap.md, Gap.xl, Gap.md, Gap.md),
              child: BulletHeading(title: 'Миний үнэлгээнүүд'),
            ),

            myReviews.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(Gap.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => ErrorView(
                message: 'Үнэлгээ ачаалж чадсангүй.',
                onRetry: () => ref.invalidate(myReviewsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: Gap.lg),
                    child: EmptyView(
                      icon: Icons.rate_review_outlined,
                      message: 'Та одоогоор үнэлгээ бичээгүй байна.',
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final review in items)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Gap.md,
                          0,
                          Gap.md,
                          Gap.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (review.placeName.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Gap.xs),
                                child: InkWell(
                                  onTap: () => context.push(
                                    Routes.place(review.placeSlug),
                                  ),
                                  child: Text(
                                    review.placeName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ReviewTile(review: review),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),

            const SizedBox(height: Gap.xl),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Гарах уу?'),
        content: const Text('Та бүртгэлээсээ гарахдаа итгэлтэй байна уу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Гарах'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go(Routes.home);
    }
  }
}

// ---------------------------------------------------------------------------
// Хэсгүүд
// ---------------------------------------------------------------------------

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.name,
    required this.email,
    required this.initials,
    required this.avatar,
    required this.isVerified,
  });

  final String name;
  final String email;
  final String initials;
  final String? avatar;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            backgroundImage: avatar != null ? NetworkImage(avatar!) : null,
            child: avatar == null
                ? Text(
                    initials,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: Gap.xs),
                      Icon(
                        Icons.verified_rounded,
                        size: 17,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Өнгөт дөрвөлжин хавтан.
///
/// `foreground`-ыг дуудагч нь зориудаар өгнө: шар дээр цагаан текст
/// уншигдахгүй (1.62:1) тул тэнд бараан өнгө дамжуулна.
class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 104,
          padding: const EdgeInsets.all(14),
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: foreground),
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: foreground,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: foreground.withValues(alpha: 0.72),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRowCard extends StatelessWidget {
  const _ActionRowCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: theme.colorScheme.onPrimary),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
