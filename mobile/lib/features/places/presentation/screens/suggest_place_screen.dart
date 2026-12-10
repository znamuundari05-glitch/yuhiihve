import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../auth/presentation/widgets/auth_form.dart';
import '../../data/models/picked_photo.dart';
import '../../data/models/place.dart';
import '../providers/place_providers.dart';

/// Улаанбаатарын төв — газрын зургийн эхний цэг.
const _ulaanbaatar = LatLng(47.9188, 106.9176);

/// Нийслэлийн дүүргүүд — гараар бичихгүйгээр сонгоно.
const _districts = <String>[
  'Баянгол',
  'Баянзүрх',
  'Сүхбаатар',
  'Хан-Уул',
  'Чингэлтэй',
  'Сонгинохайрхан',
  'Налайх',
  'Багануур',
  'Багахангай',
];

/// Backend-ийн `MAX_PHOTOS_PER_SUBMIT`-тэй тохирч байх ёстой.
const _maxPhotos = 5;

/// Backend-ийн `MAX_PHOTO_BYTES`-тэй тохирч байх ёстой.
const _maxPhotoBytes = 8 * 1024 * 1024;

const _priceLevels = <(int, String, String)>[
  (1, '₮', 'Хямд'),
  (2, '₮₮', 'Дунд'),
  (3, '₮₮₮', 'Үнэтэй'),
  (4, '₮₮₮₮', 'Тансаг'),
];

/// Шинэ газар нэмэх маягт.
///
/// Илгээмэгц газар шууд нийтлэгдэж, жагсаалтад орно — хяналтын дараалал
/// байхгүй. Буруу бичлэгийг админаас устгана.
class SuggestPlaceScreen extends ConsumerStatefulWidget {
  const SuggestPlaceScreen({super.key, this.editSlug});

  /// Байгаа газрыг засаж байвал түүний slug. null бол шинэ газар нэмнэ.
  final String? editSlug;

  @override
  ConsumerState<SuggestPlaceScreen> createState() => _SuggestPlaceScreenState();
}

