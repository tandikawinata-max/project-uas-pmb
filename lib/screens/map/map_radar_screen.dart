import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/report.dart';
import '../../providers/map_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';

/// Halaman Peta Radar OpenStreetMap untuk memantau sebaran laporan infrastruktur jalan.
class MapRadarScreen extends StatefulWidget {
  const MapRadarScreen({super.key});

  @override
  State<MapRadarScreen> createState() => _MapRadarScreenState();
}

class _MapRadarScreenState extends State<MapRadarScreen> {
  static const LatLng _baliCenter = LatLng(-8.409518, 115.188919);
  static const double _defaultBaliZoom = 10.0;
  static const String _osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _userAgentPackage = 'com.undiksha.cekjalan';

  final MapController _mapController = MapController();
  bool _isMapReady = false;
  bool _hasAutoFittedInitialReports = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final mapProvider = context.read<MapProvider>();
    await mapProvider.loadMapReports();
    if (!mounted) return;
    _fitCameraToReports(mapProvider.filteredReports);
  }

  Future<void> _refreshReports() async {
    final mapProvider = context.read<MapProvider>();
    await mapProvider.loadMapReports(refresh: true);
    if (!mounted) return;

    if (mapProvider.errorMessage != null && mapProvider.allReports.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mapProvider.errorMessage!)),
      );
      return;
    }

    if (!_hasAutoFittedInitialReports && mapProvider.filteredReports.isNotEmpty) {
      _fitCameraToReports(mapProvider.filteredReports);
    }
  }

  Future<void> _centerOnUserLocation() async {
    final mapProvider = context.read<MapProvider>();
    final coords = await mapProvider.fetchUserLocation();
    if (!mounted) return;

    if (coords == null) {
      final notice = mapProvider.locationNotice;
      if (notice != null && notice.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(notice)),
        );
        mapProvider.clearLocationNotice();
      }
      return;
    }

    if (_isMapReady) {
      _mapController.move(
        LatLng(coords.latitude, coords.longitude),
        14.5,
      );
    }
  }

  void _fitCameraToReports(List<Report> reports) {
    if (!_isMapReady || !mounted || reports.isEmpty) {
      return;
    }

    _hasAutoFittedInitialReports = true;
    if (reports.length == 1) {
      final report = reports.first;
      _mapController.move(
        LatLng(report.latitude, report.longitude),
        15.0,
      );
      return;
    }

    final points = reports
        .map((report) => LatLng(report.latitude, report.longitude))
        .toList();
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.fromLTRB(48, 120, 48, 140),
        maxZoom: 15.5,
      ),
    );
  }

  void _onMarkerTapped(Report report) {
    context.read<MapProvider>().selectReport(report);
    if (_isMapReady) {
      final currentZoom = _mapController.camera.zoom;
      final targetZoom = currentZoom < 14.0 ? 14.5 : currentZoom;
      _mapController.move(
        LatLng(report.latitude, report.longitude),
        targetZoom,
      );
    }
  }

  Future<void> _openReportDetail(Report report) async {
    await Navigator.pushNamed(
      context,
      '/report-detail',
      arguments: report.id,
    );
    if (!mounted) return;
    await context.read<MapProvider>().loadMapReports(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final mapProvider = context.watch<MapProvider>();
    final reports = mapProvider.filteredReports;
    final hasInitialData = mapProvider.allReports.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Radar Laporan'),
        actions: [
          IconButton(
            tooltip: 'Daftar Sekitar GPS',
            icon: const Icon(Icons.near_me_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/nearby-reports');
            },
          ),
          IconButton(
            tooltip: 'Ringkasan Statistik Area',
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () {
              Navigator.pushNamed(context, '/area-summary');
            },
          ),
          IconButton(
            tooltip: 'Muat Ulang Peta',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: mapProvider.isLoading ? null : _refreshReports,
          ),
        ],
      ),
      body: _buildBody(context, mapProvider, reports, hasInitialData),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MapProvider mapProvider,
    List<Report> reports,
    bool hasInitialData,
  ) {
    if (mapProvider.isLoading && !hasInitialData) {
      return const AppLoadingView(message: 'Memuat peta radar laporan...');
    }

    if (mapProvider.errorMessage != null && !hasInitialData) {
      return AppErrorView(
        message: mapProvider.errorMessage!,
        onRetry: _loadInitialData,
      );
    }

    final markers = reports
        .map(
          (report) => Marker(
            point: LatLng(report.latitude, report.longitude),
            width: 44,
            height: 44,
            alignment: Alignment.topCenter,
            child: _ReportPinMarker(
              report: report,
              isSelected: mapProvider.selectedReport?.id == report.id,
              onTap: () => _onMarkerTapped(report),
            ),
          ),
        )
        .toList();

    final currentLocation = mapProvider.currentLocation;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _baliCenter,
            initialZoom: _defaultBaliZoom,
            minZoom: 4,
            maxZoom: 18,
            onMapReady: () {
              _isMapReady = true;
              if (reports.isNotEmpty && !_hasAutoFittedInitialReports) {
                _fitCameraToReports(reports);
              }
            },
            onTap: (_, _) {
              context.read<MapProvider>().selectReport(null);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: _osmTileUrl,
              userAgentPackageName: _userAgentPackage,
              maxNativeZoom: 19,
            ),
            if (currentLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(
                      currentLocation.latitude,
                      currentLocation.longitude,
                    ),
                    width: 26,
                    height: 26,
                    child: const _UserLocationMarker(),
                  ),
                ],
              ),
            MarkerLayer(markers: markers),
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
              backgroundColor: AppColors.surface.withValues(alpha: 0.9),
              foregroundColor: AppColors.textSecondary,
              textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),

        // Indikator refresh non-blocking saat data sudah ada
        if (mapProvider.isLoading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.accent,
              backgroundColor: AppColors.surface,
            ),
          ),

        // Bar filter & jumlah pin aktif di bagian atas peta
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: _RadarTopControls(
            mapProvider: mapProvider,
            visibleCount: reports.length,
          ),
        ),

        // Tombol aksi kanan peta (lokasi GPS & fit semua marker)
        Positioned(
          right: 12,
          bottom: mapProvider.selectedReport != null ? 236 : 92,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MapActionFab(
                heroTag: 'map_radar_fit_all',
                tooltip: 'Sesuaikan Semua Pin',
                icon: Icons.fit_screen_rounded,
                onPressed: reports.isEmpty
                    ? () {
                        if (_isMapReady) {
                          _mapController.move(_baliCenter, _defaultBaliZoom);
                        }
                      }
                    : () => _fitCameraToReports(reports),
              ),
              const SizedBox(height: 10),
              _MapActionFab(
                heroTag: 'map_radar_my_location',
                tooltip: 'Lokasi Saya',
                icon: Icons.my_location_rounded,
                isLoading: mapProvider.isLocating,
                onPressed: mapProvider.isLocating ? null : _centerOnUserLocation,
              ),
            ],
          ),
        ),

        // State kosong: peta tetap tampil dengan info belum ada pin
        if (reports.isEmpty)
          Positioned(
            left: AppTheme.standardPadding,
            right: AppTheme.standardPadding,
            bottom: 84,
            child: _EmptyPinBanner(
              hasActiveFilter: mapProvider.hasActiveFilter,
              onAction: () {
                if (mapProvider.hasActiveFilter) {
                  context.read<MapProvider>().clearFilters();
                } else {
                  _refreshReports();
                }
              },
            ),
          ),

        // Legenda warna keparahan & status saat belum ada marker dipilih
        if (mapProvider.selectedReport == null)
          const Positioned(
            left: 12,
            right: 12,
            bottom: 26,
            child: _RadarLegendBar(),
          ),

        // Preview singkat laporan ketika pin ditekan
        if (mapProvider.selectedReport != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: _ReportPreviewCard(
              report: mapProvider.selectedReport!,
              onClose: () => context.read<MapProvider>().selectReport(null),
              onOpenDetail: () =>
                  _openReportDetail(mapProvider.selectedReport!),
            ),
          ),
      ],
    );
  }
}

