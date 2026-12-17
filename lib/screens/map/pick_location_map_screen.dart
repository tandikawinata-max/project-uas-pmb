import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../providers/map_provider.dart';
import '../../widgets/primary_button.dart';

/// Halaman pemilih titik koordinat manual pada peta OpenStreetMap
/// untuk digunakan di formulir pelaporan (`CreateReportFormScreen`).
class PickLocationMapScreen extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;

  const PickLocationMapScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  State<PickLocationMapScreen> createState() => _PickLocationMapScreenState();
}

class _PickLocationMapScreenState extends State<PickLocationMapScreen> {
  static const LatLng _baliCenter = LatLng(-8.409518, 115.188919);
  static const String _osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _userAgentPackage = 'com.undiksha.cekjalan';

  final MapController _mapController = MapController();
  LatLng _selectedPoint = _baliCenter;
  double _initialZoom = 12.0;
  bool _initializedArgs = false;
  bool _isMapReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedArgs) return;
    _initializedArgs = true;

    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final Map<String, dynamic> args = rawArgs is Map
        ? Map<String, dynamic>.from(rawArgs)
        : const <String, dynamic>{};

    final double? lat = widget.initialLatitude ??
        (args['latitude'] is num
            ? (args['latitude'] as num).toDouble()
            : null);
    final double? lng = widget.initialLongitude ??
        (args['longitude'] is num
            ? (args['longitude'] as num).toDouble()
            : null);

    if (lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90.0 &&
        lat <= 90.0 &&
        lng >= -180.0 &&
        lng <= 180.0) {
      _selectedPoint = LatLng(lat, lng);
      _initialZoom = 16.0;
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _moveToCurrentGps() async {
    final mapProvider = context.read<MapProvider>();
    final coords = await mapProvider.fetchUserLocation();
    if (!mounted) return;

    if (coords == null) {
      final notice = mapProvider.locationNotice;
      if (notice != null && notice.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(notice)));
        mapProvider.clearLocationNotice();
      }
      return;
    }

    final target = LatLng(coords.latitude, coords.longitude);
    setState(() {
      _selectedPoint = target;
    });
    if (_isMapReady) {
      _mapController.move(target, 16.5);
    }
  }

  void _onMapTapped(LatLng point) {
    setState(() {
      _selectedPoint = point;
    });
    if (_isMapReady) {
      final currentZoom = _mapController.camera.zoom;
      _mapController.move(point, currentZoom < 15.0 ? 16.0 : currentZoom);
    }
  }

  void _zoomBy(double delta) {
    if (!_isMapReady) return;
    final nextZoom = (_mapController.camera.zoom + delta).clamp(4.0, 19.0);
    _mapController.move(_selectedPoint, nextZoom);
  }

  void _confirmSelection() {
    Navigator.of(context).pop(<String, double>{
      'latitude': _selectedPoint.latitude,
      'longitude': _selectedPoint.longitude,
    });
  }

  @override
  Widget build(BuildContext context) {
    final mapProvider = context.watch<MapProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Titik Lokasi di Peta'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: _initialZoom,
              minZoom: 4,
              maxZoom: 19,
              onMapReady: () {
                _isMapReady = true;
              },
              onTap: (_, point) => _onMapTapped(point),
              onPositionChanged: (camera, hasGesture) {
                if (!hasGesture) return;
                setState(() {
                  _selectedPoint = camera.center;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _osmTileUrl,
                userAgentPackageName: _userAgentPackage,
                maxNativeZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPoint,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on_rounded,
                      size: 44,
                      color: AppColors.severityBahaya,
                    ),
                  ),
                ],
              ),
              SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors',
                backgroundColor: AppColors.surface.withValues(alpha: 0.9),
                foregroundColor: AppColors.textSecondary,
                textStyle: textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),

          // Panduan singkat di bagian atas peta
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.touch_app_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ketuk titik di peta atau geser peta untuk memasang pin tepat di lokasi jalan rusak.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tombol zoom (+/-) & fokus ke GPS perangkat
          Positioned(
            right: 12,
            bottom: 168,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'pick_location_zoom_in_fab',
                  tooltip: 'Perbesar Peta',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  onPressed: () => _zoomBy(1.0),
                  child: const Icon(Icons.add_rounded),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'pick_location_zoom_out_fab',
                  tooltip: 'Perkecil Peta',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  onPressed: () => _zoomBy(-1.0),
                  child: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'pick_location_gps_fab',
                  tooltip: 'Pusatkan ke GPS Saya',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  onPressed: mapProvider.isLocating ? null : _moveToCurrentGps,
                  child: mapProvider.isLocating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded),
                ),
              ],
            ),
          ),

          // Panel konfirmasi koordinat di bawah
          Positioned(
            left: 12,
            right: 12,
            bottom: 24,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.pin_drop_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Koordinat Pin Terpilih',
                            style: textTheme.titleMedium?.copyWith(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lat: ${_selectedPoint.latitude.toStringAsFixed(6)}  •  '
                      'Lng: ${_selectedPoint.longitude.toStringAsFixed(6)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Konfirmasi Titik Ini',
                      icon: Icons.check_rounded,
                      onPressed: _confirmSelection,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
