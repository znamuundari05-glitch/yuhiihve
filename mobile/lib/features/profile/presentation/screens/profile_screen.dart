import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../reviews/presentation/providers/review_providers.dart';
import '../../../reviews/presentation/widgets/review_list.dart';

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
      appBar: AppBar(
        title: const Text('Профайл'),
        actions: [
          IconButton(
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            tooltip: 'Гарах',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundImage: user.avatar != null
                    ? NetworkImage(user.avatar!)
                    : null,
                child: user.avatar == null
                    ? Text(
                        user.initials,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.displayName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (user.isVerified) ...[
                          const SizedBox(width: Gap.xs),
                          Icon(
                            Icons.verified,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      user.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Gap.xs),
                    Text(
                      '${user.reviewCount} үнэлгээ',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (user.bio.isNotEmpty) ...[
            const SizedBox(height: Gap.md),
            Text(user.bio, style: theme.textTheme.bodyMedium),
          ],

          const SizedBox(height: Gap.lg),
          const Divider(),

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Хадгалсан газрууд'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(Routes.favorites),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.add_business_outlined),
            title: const Text('Шинэ газар санал болгох'),
            subtitle: const Text('Дутуу байгаа газрыг бидэнд мэдэгдээрэй'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Энэ хэсэг удахгүй нэмэгдэнэ.')),
            ),
          ),

          const Divider(),
          const SizedBox(height: Gap.md),
          Text(
            'Миний үнэлгээнүүд',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Gap.sm),

          myReviews.when(
            loading: () => const Center(child: CircularProgressIndicator()),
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
                      padding: const EdgeInsets.only(bottom: Gap.md),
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
                                    fontWeight: FontWeight.w700,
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
        ],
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