class _RadarTopControls extends StatelessWidget {
  final MapProvider mapProvider;
  final int visibleCount;

  const _RadarTopControls({
    required this.mapProvider,
    required this.visibleCount,
  });

  String _shortCategoryLabel(String category) {
    switch (category) {
      case 'road_damage':
        return 'Jalan Rusak';
      case 'sidewalk_hazard':
        return 'Trotoar';
      case 'safety_facility':
        return 'Keselamatan';
      default:
        return category;
    }
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'road_damage':
        return AppColors.severityBahaya;
      case 'sidewalk_hazard':
        return AppColors.severitySedang;
      case 'safety_facility':
        return AppColors.statusDiproses;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.radar_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$visibleCount titik laporan di peta',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (mapProvider.hasActiveFilter)
                InkWell(
                  onTap: () => context.read<MapProvider>().clearFilters(),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      'Reset',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...AppConstants.reportCategories.map((category) {
                  final selected = mapProvider.selectedCategory == category;
                  final tone = _categoryColor(category);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _CompactFilterChip(
                      label: _shortCategoryLabel(category),
                      tone: tone,
                      selected: selected,
                      onTap: () => context
                          .read<MapProvider>()
                          .setCategoryFilter(category),
                    ),
                  );
                }),
                ...AppConstants.reportSeverities.map((severity) {
                  final selected = mapProvider.selectedSeverity == severity;
                  final tone = AppColors.bySeverity(severity);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _CompactFilterChip(
                      label: severity,
                      tone: tone,
                      selected: selected,
                      onTap: () => context
                          .read<MapProvider>()
                          .setSeverityFilter(severity),
                    ),
                  );
                }),
                ...AppConstants.reportStatuses.map((status) {
                  final selected = mapProvider.selectedStatus == status;
                  final tone = AppColors.byStatus(status);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _CompactFilterChip(
                      label: status,
                      tone: tone,
                      selected: selected,
                      onTap: () =>
                          context.read<MapProvider>().setStatusFilter(status),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactFilterChip extends StatelessWidget {
  final String label;
  final Color tone;
  final bool selected;
  final VoidCallback onTap;

  const _CompactFilterChip({
    required this.label,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? tone.withValues(alpha: 0.16)
              : AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? tone : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: tone,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: selected ? tone : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportPinMarker extends StatelessWidget {
  final Report report;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReportPinMarker({
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  IconData _categoryIcon(String category) {
    switch (category.trim()) {
      case 'road_damage':
        return Icons.add_road_rounded;
      case 'sidewalk_hazard':
        return Icons.directions_walk_rounded;
      case 'safety_facility':
        return Icons.traffic_rounded;
      default:
        return Icons.report_problem_rounded;
    }
  }

  IconData _statusBadgeIcon(String status) {
    switch (status.trim().toLowerCase()) {
      case 'selesai':
        return Icons.check_rounded;
      case 'diproses':
        return Icons.build_rounded;
      default:
        return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final severityColor = AppColors.bySeverity(report.severity);
    final statusColor = AppColors.byStatus(report.status);
    final isDone = report.status.trim().toLowerCase() == 'selesai';

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: isSelected ? 36 : 30,
            height: isSelected ? 36 : 30,
            decoration: BoxDecoration(
              color: isDone
                  ? statusColor.withValues(alpha: 0.9)
                  : severityColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.surface,
                width: isSelected ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _categoryIcon(report.category),
              size: isSelected ? 18 : 15,
              color: AppColors.textOnPrimary,
            ),
          ),
          Positioned(
            top: isSelected ? 33 : 28,
            child: Container(
              width: 4,
              height: 8,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : (isDone ? statusColor : severityColor),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Positioned(
            right: -3,
            top: -3,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              child: Icon(
                _statusBadgeIcon(report.status),
                size: 8,
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.statusDiproses.withValues(alpha: 0.24),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: AppColors.statusDiproses,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surface, width: 2.5),
        ),
      ),
    );
  }
}

class _MapActionFab extends StatelessWidget {
  final String heroTag;
  final String tooltip;
  final IconData icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _MapActionFab({
    required this.heroTag,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      tooltip: tooltip,
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.primary,
      onPressed: onPressed,
      child: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : Icon(icon),
    );
  }
}

class _EmptyPinBanner extends StatelessWidget {
  final bool hasActiveFilter;
  final VoidCallback onAction;

  const _EmptyPinBanner({
    required this.hasActiveFilter,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_off_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasActiveFilter
                      ? 'Belum ada pin yang cocok'
                      : 'Belum ada pin laporan',
                  style: textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  hasActiveFilter
                      ? 'Ubah atau reset filter untuk melihat laporan lainnya di peta.'
                      : 'Titik lokasi laporan yang masuk akan tampil otomatis pada peta ini.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAction,
            child: Text(hasActiveFilter ? 'Reset' : 'Muat Ulang'),
          ),
        ],
      ),
    );
  }
}

class _RadarLegendBar extends StatelessWidget {
  const _RadarLegendBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: const SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _LegendIcon(label: 'Jalan', icon: Icons.add_road_rounded),
            SizedBox(width: 10),
            _LegendIcon(label: 'Trotoar', icon: Icons.directions_walk_rounded),
            SizedBox(width: 10),
            _LegendIcon(label: 'Keselamatan', icon: Icons.traffic_rounded),
            SizedBox(width: 12),
            _LegendDot(label: 'Bahaya', color: AppColors.severityBahaya),
            SizedBox(width: 10),
            _LegendDot(label: 'Sedang', color: AppColors.severitySedang),
            SizedBox(width: 10),
            _LegendDot(label: 'Ringan', color: AppColors.severityRingan),
            SizedBox(width: 10),
            _LegendDot(label: 'Diproses', color: AppColors.statusDiproses),
            SizedBox(width: 10),
            _LegendDot(label: 'Selesai', color: AppColors.statusSelesai),
          ],
        ),
      ),
    );
  }
}

class _LegendIcon extends StatelessWidget {
  final String label;
  final IconData icon;

