import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Сүлжээний зургийг харуулах нэгдсэн виджет.
///
/// Вэб дээр `Image.network`, бусад платформ дээр `CachedNetworkImage`
/// ашиглана.
///
/// Яагаад ингэв: `cached_network_image` нь вэб дээр зургийн байтыг
/// амжилттай татсан ч (сервер 200 буцаана) дэлгэцэнд гаргахгүй байх
/// тохиолдол гардаг. Вэб дээр браузер өөрөө HTTP кэштэй тул нэмэлт
/// кэш давхарга ямар ч ашиггүй — тэнд энгийн `Image.network` найдвартай.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.network(
        url,
        fit: fit,
        width: width,
        height: height,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _Placeholder(showSpinner: true, progress: progress);
        },
        errorBuilder: (_, _, _) => const _Placeholder(),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: width,
      height: height,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, _) => const _Placeholder(),
      errorWidget: (_, _, _) => const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.showSpinner = false, this.progress});

  final bool showSpinner;
  final ImageChunkEvent? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expected = progress?.expectedTotalBytes;

    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: showSpinner
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: expected != null && expected > 0
                      ? progress!.cumulativeBytesLoaded / expected
                      : null,
                ),
              )
            : Icon(
                Icons.restaurant_rounded,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.35,
                ),
              ),
      ),
    );
  }
}