class _SuggestPlaceScreenState extends ConsumerState<SuggestPlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mapController = MapController();

  final _name = TextEditingController();
  final _address = TextEditingController();
  final _shortDescription = TextEditingController();
  final _phone = TextEditingController();

  int? _categoryId;
  String? _district;
  int _priceLevel = 2;
  LatLng? _point;
  final _photos = <PickedPhoto>[];

  bool _busy = false;
  bool _locating = false;
  bool _picking = false;

  /// Засварлах үед талбаруудыг нэг л удаа дүүргэнэ — хэрэглэгчийн
  /// бичсэнийг дахин ачаалалт болгонд дарж бичихгүй.
  bool _prefilled = false;

  bool get _isEditing => widget.editSlug != null;
  bool _done = false;
  String? _error;
  Map<String, List<String>>? _fieldErrors;

  @override
  void dispose() {
    _mapController.dispose();
    _name.dispose();
    _address.dispose();
    _shortDescription.dispose();
    _phone.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Үйлдлүүд
  // -------------------------------------------------------------------------

  void _setPoint(LatLng point) {
    setState(() => _point = point);
  }

  /// Хэрэглэгчийн байршлыг цэг болгож тавина.
  ///
  /// Вэб дээр зөвшөөрлийн цонх удаан хариугүй үлдэж болзошгүй тул бүхэлд нь
  /// хугацаагаар хязгаарлав — товч мөнхөд эргэлдэхгүй.
  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final position = await _currentPosition().timeout(
        const Duration(seconds: 12),
      );
      if (!mounted) return;
      if (position == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Байршил авч чадсангүй. Зураг дээр дарж тэмдэглээрэй.',
            ),
          ),
        );
        return;
      }
      final point = LatLng(position.latitude, position.longitude);
      _setPoint(point);
      _mapController.move(point, 16);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Байршил авч чадсангүй. Зураг дээр дарж тэмдэглээрэй.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<Position?> _currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  /// Галерейгаас зураг сонгоно.
  ///
  /// Замаар биш байтаар уншина — вэб дээр файлын зам гэж байхгүй.
  /// `maxWidth`/`imageQuality` нь утасны том зургийг серверийн хязгаарт
  /// багтаахаар шахна.
  Future<void> _pickPhotos() async {
    if (_photos.length >= _maxPhotos) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final picked = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        imageQuality: 85,
        limit: _maxPhotos - _photos.length,
      );
      if (picked.isEmpty) return;

      final accepted = <PickedPhoto>[];
      var tooBig = 0;
      for (final file in picked) {
        if (_photos.length + accepted.length >= _maxPhotos) break;
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > _maxPhotoBytes) {
          tooBig++;
          continue;
        }
        accepted.add(PickedPhoto(name: file.name, bytes: bytes));
      }
      if (!mounted) return;
      setState(() {
        _photos.addAll(accepted);
        if (tooBig > 0) {
          _error = '$tooBig зураг хэт том байна (8MB-аас их).';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Зураг сонгож чадсангүй. Дахин оролдоно уу.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  /// Засварлах үед байгаа утгуудыг талбаруудад буулгана.
  void _prefill(PlaceDetail detail) {
    if (_prefilled) return;
    _prefilled = true;
    final place = detail.place;
    _name.text = place.name;
    _address.text = place.address;
    _shortDescription.text = place.shortDescription;
    _phone.text = detail.phone;
    _categoryId = detail.categoryId;
    _district = _districts.contains(place.district) ? place.district : null;
    _priceLevel = place.priceLevel;
    _point = LatLng(place.latitude, place.longitude);
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _fieldErrors = null;
    });

    final formOk = _formKey.currentState?.validate() ?? false;

    // Ангилал ба цэг нь TextFormField биш тул гараар шалгана.
    if (_categoryId == null) {
      setState(() => _error = 'Ангилал сонгоно уу.');
      return;
    }
    if (_point == null) {
      setState(() => _error = 'Газрын зураг дээр байршлыг тэмдэглэнэ үү.');
      return;
    }
    if (!formOk) return;

    setState(() => _busy = true);
    try {
      final repository = ref.read(placeRepositoryProvider);
      if (_isEditing) {
        await repository.updatePlace(
          slug: widget.editSlug!,
          name: _name.text,
          categoryId: _categoryId!,
          address: _address.text,
          latitude: _point!.latitude,
          longitude: _point!.longitude,
          district: _district,
          shortDescription: _shortDescription.text,
          phone: _phone.text,
          priceLevel: _priceLevel,
          photos: _photos,
        );
        // Дэлгэрэнгүй болон жагсаалтууд шинэ утгаа татна.
        ref.invalidate(placeDetailProvider(widget.editSlug!));
        ref.invalidate(featuredPlacesProvider);
        ref.read(placeListProvider.notifier).refresh();
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Хадгаллаа.')));
        if (context.canPop()) context.pop();
        return;
      }

      await repository.submitPlace(
        name: _name.text,
        categoryId: _categoryId!,
        address: _address.text,
        latitude: _point!.latitude,
        longitude: _point!.longitude,
        district: _district,
        shortDescription: _shortDescription.text,
        phone: _phone.text,
        priceLevel: _priceLevel,
        photos: _photos,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Илгээж чадсангүй. Дахин оролдоно уу.';
      });
    }
  }

  void _reset() {
    _formKey.currentState?.reset();
    _name.clear();
    _address.clear();
    _shortDescription.clear();
    _phone.clear();
    setState(() {
      _categoryId = null;
      _district = null;
      _priceLevel = 2;
      _point = null;
      _photos.clear();
      _done = false;
      _error = null;
      _fieldErrors = null;
    });
  }

  String? _fieldError(String key) {
    final errors = _fieldErrors?[key];
    return (errors == null || errors.isEmpty) ? null : errors.first;
  }

  // -------------------------------------------------------------------------
  // Зохиомж
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);

    // Засварлаж байвал байгаа утгуудыг нэг удаа талбаруудад буулгана.
    if (_isEditing && !_prefilled) {
      final existing = ref.watch(placeDetailProvider(widget.editSlug!));
      if (existing.hasValue) {
        _prefill(existing.requireValue);
      } else if (existing.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Газрыг засах')),
          body: ErrorView(
            message: 'Газрын мэдээллийг ачаалж чадсангүй.',
            onRetry: () =>
                ref.invalidate(placeDetailProvider(widget.editSlug!)),
          ),
        );
      } else {
        return Scaffold(
          appBar: AppBar(title: const Text('Газрыг засах')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(_isEditing ? 'Газрыг засах' : 'Шинэ газар нэмэх'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.profile),
        ),
      ),
      body: _done
          ? _SuccessView(onAgain: _reset)
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Gap.md,
                        Gap.md,
                        Gap.md,
                        Gap.xl,
                      ),
                      children: [
                        if (!_isEditing) ...[
                          const _IntroCard(),
                          const SizedBox(height: Gap.lg),
                        ],

                        if (_error != null) AuthAlert(message: _error!),

                        // --- Нэр ---
                        AuthField(
                          label: 'Газрын нэр *',
                          controller: _name,
                          hint: 'Жишээ нь: Модерн Номад',
                          icon: Icons.storefront_rounded,
                          textCapitalization: TextCapitalization.words,
                          errorText: _fieldError('name'),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return 'Нэрээ бичнэ үү.';
                            if (text.length < 2) return 'Нэр хэт богино байна.';
                            return null;
                          },
                        ),

                        // --- Ангилал ---
                        const _SectionLabel('Ангилал *'),
                        categories.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: Gap.md),
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                          error: (_, _) => ErrorView(
                            message: 'Ангилал ачаалж чадсангүй.',
                            onRetry: () => ref.invalidate(categoriesProvider),
                          ),
                          data: (items) => _CategoryPicker(
                            categories: items,
                            selectedId: _categoryId,
                            onSelect: (id) => setState(() => _categoryId = id),
                          ),
                        ),
                        if (_fieldError('category') != null)
                          _InlineError(_fieldError('category')!),
                        const SizedBox(height: Gap.md),

                        // --- Байршил ---
                        const _SectionLabel('Байршил *'),
                        Text(
                          'Газрын зураг дээр дарж яг байрлалыг нь тэмдэглэнэ үү.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: Gap.sm),
                        _PointPicker(
                          controller: _mapController,
                          point: _point,
                          locating: _locating,
                          onTap: _setPoint,
                          onUseMyLocation: _useMyLocation,
                        ),
                        if (_fieldError('latitude') != null)
                          _InlineError(_fieldError('latitude')!),
                        if (_fieldError('longitude') != null)
                          _InlineError(_fieldError('longitude')!),
                        const SizedBox(height: Gap.md),

                        // --- Хаяг ---
                        AuthField(
                          label: 'Хаяг *',
                          controller: _address,
                          hint: 'Гудамж, байр, давхар',
                          icon: Icons.place_rounded,
                          errorText: _fieldError('address'),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return 'Хаягаа бичнэ үү.';
                            if (text.length < 5) return 'Хаяг хэт товч байна.';
                            return null;
                          },
                        ),

                        // --- Дүүрэг ---
                        const _SectionLabel('Дүүрэг'),
                        _DistrictPicker(
                          selected: _district,
                          onSelect: (value) => setState(
                            () => _district = _district == value ? null : value,
                          ),
                        ),
                        const SizedBox(height: Gap.md),

                        // --- Үнийн түвшин ---
                        const _SectionLabel('Үнийн түвшин'),
                        _PricePicker(
                          selected: _priceLevel,
                          onSelect: (value) =>
                              setState(() => _priceLevel = value),
                        ),
                        const SizedBox(height: Gap.md),

                        // --- Нэмэлт ---
                        AuthField(
                          label: 'Товч тайлбар',
                          controller: _shortDescription,
                          hint: 'Юугаараа онцлог вэ?',
                          icon: Icons.notes_rounded,
                          maxLines: 3,
                          errorText: _fieldError('short_description'),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.length > 200) {
                              return '200 тэмдэгтэд багтаана уу.';
                            }
                            return null;
                          },
                        ),
                        AuthField(
                          label: 'Утас',
                          controller: _phone,
                          hint: '99112233',
                          icon: Icons.call_rounded,
                          keyboardType: TextInputType.phone,
                          errorText: _fieldError('phone'),
                        ),

                        // --- Зураг ---
                        const SizedBox(height: Gap.sm),
                        const _SectionLabel('Зураг'),
                        _PhotoPicker(
                          photos: _photos,
                          busy: _picking,
                          onAdd: _pickPhotos,
                          onRemove: _removePhoto,
                          errorText: _fieldError('photos'),
                        ),
                        const SizedBox(height: Gap.md),

                        AuthSubmitButton(
                          label: _isEditing ? 'Хадгалах' : 'Илгээх',
                          busy: _busy,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: Gap.md),
                        Text(
                          '* тэмдэгтэй талбарууд заавал бөглөгдөнө.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Жижиг хэсгүүд
// ---------------------------------------------------------------------------

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0070DC), Color(0xFF5B3A9E)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.add_business_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Дутуу байгаа газрыг нэмээрэй',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Илгээмэгц газар жагсаалтад шууд нэмэгдэнэ. '
            'Мэдээллээ үнэн зөв бөглөнө үү.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Зураг сонгох товч ба сонгосон зургуудын урьдчилсан харагдац.
