import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/models/review.dart';
import '../providers/review_providers.dart';

/// Газрын дэлгэрэнгүй дэлгэц дэх үнэлгээний жагсаалт.
class ReviewList extends ConsumerWidget {
  const ReviewList({super.key, required this.placeSlug});

  final String placeSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(placeReviewsProvider(placeSlug));

    return reviews.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(Gap.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorView(
        message: 'Үнэлгээ ачаалж чадсангүй.',
        onRetry: () => ref.invalidate(placeReviewsProvider(placeSlug)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: Gap.lg),
            child: EmptyView(
              icon: Icons.reviews_outlined,
              message: 'Одоогоор үнэлгээ алга.\nТа анхных нь байж болно!',
            ),
          );
        }
        return Column(
          children: [
            for (final review in items)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.md),
                child: ReviewTile(review: review),
              ),
          ],
        );
      },
    );
  }
}

class ReviewTile extends ConsumerStatefulWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  ConsumerState<ReviewTile> createState() => _ReviewTileState();
}

class _ReviewTileState extends ConsumerState<ReviewTile> {
  late bool _voted = widget.review.votedHelpful;
  late int _count = widget.review.helpfulCount;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final review = widget.review;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundImage: review.authorAvatar != null
                      ? NetworkImage(review.authorAvatar!)
                      : null,
                  child: review.authorAvatar == null
                      ? Text(
                          review.authorName.isNotEmpty
                              ? review.authorName.substring(0, 1).toUpperCase()
                              : '?',
                        )
                      : null,
                ),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              review.authorName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (review.authorVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified,
                              size: 14,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        review.relativeTime,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _Stars(rating: review.rating),
              ],
            ),

            if (review.title.isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              Text(
                review.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (review.body.isNotEmpty) ...[
              const SizedBox(height: Gap.xs),
              Text(review.body, style: theme.textTheme.bodyMedium),
            ],

            if (review.photos.isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: Gap.sm),
                  itemBuilder: (_, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      review.photos[index],
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: Gap.sm),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : _toggleHelpful,
                  icon: Icon(
                    _voted ? Icons.thumb_up : Icons.thumb_up_outlined,
                    size: 16,
                  ),
                  label: Text(_count == 0 ? 'Хэрэгтэй' : 'Хэрэгтэй ($_count)'),
                ),
                const Spacer(),
                if (!review.isMine)
                  IconButton(
                    onPressed: _showReportDialog,
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    tooltip: 'Мэдээлэх',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleHelpful() async {
    setState(() => _busy = true);
    final wasVoted = _voted;
    try {
      final count = await ref
          .read(reviewRepositoryProvider)
          .toggleHelpful(widget.review.uuid, currentlyVoted: wasVoted);
      if (!mounted) return;
      setState(() {
        _voted = !wasVoted;
        _count = count;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Санал өгөхийн тулд нэвтэрнэ үү.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showReportDialog() async {
    const reasons = {
      'spam': 'Спам / зар',
      'offensive': 'Доромжилсон',
      'fake': 'Хуурамч',
      'irrelevant': 'Хамааралгүй',
      'other': 'Бусад',
    };

    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Юу болохыг сонгоно уу'),
        children: [
          for (final entry in reasons.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;

    try {
      await ref
          .read(reviewRepositoryProvider)
          .report(widget.review.uuid, reason: reason);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Мэдээлсэнд баярлалаа.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Мэдээлж чадсангүй.')));
    }
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 16,
            color: AppTheme.star,
          ),
      ],
    );
  }
}
