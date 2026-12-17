import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../models/report.dart';
import '../../models/report_followup.dart';
import '../../providers/report_detail_provider.dart';
import '../../repositories/location_repository.dart';
import '../../repositories/report_repository.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';

/// Halaman detail laporan infrastruktur jalan dan riwayat tindak lanjut petugas.
class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  bool _hasInitialized = false;
  String _reportId = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasInitialized) {
      return;
    }
    _hasInitialized = true;
    _reportId = _extractReportId(ModalRoute.of(context)?.settings.arguments);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<ReportDetailProvider>().loadReportDetail(_reportId);
    });
  }

  String _extractReportId(Object? arguments) {
    if (arguments is String) {
      return arguments.trim();
    }
    if (arguments is Map) {
      final rawId = arguments['reportId'] ?? arguments['id'];
      return rawId?.toString().trim() ?? '';
    }
    return '';
  }

  Future<void> _openPetugasFollowUp(String reportId) async {
    await Navigator.pushNamed(
      context,
      '/petugas-followup',
      arguments: reportId,
    );
    if (!mounted) {
      return;
    }
    await context.read<ReportDetailProvider>().refresh();
  }

  void _showImagePreview(String imageUrl, String title) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.textPrimary,
          insetPadding: const EdgeInsets.all(AppTheme.standardPadding),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.borderRadius),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(dialogContext)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: AppColors.textOnPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppTheme.borderRadius),
                  ),
                  child: InteractiveViewer(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 56,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportDetailProvider>();
    final report = provider.report;
    final showPetugasButton = !provider.isLoading &&
        provider.errorMessage == null &&
        report != null &&
        provider.isPetugas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Laporan'),
        actions: [
          if (_reportId.isNotEmpty)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: provider.isLoading
                  ? null
                  : () => provider.loadReportDetail(_reportId, isRefresh: true),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: _buildBody(context, provider),
      bottomNavigationBar: showPetugasButton
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.all(AppTheme.standardPadding),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: PrimaryButton(
                  label: 'Tindak Lanjuti Laporan',
                  icon: Icons.assignment_turned_in_outlined,
                  onPressed: () => _openPetugasFollowUp(report.id),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody(BuildContext context, ReportDetailProvider provider) {
    if (provider.isLoading) {
      return const AppLoadingView(message: 'Memuat detail laporan...');
    }

    if (provider.errorMessage != null) {
      return AppErrorView(
        message: provider.errorMessage!,
        onRetry: () => provider.loadReportDetail(_reportId),
      );
    }

    final report = provider.report;
    if (report == null) {
      if (_reportId.isEmpty) {
        return AppEmptyView(
          title: 'ID Laporan Tidak Tersedia',
          subtitle:
              'Buka halaman ini dari daftar laporan atau peta untuk melihat detail.',
          icon: Icons.description_outlined,
          actionLabel: 'Kembali',
          onAction: () => Navigator.of(context).maybePop(),
        );
      }

      return AppEmptyView(
        title: 'Laporan Tidak Ditemukan',
        subtitle: 'Data laporan tidak tersedia atau sudah dihapus.',
        icon: Icons.inbox_outlined,
        actionLabel: 'Muat Ulang',
        onAction: () => provider.loadReportDetail(_reportId),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.loadReportDetail(_reportId, isRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NetworkPhotoCard(
              imageUrl: report.imageUrl,
              height: 220,
              emptyMessage: 'Foto laporan belum tersedia.',
              onTap: report.imageUrl.trim().isNotEmpty
                  ? () => _showImagePreview(report.imageUrl, 'Foto Laporan')
                  : null,
            ),
            const SizedBox(height: AppTheme.standardPadding),
            _ReportHeaderSection(report: report),
            const SizedBox(height: AppTheme.standardPadding),
            _DescriptionSection(description: report.description),
            const SizedBox(height: AppTheme.standardPadding),
            _LocationSection(
              report: report,
              isPetugas: provider.isPetugas,
              isCalculatingDistance: provider.isCalculatingDistance,
              petugasCoordinates: provider.petugasCoordinates,
              formattedDistance: provider.formattedDistanceFromPetugas,
              estimatedTravelTime: provider.formattedEstimatedTravelTime,
              distanceErrorMessage: provider.distanceErrorMessage,
              distanceFailureType: provider.distanceFailureType,
              onRetryDistance: () => provider.computePetugasDistance(),
              onOpenLocationSettings: () =>
                  provider.openDistanceLocationSettings(),
            ),
            if (provider.isPetugas) ...[
              const SizedBox(height: AppTheme.standardPadding),
              _ReporterInfoSection(
                report: report,
                reporterSummary: provider.reporterSummary,
              ),
            ],
            if (report.status == 'Selesai') ...[
              const SizedBox(height: AppTheme.standardPadding),
              _ProofSection(
                proofImageUrl: provider.effectiveProofImageUrl,
                onTapImage: (url) =>
                    _showImagePreview(url, 'Bukti Perbaikan'),
              ),
            ],
            const SizedBox(height: AppTheme.standardPadding),
            _FollowupHistorySection(
              followups: provider.followups,
              onTapProofImage: (url) =>
                  _showImagePreview(url, 'Bukti Tindak Lanjut'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportHeaderSection extends StatelessWidget {
  final Report report;

  const _ReportHeaderSection({required this.report});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              report.title,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusBadge.status(report.status),
                StatusBadge.severity(report.severity),
                _CategoryChip(category: report.category),
              ],
            ),
            if (report.createdAt != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Dilaporkan: ${_formatDateTime(report.createdAt!)}',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String category;

  const _CategoryChip({required this.category});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _categoryIcon(category),
            size: 14,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            _categoryLabel(category),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionSection extends StatelessWidget {
  final String description;

  const _DescriptionSection({required this.description});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notes_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text('Deskripsi Masalah', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description.trim().isNotEmpty
                  ? description
                  : 'Tidak ada deskripsi tambahan.',
              style: textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSection extends StatelessWidget {
  final Report report;
  final bool isPetugas;
  final bool isCalculatingDistance;
  final LocationCoordinates? petugasCoordinates;
  final String? formattedDistance;
  final String? estimatedTravelTime;
  final String? distanceErrorMessage;
  final LocationFailureType? distanceFailureType;
  final VoidCallback? onRetryDistance;
  final VoidCallback? onOpenLocationSettings;

  const _LocationSection({
    required this.report,
    this.isPetugas = false,
    this.isCalculatingDistance = false,
    this.petugasCoordinates,
    this.formattedDistance,
    this.estimatedTravelTime,
    this.distanceErrorMessage,
    this.distanceFailureType,
    this.onRetryDistance,
    this.onOpenLocationSettings,
  });

  bool get _canOpenSettings =>
      distanceFailureType == LocationFailureType.serviceDisabled ||
      distanceFailureType == LocationFailureType.permissionDeniedForever;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasAddress = report.addressLabel != null &&
        report.addressLabel!.trim().isNotEmpty;
    final coordsText =
        '${report.latitude.toStringAsFixed(6)}, ${report.longitude.toStringAsFixed(6)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text('Lokasi & Koordinat GPS', style: textTheme.titleMedium),
              ],
            ),
            if (hasAddress) ...[
              const SizedBox(height: 8),
              Text(
                report.addressLabel!.trim(),
                style: textTheme.bodyLarge,
              ),
            ],
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.gps_fixed_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'GPS: $coordsText',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isPetugas) ...[
              const SizedBox(height: 10),
              _buildPetugasDistanceBox(context, textTheme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPetugasDistanceBox(BuildContext context, TextTheme textTheme) {
    if (isCalculatingDistance) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Mengambil posisi GPS Anda untuk menghitung jarak...',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (formattedDistance != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.near_me_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jarak dari lokasi Anda: $formattedDistance',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (estimatedTravelTime != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Estimasi waktu tempuh: $estimatedTravelTime',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onRetryDistance != null)
                  IconButton(
                    tooltip: 'Perbarui lokasi & hitung ulang jarak',
                    onPressed: onRetryDistance,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                  ),
              ],
            ),
          ),
          if (petugasCoordinates != null) ...[
            const SizedBox(height: 10),
            _PetugasRouteMiniMap(
              petugasCoordinates: petugasCoordinates!,
              reportCoordinates: LatLng(report.latitude, report.longitude),
              formattedDistance: formattedDistance!,
              estimatedTravelTime: estimatedTravelTime,
            ),
          ],
        ],
      );
    }

    if (distanceErrorMessage != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.severityBahaya.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.severityBahaya.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_off_rounded,
                  size: 18,
                  color: AppColors.severityBahaya,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lokasi GPS Wajib Aktif untuk Petugas',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.severityBahaya,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        distanceErrorMessage!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (_canOpenSettings && onOpenLocationSettings != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onOpenLocationSettings,
                      icon: const Icon(Icons.settings_outlined, size: 16),
                      label: Text(
                        distanceFailureType ==
                                LocationFailureType.serviceDisabled
                            ? 'Aktifkan GPS'
                            : 'Pengaturan Izin',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (onRetryDistance != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRetryDistance,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Hitung Ulang'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _PetugasRouteMiniMap extends StatefulWidget {
  final LocationCoordinates petugasCoordinates;
  final LatLng reportCoordinates;
  final String formattedDistance;
  final String? estimatedTravelTime;

  const _PetugasRouteMiniMap({
    required this.petugasCoordinates,
    required this.reportCoordinates,
    required this.formattedDistance,
    required this.estimatedTravelTime,
  });

  @override
  State<_PetugasRouteMiniMap> createState() => _PetugasRouteMiniMapState();
}

class _PetugasRouteMiniMapState extends State<_PetugasRouteMiniMap> {
  static const String _osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _userAgentPackage = 'com.undiksha.cekjalan';

  final MapController _mapController = MapController();
  bool _isMapReady = false;

  LatLng get _petugasPoint => LatLng(
        widget.petugasCoordinates.latitude,
        widget.petugasCoordinates.longitude,
      );

  @override
  void didUpdateWidget(covariant _PetugasRouteMiniMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final coordsChanged =
        oldWidget.petugasCoordinates.latitude !=
                widget.petugasCoordinates.latitude ||
            oldWidget.petugasCoordinates.longitude !=
                widget.petugasCoordinates.longitude ||
            oldWidget.reportCoordinates != widget.reportCoordinates;
    if (coordsChanged && _isMapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fitRouteBounds();
        }
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _fitRouteBounds() {
    if (!_isMapReady || !mounted) return;

    final start = _petugasPoint;
    final end = widget.reportCoordinates;
    final isSamePoint =
        (start.latitude - end.latitude).abs() < 0.0001 &&
            (start.longitude - end.longitude).abs() < 0.0001;

    if (isSamePoint) {
      _mapController.move(end, 16.0);
      return;
    }

    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [start, end],
        padding: const EdgeInsets.fromLTRB(48, 64, 48, 56),
        maxZoom: 16.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final petugasPoint = _petugasPoint;
    final reportPoint = widget.reportCoordinates;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      child: Container(
        height: 230,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: reportPoint,
                initialZoom: 13.5,
                minZoom: 4,
                maxZoom: 18,
                onMapReady: () {
                  _isMapReady = true;
                  _fitRouteBounds();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _osmTileUrl,
                  userAgentPackageName: _userAgentPackage,
                  maxNativeZoom: 19,
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [petugasPoint, reportPoint],
                      color: AppColors.statusDiproses,
                      strokeWidth: 4.0,
                      pattern: const StrokePattern.dotted(spacingFactor: 1.9),
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: petugasPoint,
                      width: 110,
                      height: 52,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.statusDiproses,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.textPrimary
                                      .withValues(alpha: 0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Text(
                              'Posisi Anda',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: AppColors.textOnPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.statusDiproses,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.textPrimary
                                      .withValues(alpha: 0.25),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Marker(
                      point: reportPoint,
                      width: 110,
                      height: 56,
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.severityBahaya,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.textPrimary
                                      .withValues(alpha: 0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Text(
                              'Lokasi Laporan',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: AppColors.textOnPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.location_on_rounded,
                            size: 32,
                            color: AppColors.severityBahaya,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap',
                  backgroundColor: AppColors.surface.withValues(alpha: 0.85),
                  foregroundColor: AppColors.textSecondary,
                  textStyle: textTheme.bodySmall?.copyWith(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            // Callout estimasi jarak & waktu tempuh di pojok kiri atas peta
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.directions_rounded,
                      size: 18,
                      color: AppColors.statusDiproses,
                    ),
                    const SizedBox(width: 7),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.formattedDistance,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 13,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.estimatedTravelTime != null)
                          Text(
                            widget.estimatedTravelTime!,
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tombol pusatkan ulang dua titik rute
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: AppColors.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(8),
                elevation: 2,
                child: InkWell(
                  onTap: _fitRouteBounds,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      Icons.fit_screen_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReporterInfoSection extends StatelessWidget {
  final Report report;
  final ReporterSummary? reporterSummary;

  const _ReporterInfoSection({
    required this.report,
    required this.reporterSummary,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasProfile = reporterSummary != null;
    final reporterName = reporterSummary?.displayName.trim().isNotEmpty == true
        ? reporterSummary!.displayName.trim()
        : 'Pelapor Terdaftar (Profil belum lengkap)';
    final reporterRole = reporterSummary?.role.trim().isNotEmpty == true
        ? reporterSummary!.role.trim()
        : 'Pelapor';
    final reporterId = report.userId.trim().isNotEmpty
        ? report.userId.trim()
        : (reporterSummary?.id.trim().isNotEmpty == true
            ? reporterSummary!.id.trim()
            : 'Tidak tersedia');

    final hasValidCoords = report.latitude.isFinite &&
        report.longitude.isFinite &&
        (report.latitude != 0.0 || report.longitude != 0.0);
    final hasPhoto = report.imageUrl.trim().isNotEmpty;
    final cvVerificationText = report.isCvCorrected
        ? 'Kategori dikoreksi manual oleh pelapor'
        : (report.cvSuggestedCategory != null &&
                report.cvSuggestedCategory!.trim().isNotEmpty)
            ? 'Sesuai klasifikasi awal AI (${_categoryLabel(report.cvSuggestedCategory!)})'
            : 'Dikirim tanpa pemindaian AI';

    final badgeColor =
        hasProfile ? AppColors.statusSelesai : AppColors.statusMenunggu;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.badge_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Informasi Pelapor',
                    style: textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    hasProfile ? 'Akun Terverifikasi' : 'Profil Terbatas',
                    style: textTheme.bodySmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ReporterInfoRow(
              icon: Icons.person_outline_rounded,
              label: 'Nama Pelapor',
              value: reporterName,
            ),
            const SizedBox(height: 8),
            _ReporterInfoRow(
              icon: Icons.verified_user_outlined,
              label: 'Peran Akun',
              value: reporterRole,
            ),
            const SizedBox(height: 8),
            _ReporterInfoRow(
              icon: Icons.fingerprint_rounded,
              label: 'ID Pelapor',
              value: reporterId,
            ),
            if (reporterSummary?.registeredAt != null) ...[
              const SizedBox(height: 8),
              _ReporterInfoRow(
                icon: Icons.event_available_outlined,
                label: 'Terdaftar Sejak',
                value: _formatDateTime(reporterSummary!.registeredAt!),
              ),
            ],
            const Divider(height: 22, color: AppColors.border),
            Text(
              'Catatan Validasi Keaslian',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _VerificationChecklistItem(
              isOk: hasPhoto,
              text: hasPhoto
                  ? 'Foto kondisi lapangan terlampir'
                  : 'Foto kondisi lapangan tidak tersedia',
            ),
            const SizedBox(height: 6),
            _VerificationChecklistItem(
              isOk: hasValidCoords,
              text: hasValidCoords
                  ? 'Koordinat GPS laporan tercatat'
                  : 'Koordinat GPS perlu diperiksa ulang',
            ),
            const SizedBox(height: 6),
            _VerificationChecklistItem(
              isOk: true,
              text: cvVerificationText,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReporterInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ReporterInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _VerificationChecklistItem extends StatelessWidget {
  final bool isOk;
  final String text;

  const _VerificationChecklistItem({
    required this.isOk,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final tone = isOk ? AppColors.statusSelesai : AppColors.severitySedang;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isOk ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
          size: 16,
          color: tone,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
        ),
      ],
    );
  }
}

class _ProofSection extends StatelessWidget {
  final String? proofImageUrl;
  final void Function(String url) onTapImage;

  const _ProofSection({
    required this.proofImageUrl,
    required this.onTapImage,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final url = proofImageUrl?.trim() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: AppColors.statusSelesai,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bukti Perbaikan',
                    style: textTheme.titleMedium,
                  ),
                ),
                const StatusBadge.status('Selesai'),
              ],
            ),
            const SizedBox(height: 12),
            _NetworkPhotoCard(
              imageUrl: url,
              height: 190,
              emptyMessage: 'Foto bukti perbaikan belum tersedia.',
              onTap: url.isNotEmpty ? () => onTapImage(url) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowupHistorySection extends StatelessWidget {
  final List<ReportFollowup> followups;
  final void Function(String url) onTapProofImage;

  const _FollowupHistorySection({
    required this.followups,
    required this.onTapProofImage,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.history_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Riwayat Tindak Lanjut (${followups.length})',
              style: textTheme.titleLarge,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (followups.isEmpty)
          const Card(
            child: AppEmptyView(
              title: 'Belum Ada Tindak Lanjut',
              subtitle:
                  'Laporan ini belum memiliki catatan tindak lanjut dari petugas.',
              icon: Icons.history_toggle_off_rounded,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: followups.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = followups[index];
              final proofUrl = item.proofImageUrl?.trim() ?? '';

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.standardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (item.previousStatus.trim().isNotEmpty) ...[
                            StatusBadge.status(item.previousStatus),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                          ],
                          StatusBadge.status(item.newStatus),
                        ],
                      ),
                      if (item.createdAt != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _formatDateTime(item.createdAt!),
                          style: textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        item.note.trim().isNotEmpty
                            ? item.note
                            : 'Tidak ada catatan.',
                        style: textTheme.bodyLarge,
                      ),
                      if (proofUrl.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _NetworkPhotoCard(
                          imageUrl: proofUrl,
                          height: 150,
                          emptyMessage: 'Foto bukti tidak tersedia.',
                          onTap: () => onTapProofImage(proofUrl),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _NetworkPhotoCard extends StatelessWidget {
  final String imageUrl;
  final double height;
  final String emptyMessage;
  final VoidCallback? onTap;

  const _NetworkPhotoCard({
    required this.imageUrl,
    required this.height,
    required this.emptyMessage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUrl = imageUrl.trim();

    if (cleanUrl.isEmpty) {
      return _PhotoPlaceholder(
        height: height,
        icon: Icons.image_not_supported_outlined,
        message: emptyMessage,
      );
    }

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.borderRadius),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                cleanUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) {
                    return child;
                  }
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                },
                errorBuilder: (_, _, _) => _PhotoPlaceholder(
                  height: height,
                  icon: Icons.broken_image_outlined,
                  message: 'Gagal memuat foto.',
                ),
              ),
              if (onTap != null)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.zoom_in_rounded,
                          size: 14,
                          color: AppColors.textOnPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Perbesar',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textOnPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  final double height;
  final IconData icon;
  final String message;

  const _PhotoPlaceholder({
    required this.height,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

String _categoryLabel(String category) {
  switch (category.trim()) {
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

IconData _categoryIcon(String category) {
  switch (category.trim()) {
    case 'road_damage':
      return Icons.add_road_rounded;
    case 'sidewalk_hazard':
      return Icons.directions_walk_rounded;
    case 'safety_facility':
      return Icons.traffic_rounded;
    default:
      return Icons.report_problem_outlined;
  }
}

String _formatDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year.toString();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/$year $hour:$minute';
}
