import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/providers/place_providers.dart';

/// Улаанбаатарын төв — байршил аваагүй үед эндээс эхэлнэ.
const _ulaanbaatar = LatLng(47.9188, 106.9176);

/// Ойролцоох газруудыг газрын зураг дээр харуулна.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();

  LatLng _center = _ulaanbaatar;
  List<Place> _places = [];
  Place? _selected;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final position = await _currentPosition();
    if (position != null) {
      _center = LatLng(position.latitude, position.longitude);
    }
    await _loadNearby();
  }

  /// Байршлын зөвшөөрөл асууж, одоогийн байрлалыг авна.
  /// Татгалзвал УБ-ын төвөөр үргэлжилнэ.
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

  Future<void> _loadNearby() async {
    setState(() => _loading = true);
    try {
      final paged = await ref
          .read(placeRepositoryProvider)
          .nearby(lat: _center.latitude, lng: _center.longitude, radiusKm: 5);
      if (!mounted) return;
      setState(() {
        _places = paged.results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ойролцоох газруудыг ачаалж чадсангүй.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ойролцоо'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadNearby,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 14,
              onTap: (_, __) => setState(() => _selected = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'mn.yuhiihve.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _center,
                    width: 20,
                    height: 20,
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                  for (final place in _places)
                    Marker(
                      point: LatLng(place.latitude, place.longitude),
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () => setState(() => _selected = place),
                        child: Icon(
                          Icons.location_on,
                          size: 40,
                          color: _selected?.slug == place.slug
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          if (_loading)
            const Positioned(
              top: Gap.md,
              left: 0,
              right: 0,
              child: Center(child: CircularProgressIndicator()),
            ),

          if (_selected != null)
            Positioned(
              left: Gap.md,
              right: Gap.md,
              bottom: Gap.md,
              child: _PlacePreview(
                place: _selected!,
                onTap: () => context.push(Routes.place(_selected!.slug)),
                onClose: () => setState(() => _selected = null),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlacePreview extends StatelessWidget {
  const _PlacePreview({
    required this.place,
    required this.onTap,
    required this.onClose,
  });

  final Place place;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Gap.xs),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppTheme.star,
                        ),
                        Text(' ${place.ratingLabel}'),
                        const SizedBox(width: Gap.sm),
                        Text(place.priceLabel),
                        if (place.distanceKm != null) ...[
                          const SizedBox(width: Gap.sm),
                          Text(
                            place.distanceLabel,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
            ],
          ),
        ),
      ),
    );
  }
}
