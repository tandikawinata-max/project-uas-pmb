import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/report_card.dart';

/// Halaman riwayat laporan yang dibuat oleh pengguna yang sedang login.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().currentUser?.id;
      context.read<FeedProvider>().loadMyReports(userId: userId);
    });
  }

  Future<void> _reload() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    await context.read<FeedProvider>().refreshMyReports(userId: userId);
  }

  @override
  Widget build(BuildContext context) {
    final feedProvider = context.watch<FeedProvider>();
    final authProvider = context.watch<AuthProvider>();
    final userId = authProvider.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan Saya'),
      ),
      body: Column(
        children: [
          _buildStatusTabs(context, feedProvider),
          Expanded(
            child: _buildBody(feedProvider, userId),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTabs(BuildContext context, FeedProvider feedProvider) {
    final textTheme = Theme.of(context).textTheme;
    final selectedStatus = feedProvider.myReportsStatusFilter;
    final statusOptions = <String?>[null, ...AppConstants.reportStatuses];

    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.standardPadding,
        vertical: 12,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: statusOptions.map((status) {
            final isSelected = selectedStatus == status;
            final label = status ?? 'Semua';
            final toneColor =
                status == null ? AppColors.primary : AppColors.byStatus(status);

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: isSelected,
                onSelected: (_) {
                  context.read<FeedProvider>().setMyReportsStatusFilter(status);
                },
                selectedColor: toneColor.withValues(alpha: 0.14),
                labelStyle: textTheme.bodySmall?.copyWith(
                  color: isSelected ? toneColor : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                side: BorderSide(
                  color: isSelected ? toneColor : AppColors.border,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBody(FeedProvider feedProvider, String? userId) {
    final allMyReports = feedProvider.myReports;
    final filteredReports = feedProvider.filteredMyReports;
    final activeFilter = feedProvider.myReportsStatusFilter;

    if (feedProvider.isLoadingMyReports && allMyReports.isEmpty) {
      return const AppLoadingView(message: 'Memuat riwayat laporan Anda...');
    }

    if (feedProvider.myReportsErrorMessage != null && allMyReports.isEmpty) {
      return AppErrorView(
        message: feedProvider.myReportsErrorMessage!,
        onRetry: () => context.read<FeedProvider>().loadMyReports(userId: userId),
      );
    }

    if (allMyReports.isEmpty) {
      return AppEmptyView(
        title: 'Belum Ada Laporan',
        subtitle:
            'Anda belum memiliki riwayat laporan. Mulai laporkan kerusakan jalan di sekitar Anda.',
        icon: Icons.assignment_outlined,
        actionLabel: 'Buat Laporan Baru',
        onAction: () {
          Navigator.pushNamed(context, '/cv-scan');
        },
      );
    }

    if (filteredReports.isEmpty && activeFilter != null) {
      return AppEmptyView(
        title: 'Tidak Ada Laporan $activeFilter',
        subtitle: 'Belum ada laporan Anda dengan status $activeFilter.',
        icon: Icons.filter_list_off_rounded,
        actionLabel: 'Lihat Semua',
        onAction: () {
          context.read<FeedProvider>().setMyReportsStatusFilter(null);
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        itemCount: filteredReports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final report = filteredReports[index];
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
