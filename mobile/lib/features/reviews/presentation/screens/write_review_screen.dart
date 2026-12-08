import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../places/presentation/providers/place_providers.dart';
import '../providers/review_providers.dart';

class WriteReviewScreen extends ConsumerStatefulWidget {
  const WriteReviewScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  int _rating = 0;
  int? _food;
  int? _service;
  int? _ambience;
  int? _value;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Үнэлгээ өгөх')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            Text(
              'Ерөнхий үнэлгээ',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Gap.sm),
            Center(
              child: _StarPicker(
                value: _rating,
                size: 44,
                onChanged: (value) => setState(() => _rating = value),
              ),
            ),
            if (_rating > 0)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: Gap.xs),
                  child: Text(switch (_rating) {
                    1 => 'Муу',
                    2 => 'Дунджаас доогуур',
                    3 => 'Боломжийн',
                    4 => 'Сайн',
                    _ => 'Маш сайн',
                  }, style: theme.textTheme.bodyMedium),
                ),
              ),

            const SizedBox(height: Gap.lg),
            Text(
              'Дэлгэрэнгүй (заавал биш)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Gap.sm),
            _SubRating(
              label: 'Хоол',
              value: _food,
              onChanged: (v) => setState(() => _food = v),
            ),
            _SubRating(
              label: 'Үйлчилгээ',
              value: _service,
              onChanged: (v) => setState(() => _service = v),
            ),
            _SubRating(
              label: 'Орчин',
              value: _ambience,
              onChanged: (v) => setState(() => _ambience = v),
            ),
            _SubRating(
              label: 'Үнийн зохистой байдал',
              value: _value,
              onChanged: (v) => setState(() => _value = v),
            ),

            const SizedBox(height: Gap.lg),
            TextFormField(
              controller: _titleController,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Гарчиг',
                hintText: 'Жишээ: Кофе нь гайхалтай',
              ),
            ),
            const SizedBox(height: Gap.sm),
            TextFormField(
              controller: _bodyController,
              maxLines: 6,
              maxLength: 3000,
              decoration: const InputDecoration(
                labelText: 'Сэтгэгдэл',
                hintText: 'Юу таалагдсан бэ? Юуг сайжруулж болох вэ?',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: Gap.lg),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Илгээх'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Эхлээд од өгнө үү.')));
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(reviewRepositoryProvider)
          .create(
            placeSlug: widget.slug,
            rating: _rating,
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            ratingFood: _food,
            ratingService: _service,
            ratingAmbience: _ambience,
            ratingValue: _value,
          );

      // Дэлгэрэнгүй дэлгэц ба үнэлгээний жагсаалтыг шинэчилнэ
      ref.invalidate(placeReviewsProvider(widget.slug));
      ref.invalidate(placeDetailProvider(widget.slug));

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Үнэлгээ илгээгдлээ. Баярлалаа!')),
      );
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _StarPicker extends StatelessWidget {
  const _StarPicker({
    required this.value,
    required this.onChanged,
    this.size = 32,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            onPressed: () => onChanged(i),
            iconSize: size,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            constraints: const BoxConstraints(),
            icon: Icon(
              i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              color: AppTheme.star,
            ),
          ),
      ],
    );
  }
}

class _SubRating extends StatelessWidget {
  const _SubRating({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          _StarPicker(value: value ?? 0, size: 22, onChanged: onChanged),
        ],
      ),
    );
  }
}
