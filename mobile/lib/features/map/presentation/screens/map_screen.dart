import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/providers/place_providers.dart';

/// Улаанбаатарын төв — байршил аваагүй үед эндээс эхэлнэ.
const _ulaanbaatar = LatLng(47.9188, 106.9176);

/// Бүх газрыг газрын зураг дээр харуулна.
///
/// Газруудыг байршлаас **хамааралгүй** шууд уншина. Байршлыг арын даалгавраар
/// авна: вэб дээр зөвшөөрлийн цонхыг хариулаагүй үед зураг хоосон өлгөөстэй
/// үлдэхээс сэргийлнэ.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();

  /// Хэрэглэгчийн байршил — олдсон үед л цэгээр тэмдэглэнэ.
  LatLng? _me;

  List<Place> _places = [];
  Place? _selected;
  String? _category;
  bool _loading = true;

  /// Газрын тоо хязгаараас хэтэрч, зарим нь зураг дээр ороогүй эсэх.
  bool _truncated = false;

  @override
  void initState() {
    super.initState();
    // Хоёр ажил зэрэг эхэлнэ — газрууд байршлыг хүлээхгүй.
    _load();
    _locateQuietly();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Өгөгдөл
  // -------------------------------------------------------------------------

  /// Бүх газрыг (эсвэл сонгосон ангиллынхыг) уншиж, бүгдийг нь багтаана.
  Future<void> _load({bool fit = true}) async {
    setState(() {
      _loading = true;
      _selected = null;
    });
    try {
      final result = await ref
          .read(placeRepositoryProvider)
          .allForMap(category: _category);
      if (!mounted) return;
      setState(() {
        _places = result.places;
        _truncated = result.truncated;
        _loading = false;
      });
      if (fit) _fitToPlaces();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Газруудыг ачаалж чадсангүй.')),
      );
    }
  }

  /// Байршлыг чимээгүйхэн авна — амжилтгүй бол юу ч болохгүй.
  ///
  /// Вэб дээр зөвшөөрлийн цонх хариугүй удаж болзошгүй тул бүхэлд нь
  /// хугацаагаар хязгаарлав.
  Future<void> _locateQuietly() async {
    try {
      final position = await _currentPosition().timeout(
        const Duration(seconds: 12),
      );
      if (position == null || !mounted) return;
      setState(() => _me = LatLng(position.latitude, position.longitude));
    } catch (_) {
      // Байршилгүйгээр ажиллана.
    }
  }

  Future<Position?> _currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------------------------
  // Камер
  // -------------------------------------------------------------------------

  /// Бүх тэмдэг дэлгэцэнд багтахаар камерыг тохируулна.
  ///
  /// Жагсаалт зураг зурагдахаас өмнө ирвэл `MapController` бэлэн болоогүй
  /// байж болзошгүй тул дараагийн фреймд гүйцэтгэнэ.
  void _fitToPlaces() {
    final points = [
      for (final place in _places) LatLng(place.latitude, place.longitude),
    ];
    if (points.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        if (points.length == 1) {
          _mapController.move(points.first, 15);
          return;
        }
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.fromLTRB(44, 165, 44, 150),
            maxZoom: 15,
          ),
        );
      } catch (_) {
        // Зураг хараахан бэлэн болоогүй — анхны байрлалаараа үлдэнэ.
      }
    });
  }

  /// Хэрэглэгчийн байршил руу шилжинэ. Мэдэгдээгүй бол дахин асууна.
  Future<void> _recenter() async {
    if (_me != null) {
      _mapController.move(_me!, 15);
      return;
    }
    await _locateQuietly();
    if (!mounted) return;
    if (_me == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Байршлыг тогтоож чадсангүй.')),
      );
      return;
    }
    _mapController.move(_me!, 15);
  }

  /// Хэрэглэгчээс газар хүртэлх зай.
  ///
  /// `/places/` жагсаалт нь зай буцаадаггүй (зөвхөн `/nearby/` тооцдог) тул
  /// үүнийг клиент дээр бодно. Байршил мэдэгдээгүй бол null.
  double? _distanceTo(Place place) {
    final me = _me;
    if (me == null) return null;
    return _haversineKm(
      me.latitude,
      me.longitude,
      place.latitude,
      place.longitude,
    );
  }

  // -------------------------------------------------------------------------
  // Зохиомж
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);

    // Тэмдгийг ангиллынх нь өнгөөр будахын тулд slug -> icon хүснэгт.
    // Газрын жагсаалт нь icon нэрийг биш, зөвхөн slug-ийг авчирдаг.
    final iconBySlug = {
      for (final c in categories.valueOrNull ?? const <Category>[])
        c.slug: c.icon,
    };

    return Scaffold(
      body: Stack(
        children: [
          // Positioned.fill: Stack нь байрлуулаагүй хүүхдэдээ сул хязгаарлалт
          // өгдөг тул зураг хэмжээгээ алдаж хоосон харагдах эрсдэлтэй.
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: const MapOptions(
                initialCenter: _ulaanbaatar,
                initialZoom: 12.5,
                minZoom: 3,
                maxZoom: 18,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'mn.yuhiihve.app',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    if (_me != null)
                      Marker(
                        point: _me!,
                        width: 26,
                        height: 26,
                        child: const _MeDot(),
                      ),
                    for (final place in _places)
                      Marker(
                        point: LatLng(place.latitude, place.longitude),
                        // Өндөр нь зүүний 2 дахин: зүү дээд хагаст сууна,
                        // үзүүр нь савны голд — өөрөөр хэлбэл яг цэг дээр.
                        width: 46,
                        height: 92,
                        child: GestureDetector(
                          onTap: () => setState(() => _selected = place),
                          child: _MapPin(
                            color: CategoryTone.forIcon(
                              iconBySlug[place.categorySlug] ?? '',
                            ).solid,
                            icon: categoryIcon(
                              iconBySlug[place.categorySlug] ?? '',
                            ),
                            selected: _selected?.slug == place.slug,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // --- Дээд талын хөвөгч удирдлага ---
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.md,
                      Gap.sm,
                      Gap.md,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: AppTheme.softShadow(context),
                            ),
                            child: SearchPillBar(
                              hint: 'Газар хайх…',
                              onTap: () => context.push(Routes.search),
                            ),
                          ),
                        ),
                        const SizedBox(width: Gap.sm),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: AppTheme.softShadow(context),
                          ),
                          child: CircleIconButton(
                            icon: Icons.my_location_rounded,
                            tooltip: 'Миний байршил',
                            onTap: _recenter,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.sm),
                  SizedBox(
                    height: 42,
                    child: categories.maybeWhen(
                      data: (items) => ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                        children: [
                          _shadowed(
                            CategoryChip(
                              label: 'Бүгд',
                              icon: Icons.explore_rounded,
                              tone: CategoryTone.all,
                              selected: _category == null,
                              onTap: () {
                                setState(() => _category = null);
                                _load();
                              },
                            ),
                          ),
                          for (final category in items) ...[
                            const SizedBox(width: Gap.sm),
                            _shadowed(
                              CategoryChip(
                                label: category.name,
                                icon: categoryIcon(category.icon),
                                tone: CategoryTone.forIcon(category.icon),
                                selected: _category == category.slug,
                                onTap: () {
                                  setState(() => _category = category.slug);
                                  _load();
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: Gap.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: Row(
                      children: [
                        _shadowed(
                          _CountPill(
                            loading: _loading,
                            count: _places.length,
                            truncated: _truncated,
                          ),
                        ),
                        const SizedBox(width: Gap.sm),
                        if (!_loading && _places.isNotEmpty)
                          _shadowed(
                            _GhostButton(
                              icon: Icons.fit_screen_rounded,
                              label: 'Бүгдийг багтаах',
                              onTap: _fitToPlaces,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --- Сонгосон газрын карт ---
          if (_selected != null)
            Positioned(
              left: Gap.md,
              right: Gap.md,
              bottom: Gap.md,
              child: _PlacePreview(
                place: _selected!,
                distanceKm: _distanceTo(_selected!),
                onTap: () => context.push(Routes.place(_selected!.slug)),
                onClose: () => setState(() => _selected = null),
              ),
            ),

          if (!_loading && _selected == null && _places.isEmpty)
            Positioned(
              left: Gap.md,
              right: Gap.md,
              bottom: Gap.md,
              child: _MapNotice(
                text: _category == null
                    ? 'Газар олдсонгүй.'
                    : 'Энэ ангилалд газар алга байна.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _shadowed(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow: AppTheme.softShadow(context),
    ),
    child: child,
  );
}

// ---------------------------------------------------------------------------
// Тэмдгүүд
// ---------------------------------------------------------------------------

/// Дусал хэлбэртэй тэмдэг — дотроо ангиллын икон.
///
/// Савны дээд хагаст сууна: үзүүр нь савны голд таарах тул `Marker`-ийн
/// анхдагч төвлөрүүлэлтээр яг координат дээр буудаг.
class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.color,
    required this.icon,
    required this.selected,
  });

  final Color color;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 42.0 : 32.0;

    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Доош чиглэсэн үзүүртэй дугуй: квадратыг 45° эргүүлж, нэг
            // булангаа мохоохгүй орхиход сонгодог "дусал" гарна.
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(size),
                    topRight: Radius.circular(size),
                    bottomLeft: Radius.circular(size),
                  ),
                  border: Border.all(
                    color: Colors.white,
                    width: selected ? 3 : 2.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x4D000000),
                      blurRadius: 5,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            // Икон нь эргээгүй — дусал дотор цэх харагдана.
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.12),
              child: Icon(icon, size: selected ? 19 : 15, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

/// Хэрэглэгчийн байршлын цэг.
class _MeDot extends StatelessWidget {
  const _MeDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.brandBlue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Хөвөгч жижиг хэсгүүд
// ---------------------------------------------------------------------------

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.loading,
    required this.count,
    required this.truncated,
  });

  final bool loading;
  final int count;
  final bool truncated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              Icons.place_rounded,
              size: 15,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          const SizedBox(width: 7),
          Text(
            loading
                ? 'Ачаалж байна…'
                : truncated
                ? 'Эхний $count газар'
                : '$count газар',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: theme.colorScheme.onSurface),
              const SizedBox(width: 7),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Доод карт
// ---------------------------------------------------------------------------

class _PlacePreview extends StatelessWidget {
  const _PlacePreview({
    required this.place,
    required this.onTap,
    required this.onClose,
    this.distanceKm,
  });

  final Place place;
  final VoidCallback onTap;
  final VoidCallback onClose;

  /// Клиент дээр бодсон зай. Байршил мэдэгдээгүй бол null.
  final double? distanceKm;

  String get _distanceLabel {
    final d = distanceKm;
    if (d == null) return '';
    return d < 1 ? '${(d * 1000).round()} м' : '${d.toStringAsFixed(1)} км';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: place.coverImage != null
                        ? AppNetworkImage(url: place.coverImage!)
                        : ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              Icons.restaurant_rounded,
                              size: 26,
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
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: AppTheme.star,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            place.ratingLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (distanceKm != null) ...[
                            const SizedBox(width: 10),
                            Icon(
                              Icons.near_me_rounded,
                              size: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                _distanceLabel,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          if (place.isOpenNow)
                            BadgePill(
                              label: 'Нээлттэй',
                              color: AppTheme.open(context),
                              onColor: Colors.white,
                            )
                          else
                            BadgePill(
                              label: 'Хаалттай',
                              color: theme.colorScheme.surfaceContainerHighest,
                              onColor: theme.colorScheme.onSurfaceVariant,
                            ),
                          if (place.category.isNotEmpty) ...[
                            const SizedBox(width: 8),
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
                IconButton(
                  onPressed: onClose,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  tooltip: 'Хаах',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapNotice extends StatelessWidget {
  const _MapNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
          ],
        ),
      ),
    );
  }
}

/// Хоёр цэгийн хоорондох зай (км). Дэлхийг бөмбөрцөг гэж үзнэ —
/// хотын дотор энэ нарийвчлал хангалттай.
double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusKm = 6371.0;
  double toRad(double deg) => deg * math.pi / 180;

  final dLat = toRad(lat2 - lat1);
  final dLng = toRad(lng2 - lng1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(toRad(lat1)) *
          math.cos(toRad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
