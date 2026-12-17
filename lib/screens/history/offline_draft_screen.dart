import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../models/offline_draft.dart';
import '../../providers/offline_draft_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';

/// Halaman daftar dan sinkronisasi draf laporan offline yang tersimpan di SQLite.
class OfflineDraftScreen extends StatefulWidget {
  const OfflineDraftScreen({super.key});

  @override
  State<OfflineDraftScreen> createState() => _OfflineDraftScreenState();
}

class _OfflineDraftScreenState extends State<OfflineDraftScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<OfflineDraftProvider>().loadDrafts();
    });
  }

  Future<void> _handleSyncDraft(OfflineDraft draft) async {
    final provider = context.read<OfflineDraftProvider>();
    final error = await provider.syncDraft(draft);
    if (!mounted) {
      return;
    }

    if (error == null) {
      _showSnackBar(
        'Draf "${draft.title}" berhasil dikirim.',
        backgroundColor: AppColors.statusSelesai,
      );
    } else {
      _showSnackBar(
        error,
        backgroundColor: AppColors.severityBahaya,
      );
    }
  }

  Future<void> _handleSyncAll() async {
    final provider = context.read<OfflineDraftProvider>();
    final result = await provider.syncAllDrafts();
    if (!mounted) {
      return;
    }

    if (result.failed == 0 && result.sent > 0) {
      _showSnackBar(
        '${result.sent} draf berhasil dikirim.',
        backgroundColor: AppColors.statusSelesai,
      );
    } else if (result.sent > 0 && result.failed > 0) {
      _showSnackBar(
        '${result.sent} draf terkirim, ${result.failed} draf gagal dikirim.',
        backgroundColor: AppColors.severitySedang,
      );
    } else if (result.failed > 0) {
      _showSnackBar(
        '${result.failed} draf gagal dikirim. Periksa koneksi internet Anda.',
        backgroundColor: AppColors.severityBahaya,
      );
    }
  }

  Future<void> _confirmAndDeleteDraft(OfflineDraft draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.borderRadius),
          ),
          title: Text(
            'Hapus Draf?',
            style: Theme.of(dialogContext).textTheme.titleLarge,
          ),
          content: Text(
            'Draf "${draft.title}" akan dihapus secara permanen dari perangkat ini.',
            style: Theme.of(dialogContext).textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Batal',
                style: Theme.of(dialogContext).textTheme.labelLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.severityBahaya,
                foregroundColor: AppColors.textOnPrimary,
                minimumSize: const Size(88, 40),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final error = await context.read<OfflineDraftProvider>().deleteDraft(draft);
    if (!mounted) {
      return;
    }

    if (error == null) {
      _showSnackBar(
        'Draf berhasil dihapus.',
        backgroundColor: AppColors.primary,
      );
    } else {
      _showSnackBar(
        error,
        backgroundColor: AppColors.severityBahaya,
      );
    }
  }

  void _showLocalPhotoPreview(String path, String title) {
    final file = File(path);
    if (!file.existsSync()) {
      return;
    }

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
                    child: Image.file(
                      file,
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

  void _showSnackBar(String message, {required Color backgroundColor}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          backgroundColor: backgroundColor,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OfflineDraftProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Draf Offline'),
        actions: [
          if (provider.drafts.length > 1)
            TextButton.icon(
              onPressed: provider.isBusy ? null : _handleSyncAll,
              icon: const Icon(
                Icons.cloud_upload_outlined,
                color: AppColors.textOnPrimary,
                size: 18,
              ),
              label: Text(
                'Kirim Semua',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textOnPrimary,
                    ),
              ),
            ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: provider.isBusy ? null : () => provider.loadDrafts(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, OfflineDraftProvider provider) {
    if (provider.isLoading) {
      return const AppLoadingView(message: 'Memuat draf laporan offline...');
    }

    if (provider.errorMessage != null) {
      return AppErrorView(
        message: provider.errorMessage!,
        onRetry: () => provider.loadDrafts(),
      );
    }

    if (provider.drafts.isEmpty) {
      return AppEmptyView(
        title: 'Belum Ada Draf Offline',
        subtitle:
            'Laporan yang disimpan saat tidak ada internet akan muncul di sini.',
        icon: Icons.cloud_done_outlined,
        actionLabel: 'Muat Ulang',
        onAction: () => provider.loadDrafts(),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.loadDrafts(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        itemCount: provider.drafts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final draft = provider.drafts[index];
          final isSyncing = provider.isDraftSyncing(draft.id);
          final isDeleting = provider.isDraftDeleting(draft.id);

          return _OfflineDraftCard(
            draft: draft,
            isSyncing: isSyncing,
            isDeleting: isDeleting,
            disableActions: provider.isSyncingAll || isSyncing || isDeleting,
            onTapThumbnail: () =>
                _showLocalPhotoPreview(draft.localImagePath, draft.title),
            onSyncPressed: () => _handleSyncDraft(draft),
            onDeletePressed: () => _confirmAndDeleteDraft(draft),
          );
        },
      ),
    );
  }
}

class _OfflineDraftCard extends StatelessWidget {
  final OfflineDraft draft;
  final bool isSyncing;
  final bool isDeleting;
  final bool disableActions;
  final VoidCallback onTapThumbnail;
  final VoidCallback onSyncPressed;
  final VoidCallback onDeletePressed;

  const _OfflineDraftCard({
    required this.draft,
    required this.isSyncing,
    required this.isDeleting,
    required this.disableActions,
    required this.onTapThumbnail,
    required this.onSyncPressed,
    required this.onDeletePressed,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasAddress =
        draft.addressLabel != null && draft.addressLabel!.trim().isNotEmpty;
    final hasError = draft.syncStatus == 'failed' &&
        draft.errorMessage != null &&
        draft.errorMessage!.trim().isNotEmpty;
    final coordsText =
        '${draft.latitude.toStringAsFixed(6)}, ${draft.longitude.toStringAsFixed(6)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LocalThumbnail(
                  imagePath: draft.localImagePath,
                  onTap: onTapThumbnail,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.title.trim().isNotEmpty
                            ? draft.title
                            : '(Tanpa Judul)',
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge.severity(draft.severity),
                          _SyncStatusBadge(syncStatus: draft.syncStatus),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _MetadataRow(
              icon: _categoryIcon(draft.category),
              text: _categoryLabel(draft.category),
              iconColor: AppColors.primary,
              textStyle: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _MetadataRow(
              icon: Icons.gps_fixed_rounded,
              text: hasAddress
                  ? '$coordsText • ${draft.addressLabel!.trim()}'
                  : 'GPS: $coordsText',
              iconColor: AppColors.textSecondary,
              textStyle: textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            _MetadataRow(
              icon: Icons.schedule_rounded,
              text: 'Disimpan: ${_formatDateTime(draft.createdAt)}',
              iconColor: AppColors.textMuted,
              textStyle: textTheme.bodySmall,
            ),
            if (hasError) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.severityBahaya.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.severityBahaya.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: AppColors.severityBahaya,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        draft.errorMessage!.trim(),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.severityBahaya,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.severityBahaya,
                      side: const BorderSide(
                        color: AppColors.severityBahaya,
                        width: 1.2,
                      ),
                    ),
                    onPressed: disableActions ? null : onDeletePressed,
                    icon: isDeleting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.severityBahaya,
                            ),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: PrimaryButton(
                    label: 'Kirim Sekarang',
                    icon: Icons.cloud_upload_outlined,
                    isLoading: isSyncing,
                    onPressed: disableActions ? null : onSyncPressed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalThumbnail extends StatelessWidget {
  final String imagePath;
  final VoidCallback onTap;

  const _LocalThumbnail({
    required this.imagePath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final trimmedPath = imagePath.trim();
    final file = trimmedPath.isNotEmpty ? File(trimmedPath) : null;
    final exists = file != null && file.existsSync();

    if (!exists) {
      return _buildFallback();
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallback(),
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: const Icon(
        Icons.image_not_supported_outlined,
        size: 28,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  final String syncStatus;

  const _SyncStatusBadge({required this.syncStatus});

  @override
  Widget build(BuildContext context) {
    final isFailed = syncStatus.trim().toLowerCase() == 'failed';
    final toneColor =
        isFailed ? AppColors.severityBahaya : AppColors.statusMenunggu;
    final label = isFailed ? 'Gagal Kirim' : 'Menunggu Kirim';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: toneColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: toneColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: toneColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color iconColor;
  final TextStyle? textStyle;

  const _MetadataRow({
    required this.icon,
    required this.text,
    required this.iconColor,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: textStyle,
          ),
        ),
      ],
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
