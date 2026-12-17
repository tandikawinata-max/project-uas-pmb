import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../../models/report.dart';
import '../../providers/followup_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';

/// Halaman tindak lanjut laporan oleh petugas (ubah status, catatan, & foto bukti).
class PetugasFollowUpScreen extends StatefulWidget {
  const PetugasFollowUpScreen({super.key});

  @override
  State<PetugasFollowUpScreen> createState() => _PetugasFollowUpScreenState();
}

class _PetugasFollowUpScreenState extends State<PetugasFollowUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _imagePicker = ImagePicker();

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
      context.read<FollowupProvider>().initialize(_reportId);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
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

  Future<void> _pickProofImage(
    ImageSource source,
    FormFieldState<File?> fieldState,
  ) async {
    final provider = context.read<FollowupProvider>();
    if (provider.isSubmitting) {
      return;
    }

    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null || !mounted) {
        return;
      }

      final file = File(picked.path);
      provider.setProofImage(file);
      fieldState.didChange(file);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showSnackBar(
        'Gagal mengambil foto: $error',
        backgroundColor: AppColors.severityBahaya,
      );
    }
  }

  Future<void> _handleSubmit(FollowupProvider provider) async {
    FocusScope.of(context).unfocus();

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      if (provider.selectedStatus == 'Selesai' &&
          provider.selectedProofFile == null) {
        _showSnackBar(
          'Foto bukti perbaikan wajib dipilih apabila status diubah ke Selesai.',
          backgroundColor: AppColors.severityBahaya,
        );
      }
      return;
    }

    final success = await provider.submitFollowup(
      reportId: _reportId,
      notes: _notesController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      _showSnackBar(
        'Tindak lanjut berhasil disimpan.',
        backgroundColor: AppColors.statusSelesai,
      );
      Navigator.of(context).pop(true);
    } else {
      _showSnackBar(
        provider.submitErrorMessage ?? 'Gagal menyimpan tindak lanjut.',
        backgroundColor: AppColors.severityBahaya,
      );
    }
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
    final provider = context.watch<FollowupProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tindak Lanjut Petugas'),
      ),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, FollowupProvider provider) {
    if (provider.isLoading) {
      return const AppLoadingView(message: 'Memuat data laporan...');
    }

    if (provider.errorMessage != null) {
      return AppErrorView(
        message: provider.errorMessage!,
        onRetry: () => provider.initialize(_reportId),
      );
    }

    final report = provider.report;
    if (report == null) {
      if (_reportId.isEmpty) {
        return AppEmptyView(
          title: 'ID Laporan Tidak Tersedia',
          subtitle:
              'Buka halaman tindak lanjut dari halaman detail laporan terlebih dahulu.',
          icon: Icons.description_outlined,
          actionLabel: 'Kembali',
          onAction: () => Navigator.of(context).maybePop(),
        );
      }

      return AppEmptyView(
        title: 'Laporan Tidak Ditemukan',
        subtitle: 'Data laporan tidak tersedia atau sudah dihapus.',
        icon: Icons.inbox_outlined,
        actionLabel: 'Kembali',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    if (!provider.isPetugas) {
      return AppErrorView(
        message:
            'Akses ditolak. Hanya pengguna dengan peran Petugas yang dapat memperbarui tindak lanjut laporan.',
        retryLabel: 'Kembali',
        onRetry: () => Navigator.of(context).maybePop(),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.standardPadding),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ReportSummaryCard(report: report),
            const SizedBox(height: AppTheme.standardPadding),
            _StatusSelectionSection(provider: provider),
            const SizedBox(height: AppTheme.standardPadding),
            _NotesSection(
              controller: _notesController,
              enabled: !provider.isSubmitting,
              onChanged: (_) => provider.clearSubmitError(),
            ),
            const SizedBox(height: AppTheme.standardPadding),
            _ProofPhotoSection(
              provider: provider,
              onPickCamera: (fieldState) =>
                  _pickProofImage(ImageSource.camera, fieldState),
              onPickGallery: (fieldState) =>
                  _pickProofImage(ImageSource.gallery, fieldState),
              onClearPhoto: (fieldState) {
                provider.setProofImage(null);
                fieldState.didChange(null);
              },
            ),
            if (provider.submitErrorMessage != null) ...[
              const SizedBox(height: AppTheme.standardPadding),
              _InlineErrorBanner(message: provider.submitErrorMessage!),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Simpan Tindak Lanjut',
              icon: Icons.save_outlined,
              isLoading: provider.isSubmitting,
              onPressed: () => _handleSubmit(provider),
            ),
            const SizedBox(height: AppTheme.standardPadding),
          ],
        ),
      ),
    );
  }
}

