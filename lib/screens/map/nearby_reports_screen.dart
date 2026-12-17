import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../providers/map_provider.dart';
import '../../repositories/location_repository.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/report_card.dart';

/// Halaman daftar laporan infrastruktur jalan terdekat berdasarkan GPS perangkat.
class NearbyReportsScreen extends StatefulWidget {
  const NearbyReportsScreen({super.key});

  @override
  State<NearbyReportsScreen> createState() => _NearbyReportsScreenState();
}

class _NearbyReportsScreenState extends State<NearbyReportsScreen> {
  static const List<double?> _radiusOptionsMeters = [
    null,
    1000,
    5000,
    10000,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MapProvider>().loadNearbyReports();
    });
  }

  Future<void> _reloadNearby() async {
    await context.read<MapProvider>().loadNearbyReports(refresh: true);
  }

  Future<void> _openReportDetail(String reportId) async {
    await Navigator.pushNamed(
      context,
      '/report-detail',
      arguments: reportId,
    );
    if (!mounted) return;
    await context.read<MapProvider>().loadNearbyReports(refresh: true);
  }

  String _radiusLabel(double? radiusMeters) {
    if (radiusMeters == null) return 'Semua';
    if (radiusMeters < 1000) return '≤ ${radiusMeters.round()} m';
    return '≤ ${(radiusMeters / 1000).round()} km';
  }

  @override
  Widget build(BuildContext context) {
    final mapProvider = context.watch<MapProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Sekitar GPS'),
        actions: [
          IconButton(
            tooltip: 'Peta Radar',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/map-radar');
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
            tooltip: 'Perbarui Lokasi & Daftar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: mapProvider.isLoadingNearby ? null : _reloadNearby,
          ),
        ],
      ),
      body: Column(
        children: [
          if (mapProvider.currentLocation != null &&
              mapProvider.nearbyErrorMessage == null)
            _NearbyGpsHeader(
              location: mapProvider.currentLocation!,
              totalCount: mapProvider.nearbyReports.length,
              selectedRadiusMeters: mapProvider.maxRadiusMeters,
              radiusOptions: _radiusOptionsMeters,
              radiusLabelBuilder: _radiusLabel,
              onSelectRadius: (radius) {
                context.read<MapProvider>().setMaxRadiusMeters(radius);
              },
            ),
          Expanded(
            child: _buildBody(context, mapProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, MapProvider mapProvider) {
    final items = mapProvider.nearbyReports;

    if (mapProvider.isLoadingNearby && items.isEmpty) {
      return const AppLoadingView(
        message: 'Mengambil posisi GPS & menghitung jarak laporan...',
      );
    }

    if (mapProvider.nearbyErrorMessage != null) {
      if (mapProvider.hasNearbyLocationError) {
        return _GpsErrorGuidanceView(
          failureType: mapProvider.nearbyLocationFailureType!,
          message: mapProvider.nearbyErrorMessage!,
          isRetrying: mapProvider.isLoadingNearby,
          onOpenSettings: () async {
            await context.read<MapProvider>().openNearbyLocationSettings();
          },
          onRetry: _reloadNearby,
        );
      }

      return AppErrorView(
        message: mapProvider.nearbyErrorMessage!,
        onRetry: _reloadNearby,
      );
    }

    if (items.isEmpty) {
      final hasRadiusFilter = mapProvider.maxRadiusMeters != null &&
          mapProvider.allNearbyReports.isNotEmpty;

      return AppEmptyView(
        title: hasRadiusFilter
            ? 'Tidak Ada Laporan dalam Radius Ini'
            : 'Belum Ada Laporan di Sekitar',
        subtitle: hasRadiusFilter
            ? 'Perluas pilihan radius jarak atau tampilkan semua laporan untuk melihat titik terdekat.'
            : 'Belum ada laporan infrastruktur jalan yang tersedia untuk dihitung jaraknya.',
        icon: Icons.near_me_disabled_outlined,
        actionLabel: hasRadiusFilter ? 'Tampilkan Semua' : 'Muat Ulang',
        onAction: () {
          if (hasRadiusFilter) {
            context.read<MapProvider>().setMaxRadiusMeters(null);
          } else {
            _reloadNearby();
          }
        },
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _reloadNearby,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          return ReportCard(
            report: item.report,
            distanceLabel: mapProvider.formatDistance(item.distanceMeters),
            onTap: () => _openReportDetail(item.report.id),
          );
        },
      ),
    );
  }
}

class _NearbyGpsHeader extends StatelessWidget {
  final LocationCoordinates location;
  final int totalCount;
  final double? selectedRadiusMeters;
  final List<double?> radiusOptions;
  final String Function(double?) radiusLabelBuilder;
  final ValueChanged<double?> onSelectRadius;

  const _NearbyGpsHeader({
    required this.location,
    required this.totalCount,
    required this.selectedRadiusMeters,
    required this.radiusOptions,
    required this.radiusLabelBuilder,
    required this.onSelectRadius,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accuracyText = location.accuracyMeters != null
        ? ' • akurasi ±${location.accuracyMeters!.round()} m'
        : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.standardPadding,
        12,
        AppTheme.standardPadding,
        12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.statusSelesai.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.gps_fixed_rounded,
                  size: 18,
                  color: AppColors.statusSelesai,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalCount laporan diurutkan dari terdekat',
                      style: textTheme.titleMedium?.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'GPS: ${location.latitude.toStringAsFixed(5)}, '
                      '${location.longitude.toStringAsFixed(5)}$accuracyText',
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: radiusOptions.map((radius) {
                final isSelected = selectedRadiusMeters == radius;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(radiusLabelBuilder(radius)),
                    selected: isSelected,
                    onSelected: (_) => onSelectRadius(radius),
                    selectedColor: AppColors.primary.withValues(alpha: 0.14),
                    labelStyle: textTheme.bodySmall?.copyWith(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _GpsErrorGuidanceView extends StatelessWidget {
  final LocationFailureType failureType;
  final String message;
  final bool isRetrying;
  final Future<void> Function() onOpenSettings;
  final Future<void> Function() onRetry;

  const _GpsErrorGuidanceView({
    required this.failureType,
    required this.message,
    required this.isRetrying,
    required this.onOpenSettings,
    required this.onRetry,
  });

  String get _title {
    switch (failureType) {
      case LocationFailureType.serviceDisabled:
        return 'Layanan GPS Tidak Aktif';
      case LocationFailureType.permissionDenied:
        return 'Izin Lokasi Ditolak';
      case LocationFailureType.permissionDeniedForever:
        return 'Izin Lokasi Ditolak Permanen';
      case LocationFailureType.timeout:
        return 'Sinyal GPS Melebihi Batas Waktu';
      case LocationFailureType.unknown:
        return 'Gagal Mengambil Lokasi GPS';
    }
  }

  List<String> get _guidanceSteps {
    switch (failureType) {
      case LocationFailureType.serviceDisabled:
        return const [
          'Buka Pengaturan Lokasi perangkat atau tarik panel Quick Settings.',
          'Aktifkan fitur Lokasi / GPS pada perangkat Anda.',
          'Kembali ke CekJalan lalu tekan tombol Coba Lagi.',
        ];
      case LocationFailureType.permissionDeniedForever:
        return const [
          'Tekan tombol Buka Pengaturan Aplikasi di bawah ini.',
          'Pilih menu Izin (Permissions) lalu ketuk Lokasi (Location).',
          'Pilih "Izinkan saat aplikasi digunakan", lalu tekan Coba Lagi.',
        ];
      case LocationFailureType.permissionDenied:
        return const [
          'Tekan tombol Coba Lagi untuk memunculkan dialog izin lokasi.',
          'Pilih "Saat aplikasi digunakan" agar jarak laporan dapat dihitung.',
        ];
      case LocationFailureType.timeout:
        return const [
          'Pastikan GPS aktif dan berada di area dengan sinyal cukup baik.',
          'Tekan tombol Coba Lagi untuk membaca koordinat GPS ulang.',
        ];
      case LocationFailureType.unknown:
        return const [
          'Periksa pengaturan lokasi dan koneksi perangkat Anda.',
          'Tekan tombol Coba Lagi untuk mengambil ulang koordinat GPS.',
        ];
    }
  }

  bool get _canOpenSettings =>
      failureType == LocationFailureType.serviceDisabled ||
      failureType == LocationFailureType.permissionDeniedForever;

  String get _settingsButtonLabel =>
      failureType == LocationFailureType.serviceDisabled
          ? 'Buka Pengaturan GPS'
          : 'Buka Pengaturan Aplikasi';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.standardPadding * 1.5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_off_rounded,
                size: 56,
                color: AppColors.severityBahaya,
              ),
              const SizedBox(height: 12),
              Text(
                _title,
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.standardPadding),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.standardPadding),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.help_outline_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Panduan Aktivasi Lokasi',
                          style: textTheme.titleMedium?.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._guidanceSteps.asMap().entries.map((entry) {
                      final index = entry.key + 1;
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == _guidanceSteps.length ? 0 : 8,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$index. ',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.standardPadding),
              if (_canOpenSettings) ...[
                PrimaryButton(
                  label: _settingsButtonLabel,
                  icon: Icons.settings_outlined,
                  onPressed: isRetrying ? null : () => onOpenSettings(),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: isRetrying ? null : () => onRetry(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ] else
                PrimaryButton(
                  label: 'Coba Lagi',
                  icon: Icons.refresh_rounded,
                  isLoading: isRetrying,
                  onPressed: () => onRetry(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