///
/// Эхний зураг нь нүүр зураг болдог тул түүнийг тэмдэглэж харуулна —
/// хэрэглэгч аль нь картан дээр гарахыг урьдчилан мэдэх ёстой.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.photos,
    required this.busy,
    required this.onAdd,
    required this.onRemove,
    this.errorText,
  });

  final List<PickedPhoto> photos;
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final full = photos.length >= _maxPhotos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photos.isNotEmpty) ...[
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
              itemBuilder: (context, index) => _PhotoThumb(
                photo: photos[index],
                isCover: index == 0,
                onRemove: () => onRemove(index),
              ),
            ),
          ),
          const SizedBox(height: Gap.sm),
        ],
        OutlinedButton.icon(
          onPressed: (busy || full) ? null : onAdd,
          icon: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate_rounded),
          label: Text(
            full
                ? 'Хамгийн ихдээ $_maxPhotos зураг'
                : photos.isEmpty
                ? 'Зураг нэмэх'
                : 'Бас нэмэх (${photos.length}/$_maxPhotos)',
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Эхний зураг нь нүүр зураг болно. Нэг зураг 8MB хүртэл.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (errorText != null) _InlineError(errorText!),
      ],
    );
  }
}

/// Сонгосон нэг зураг — устгах товчтой.
class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({
    required this.photo,
    required this.isCover,
    required this.onRemove,
  });

  final PickedPhoto photo;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 96,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                photo.bytes,
                fit: BoxFit.cover,
                // Санах ойд бүтэн нягтралаар нь барихгүй.
                cacheWidth: 192,
              ),
            ),
          ),
          if (isCover)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Нүүр',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: Material(
              color: Colors.black.withValues(alpha: 0.6),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ангиллыг өөрийнх нь өнгөөр сонгуулна.
