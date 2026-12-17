import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/area_summary.dart';
import '../../providers/map_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/status_badge.dart';

/// Halaman ringkasan statistik laporan berdasarkan 3 kategori terkunci,
/// 3 tingkat keparahan, dan 3 status penyelesaian.
class AreaSummaryScreen extends StatefulWidget {
  const AreaSummaryScreen({super.key});

  @override
  State<AreaSummaryScreen> createState() => _AreaSummaryScreenState();
}

class _AreaSummaryScreenState extends State<AreaSummaryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MapProvider>().loadAreaSummary();
    });
  }

  Future<void> _refreshSummary() async {
    final mapProvider = context.read<MapProvider>();
    await mapProvider.refreshAreaSummary();
    if (!mounted) return;

    if (mapProvider.summaryErrorMessage != null &&
        mapProvider.areaSummary != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mapProvider.summaryErrorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapProvider = context.watch<MapProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan Statistik Area'),
        actions: [
          IconButton(
            tooltip: 'Peta Radar',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/map-radar');
            },
          ),
          IconButton(
            tooltip: 'Laporan Sekitar GPS',
            icon: const Icon(Icons.near_me_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/nearby-reports');
            },
          ),
          IconButton(
            tooltip: 'Perbarui Statistik',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: mapProvider.isLoadingSummary ? null : _refreshSummary,
          ),
        ],
      ),
      body: _buildBody(context, mapProvider),
    );
  }

  Widget _buildBody(BuildContext context, MapProvider mapProvider) {
    final summary = mapProvider.areaSummary;

    if (mapProvider.isLoadingSummary && summary == null) {
      return const AppLoadingView(
        message: 'Memuat ringkasan statistik area...',
      );
    }

    if (mapProvider.summaryErrorMessage != null && summary == null) {
      return AppErrorView(
        message: mapProvider.summaryErrorMessage!,
        onRetry: () => context.read<MapProvider>().loadAreaSummary(),
      );
    }

    if (summary == null || summary.isEmpty) {
      return AppEmptyView(
        title: 'Belum Ada Data Laporan',
        subtitle:
            'Statistik kategori, tingkat keparahan, dan status penyelesaian akan tampil setelah ada laporan masuk.',
        icon: Icons.analytics_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _refreshSummary,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshSummary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mapProvider.isLoadingSummary) ...[
              const LinearProgressIndicator(
                minHeight: 3,
                color: AppColors.accent,
                backgroundColor: AppColors.surface,
              ),
              const SizedBox(height: 12),
            ],
            _TotalSummaryCard(
              summary: summary,
              lastUpdatedAt: mapProvider.summaryLastUpdatedAt,
            ),
            const SizedBox(height: AppTheme.standardPadding),
            _CategoryBreakdownCard(summary: summary),
            const SizedBox(height: AppTheme.standardPadding),
            _SeverityBreakdownCard(summary: summary),
            const SizedBox(height: AppTheme.standardPadding),
            _StatusBreakdownCard(summary: summary),
          ],
        ),
      ),
    );
  }
}

class _TotalSummaryCard extends StatelessWidget {
  final AreaSummary summary;
  final DateTime? lastUpdatedAt;

  const _TotalSummaryCard({
    required this.summary,
    required this.lastUpdatedAt,
  });

  String _formatUpdatedAt(DateTime? time) {
    if (time == null) return 'Baru saja diperbarui';
    final local = time.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return 'Diperbarui pukul $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final doneCount = summary.countForStatus('Selesai');
    final dangerCount = summary.countForSeverity('Bahaya');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  color: AppColors.accent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Laporan Terdata',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textOnPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                    Text(
                      '${summary.totalReports} Laporan',
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.textOnPrimary,
                        fontSize: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroHighlightPill(
                icon: Icons.warning_amber_rounded,
                label: '$dangerCount Bahaya',
              ),
              _HeroHighlightPill(
                icon: Icons.verified_outlined,
                label: '$doneCount Selesai',
              ),
              _HeroHighlightPill(
                icon: Icons.schedule_rounded,
                label: _formatUpdatedAt(lastUpdatedAt),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroHighlightPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroHighlightPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.textOnPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textOnPrimary),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  final AreaSummary summary;

  const _CategoryBreakdownCard({required this.summary});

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

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'road_damage':
        return Icons.add_road_rounded;
      case 'sidewalk_hazard':
        return Icons.directions_walk_rounded;
      case 'safety_facility':
        return Icons.traffic_rounded;
      default:
        return Icons.category_outlined;
    }
  }

  Color _categoryTone(String category) {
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.category_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Berdasarkan Kategori Masalah',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...AppConstants.reportCategories.asMap().entries.map((entry) {
              final index = entry.key;
              final category = entry.value;
              final count = summary.countForCategory(category);
              final ratio = summary.ratioOf(count);
              final tone = _categoryTone(category);
              final isLast = index == AppConstants.reportCategories.length - 1;

              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                child: _MetricProgressRow(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: tone.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _categoryIcon(category),
                          size: 16,
                          color: tone,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _categoryLabel(category),
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              category,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  count: count,
                  ratio: ratio,
                  barColor: tone,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SeverityBreakdownCard extends StatelessWidget {
  final AreaSummary summary;

  const _SeverityBreakdownCard({required this.summary});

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
                  Icons.warning_amber_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Berdasarkan Tingkat Keparahan',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...AppConstants.reportSeverities.asMap().entries.map((entry) {
              final index = entry.key;
              final severity = entry.value;
              final count = summary.countForSeverity(severity);
              final ratio = summary.ratioOf(count);
              final tone = AppColors.bySeverity(severity);
              final isLast = index == AppConstants.reportSeverities.length - 1;

              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                child: _MetricProgressRow(
                  leading: StatusBadge.severity(severity),
                  count: count,
                  ratio: ratio,
                  barColor: tone,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  final AreaSummary summary;

  const _StatusBreakdownCard({required this.summary});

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
                  Icons.task_alt_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Berdasarkan Status Penyelesaian',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...AppConstants.reportStatuses.asMap().entries.map((entry) {
              final index = entry.key;
              final status = entry.value;
              final count = summary.countForStatus(status);
              final ratio = summary.ratioOf(count);
              final tone = AppColors.byStatus(status);
              final isLast = index == AppConstants.reportStatuses.length - 1;

              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                child: _MetricProgressRow(
                  leading: StatusBadge.status(status),
                  count: count,
                  ratio: ratio,
                  barColor: tone,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _MetricProgressRow extends StatelessWidget {
  final Widget leading;
  final int count;
  final double ratio;
  final Color barColor;

  const _MetricProgressRow({
    required this.leading,
    required this.count,
    required this.ratio,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (ratio * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Align(alignment: Alignment.centerLeft, child: leading)),
            const SizedBox(width: 12),
            Text(
              '$count ($percent%)',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            color: barColor,
            backgroundColor: AppColors.background,
          ),
        ),
      ],
    );
  }
}