class _ReportSummaryCard extends StatelessWidget {
  final Report report;

  const _ReportSummaryCard({required this.report});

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
              'Laporan Terpilih',
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              report.title,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusBadge.status(report.status),
                StatusBadge.severity(report.severity),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusSelectionSection extends StatelessWidget {
  final FollowupProvider provider;

  const _StatusSelectionSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: FormField<String>(
          initialValue: provider.selectedStatus,
          validator: (value) {
            final current = provider.selectedStatus;
            if (!AppConstants.reportStatuses.contains(current)) {
              return 'Pilih status tindak lanjut terlebih dahulu';
            }
            return null;
          },
          builder: (fieldState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.sync_alt_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pembaruan Status',
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.reportStatuses.map((status) {
                    final isSelected = provider.selectedStatus == status;
                    final toneColor = AppColors.byStatus(status);

                    return InkWell(
                      onTap: provider.isSubmitting
                          ? null
                          : () {
                              provider.setSelectedStatus(status);
                              fieldState.didChange(status);
                            },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? toneColor.withValues(alpha: 0.14)
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? toneColor : AppColors.border,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: isSelected
                                  ? toneColor
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              status,
                              style: textTheme.bodyMedium?.copyWith(
                                color: isSelected
                                    ? toneColor
                                    : AppColors.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (fieldState.hasError) ...[
                  const SizedBox(height: 8),
                  Text(
                    fieldState.errorText!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.severityBahaya,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotesSection extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _NotesSection({
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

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
                  Icons.edit_note_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Catatan Tindak Lanjut',
                  style: textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller,
              enabled: enabled,
              minLines: 3,
              maxLines: 5,
              textInputAction: TextInputAction.newline,
              onChanged: onChanged,
              decoration: const InputDecoration(
                hintText:
                    'Tuliskan tindakan yang dilakukan petugas di lapangan (minimal 10 karakter)...',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final requiredMessage = Validators.requiredField(
                  value,
                  label: 'Catatan tindak lanjut',
                );
                if (requiredMessage != null) {
                  return requiredMessage;
                }
                if (value!.trim().length < FollowupProvider.minNotesLength) {
                  return 'Catatan tindak lanjut minimal ${FollowupProvider.minNotesLength} karakter';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProofPhotoSection extends StatelessWidget {
  final FollowupProvider provider;
  final ValueChanged<FormFieldState<File?>> onPickCamera;
  final ValueChanged<FormFieldState<File?>> onPickGallery;
  final ValueChanged<FormFieldState<File?>> onClearPhoto;

  const _ProofPhotoSection({
    required this.provider,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onClearPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final requiresProof = provider.selectedStatus == 'Selesai';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: FormField<File?>(
          initialValue: provider.selectedProofFile,
          validator: (_) {
            if (provider.selectedStatus == 'Selesai' &&
                provider.selectedProofFile == null) {
              return 'Foto bukti perbaikan wajib dipilih untuk status Selesai.';
            }
            return null;
          },
          builder: (fieldState) {
            final selectedFile = provider.selectedProofFile;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Foto Bukti Perbaikan',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (requiresProof
                                ? AppColors.severityBahaya
                                : AppColors.textMuted)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        requiresProof ? 'Wajib' : 'Opsional',
                        style: textTheme.bodySmall?.copyWith(
                          color: requiresProof
                              ? AppColors.severityBahaya
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  requiresProof
                      ? 'Status Selesai wajib melampirkan foto bukti perbaikan.'
                      : 'Foto bukti perbaikan bersifat opsional untuk status Menunggu atau Diproses.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: provider.isSubmitting
                            ? null
                            : () => onPickCamera(fieldState),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: provider.isSubmitting
                            ? null
                            : () => onPickGallery(fieldState),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                if (selectedFile != null) ...[
                  const SizedBox(height: 12),
                  Stack(
                    children: [
                      Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppTheme.borderRadius),
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.file(
                          selectedFile,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: AppColors.textPrimary.withValues(alpha: 0.72),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Hapus foto',
                            onPressed: provider.isSubmitting
                                ? null
                                : () => onClearPhoto(fieldState),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textOnPrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (fieldState.hasError) ...[
                  const SizedBox(height: 10),
                  Text(
                    fieldState.errorText!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.severityBahaya,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  final String message;

  const _InlineErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.severityBahaya.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(
          color: AppColors.severityBahaya.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.severityBahaya,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.severityBahaya,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