  const _LegendIcon({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendDot({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _ReportPreviewCard extends StatelessWidget {
  final Report report;
  final VoidCallback onClose;
  final VoidCallback onOpenDetail;

  const _ReportPreviewCard({
    required this.report,
    required this.onClose,
    required this.onOpenDetail,
  });

  String _categoryLabel(String category) {
    switch (category) {
      case 'road_damage':
        return 'Jalan Rusak';
      case 'sidewalk_hazard':
        return 'Trotoar & Pejalan Kaki';
      case 'safety_facility':
        return 'Fasilitas Keselamatan';
      default:
        return category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasAddress =
        report.addressLabel != null && report.addressLabel!.trim().isNotEmpty;
    final locationText = hasAddress
        ? report.addressLabel!.trim()
        : '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}';

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewThumbnail(imageUrl: report.imageUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.title,
                        style: textTheme.titleMedium?.copyWith(fontSize: 15),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _categoryLabel(report.category),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              locationText,
                              style: textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup preview',
                  onPressed: onClose,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusBadge.severity(report.severity),
                StatusBadge.status(report.status),
              ],
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Lihat Detail Laporan',
              icon: Icons.open_in_new_rounded,
              onPressed: onOpenDetail,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewThumbnail extends StatelessWidget {
  final String imageUrl;

  const _PreviewThumbnail({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return _fallback();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        trimmed,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 26,
        color: AppColors.textMuted,
      ),
    );
  }
}
