import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/report_card.dart';

/// Halaman beranda yang menampilkan feed laporan infrastruktur jalan terbaru.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FeedProvider>().loadLatestReports();
    });
  }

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
    final authProvider = context.watch<AuthProvider>();
    final feedProvider = context.watch<FeedProvider>();
    final currentUser = authProvider.currentUser;
    final isPetugas =
        (currentUser?.role ?? '').trim().toLowerCase() == 'petugas';
    final userName = (currentUser != null && currentUser.fullName.isNotEmpty)
        ? currentUser.fullName
        : 'Pengguna';
    final rawRole = currentUser?.role.trim() ?? '';
    final roleLabel = rawRole.isNotEmpty ? rawRole : 'Pelapor';

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Cari & Filter Laporan',
            icon: const Icon(Icons.search_rounded),
            onPressed: () {
              Navigator.pushNamed(context, '/search-filter');
            },
          ),
          if (!isPetugas) ...[
            IconButton(
              tooltip: 'Riwayat Laporan Saya',
              icon: const Icon(Icons.assignment_outlined),
              onPressed: () {
                Navigator.pushNamed(context, '/my-reports');
              },
            ),
            IconButton(
              tooltip: 'Draft Offline',
              icon: const Icon(Icons.cloud_off_outlined),
              onPressed: () {
                Navigator.pushNamed(context, '/offline-draft');
              },
            ),
          ],
          IconButton(
            tooltip: 'Profil Saya',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
        ],
      ),
      floatingActionButton: isPetugas
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                Navigator.pushNamed(context, '/cv-scan');
              },
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Lapor Kerusakan'),
            ),
      body: Column(
        children: [
          _buildHeaderAndFilters(
            context,
            userName: userName,
            roleLabel: roleLabel,
            isPetugas: isPetugas,
            feedProvider: feedProvider,
          ),
          Expanded(
            child: _buildFeedBody(feedProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderAndFilters(
    BuildContext context, {
    required String userName,
    required String roleLabel,
    required bool isPetugas,
    required FeedProvider feedProvider,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final hasActiveFilter = feedProvider.selectedCategory != null ||
        feedProvider.selectedStatus != null;

    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.standardPadding,
        12,
        AppTheme.standardPadding,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $userName',
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPetugas
                          ? 'Pantau dan tindak lanjuti laporan masuk'
                          : 'Pantau kondisi infrastruktur jalan Bali',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPetugas ? AppColors.accent : AppColors.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (isPetugas ? AppColors.accent : AppColors.primary)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  roleLabel,
                  style: textTheme.bodySmall?.copyWith(
                    color: isPetugas ? AppColors.severitySedang : AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (isPetugas) ...[
            const SizedBox(height: 12),
            _buildPetugasSummaryCard(context, feedProvider),
          ],
          const SizedBox(height: 12),
          _buildSpatialMenuBar(context),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...AppConstants.reportCategories.map((category) {
                        final selected =
                            feedProvider.selectedCategory == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(_categoryLabel(category)),
                            selected: selected,
                            onSelected: (_) {
                              context
                                  .read<FeedProvider>()
                                  .setFeedCategoryFilter(category);
                            },
                            selectedColor:
                                AppColors.primary.withValues(alpha: 0.14),
                            labelStyle: textTheme.bodySmall?.copyWith(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                        );
                      }),
                      ...AppConstants.reportStatuses.map((status) {
                        final selected = feedProvider.selectedStatus == status;
                        final statusColor = AppColors.byStatus(status);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status),
                            selected: selected,
                            onSelected: (_) {
                              context
                                  .read<FeedProvider>()
                                  .setFeedStatusFilter(status);
                            },
                            selectedColor: statusColor.withValues(alpha: 0.14),
                            labelStyle: textTheme.bodySmall?.copyWith(
                              color: selected
                                  ? statusColor
                                  : AppColors.textSecondary,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: selected ? statusColor : AppColors.border,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              if (hasActiveFilter)
                IconButton(
                  tooltip: 'Reset Filter Cepat',
                  icon: const Icon(
                    Icons.filter_alt_off_outlined,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    context.read<FeedProvider>().clearFeedFilters();
                  },
                ),
              IconButton(
                tooltip: 'Pencarian & Filter Lanjutan',
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                ),
                onPressed: () {
                  Navigator.pushNamed(context, '/search-filter');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpatialMenuBar(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SpatialShortcutButton(
            icon: Icons.map_rounded,
            label: 'Peta Semua Pin',
            isHighlighted: true,
            onTap: () => Navigator.pushNamed(context, '/map-radar'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SpatialShortcutButton(
            icon: Icons.near_me_outlined,
            label: 'Sekitar GPS',
            onTap: () => Navigator.pushNamed(context, '/nearby-reports'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SpatialShortcutButton(
            icon: Icons.bar_chart_rounded,
            label: 'Statistik Area',
            onTap: () => Navigator.pushNamed(context, '/area-summary'),
          ),
        ),
      ],
    );
  }

  Widget _buildPetugasSummaryCard(
    BuildContext context,
    FeedProvider feedProvider,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final pendingCount = feedProvider.pendingReportsCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.pending_actions_rounded,
            color: AppColors.primary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Laporan Menunggu Tindak Lanjut',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$pendingCount Laporan Berstatus Menunggu',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedBody(FeedProvider feedProvider) {
    final reports = feedProvider.reports;
    final hasFilter = feedProvider.selectedCategory != null ||
        feedProvider.selectedStatus != null;

    if (feedProvider.isLoading && reports.isEmpty) {
      return const AppLoadingView(message: 'Memuat laporan terbaru...');
    }

    if (feedProvider.errorMessage != null && reports.isEmpty) {
      return AppErrorView(
        message: feedProvider.errorMessage!,
        onRetry: () => context.read<FeedProvider>().loadLatestReports(),
      );
    }

    if (reports.isEmpty) {
      return AppEmptyView(
        title: hasFilter ? 'Tidak Ada Laporan Cocok' : 'Belum Ada Laporan',
        subtitle: hasFilter
            ? 'Coba ubah atau reset filter cepat untuk melihat laporan lainnya.'
            : 'Laporan kerusakan jalan atau fasilitas umum yang masuk akan tampil di sini.',
        icon: Icons.campaign_outlined,
        actionLabel: hasFilter ? 'Reset Filter' : 'Muat Ulang',
        onAction: () {
          final provider = context.read<FeedProvider>();
          if (hasFilter) {
            provider.clearFeedFilters();
          } else {
            provider.loadLatestReports();
          }
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<FeedProvider>().refreshReports(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.standardPadding,
          AppTheme.standardPadding,
          AppTheme.standardPadding,
          88,
        ),
        itemCount: reports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final report = reports[index];
          return ReportCard(
            report: report,
            onTap: () {
              Navigator.pushNamed(
                context,
                '/report-detail',
                arguments: report.id,
              );
            },
          );
        },
      ),
    );
  }
}

class _SpatialShortcutButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isHighlighted;

  const _SpatialShortcutButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: isHighlighted
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlighted
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