class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Category> categories;
  final int? selectedId;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.sm,
      children: [
        for (final category in categories)
          CategoryChip(
            label: category.name,
            icon: categoryIcon(category.icon),
            tone: CategoryTone.forIcon(category.icon),
            selected: category.id == selectedId,
            onTap: () => onSelect(category.id),
          ),
      ],
    );
  }
}

class _DistrictPicker extends StatelessWidget {
  const _DistrictPicker({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.sm,
      children: [
        for (final district in _districts)
          SelectChip(
            label: district,
            selected: district == selected,
            onTap: () => onSelect(district),
          ),
      ],
    );
  }
}

class _PricePicker extends StatelessWidget {
  const _PricePicker({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.sm,
      children: [
        for (final (level, symbol, label) in _priceLevels)
          SelectChip(
            label: '$symbol · $label',
            selected: level == selected,
            onTap: () => onSelect(level),
          ),
      ],
    );
  }
}

/// Дарж цэг тавих жижиг газрын зураг.
class _PointPicker extends StatelessWidget {
  const _PointPicker({
    required this.controller,
    required this.point,
    required this.locating,
    required this.onTap,
    required this.onUseMyLocation,
  });

  final MapController controller;
  final LatLng? point;
  final bool locating;
  final ValueChanged<LatLng> onTap;
  final VoidCallback onUseMyLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 230,
            child: Stack(
              children: [
                Positioned.fill(
                  child: FlutterMap(
                    mapController: controller,
                    options: MapOptions(
                      initialCenter: point ?? _ulaanbaatar,
                      initialZoom: point == null ? 12 : 16,
                      minZoom: 3,
                      maxZoom: 18,
                      onTap: (_, latLng) => onTap(latLng),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'mn.yuhiihve.app',
                        maxNativeZoom: 19,
                      ),
                      if (point != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: point!,
                              width: 44,
                              height: 88,
                              child: const _DropPin(),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (point == null)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.ink.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Зураг дээр дарж цэг тавина уу',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Gap.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: locating ? null : onUseMyLocation,
                icon: locating
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: Text(locating ? 'Хайж байна…' : 'Миний байршил'),
              ),
            ),
            if (point != null) ...[
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${point!.latitude.toStringAsFixed(5)}, '
                    '${point!.longitude.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Үзүүр нь яг координат дээр буух дусал тэмдэг.
class _DropPin extends StatelessWidget {
  const _DropPin();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppTheme.brandRose,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.place_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          Container(width: 2, height: 10, color: AppTheme.brandRose),
        ],
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.onAgain});

  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppTheme.brandGreen.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: AppTheme.brandGreen,
                ),
              ),
              const SizedBox(height: Gap.lg),
              Text(
                'Баярлалаа!',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: Gap.sm),
              Text(
                'Газар амжилттай нэмэгдлээ. Жагсаалтаас шууд харагдана.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: Gap.xl),
              AuthSubmitButton(
                label: 'Дахин нэг газар нэмэх',
                busy: false,
                onPressed: onAgain,
              ),
              const SizedBox(height: Gap.sm),
              TextButton(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(Routes.profile),
                child: const Text('Буцах'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
