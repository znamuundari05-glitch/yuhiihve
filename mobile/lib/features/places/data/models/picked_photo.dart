import 'dart:typed_data';

/// Хэрэглэгчийн сонгосон, хараахан илгээгээгүй зураг.
///
/// Вэб дээр файлын зам гэж байхгүй тул замаар биш **байтаар** барина —
/// ингэснээр Android, iOS, вэб гурван талдаа ижил ажиллана.
class PickedPhoto {
  const PickedPhoto({required this.name, required this.bytes});

  /// Серверт очих файлын нэр (жишээ нь `cafe.jpg`).
  final String name;

  /// Зургийн агуулга.
  final Uint8List bytes;

  /// Хүний уншихад ээлтэй хэмжээ — UI дээр харуулна.
  String get readableSize {
    final kb = bytes.lengthInBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}
