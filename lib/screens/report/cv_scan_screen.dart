import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../models/cv_analysis_result.dart';
import '../../providers/cv_scan_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';
import 'create_report_form_screen.dart';

/// Halaman pemindaian foto kerusakan infrastruktur jalan berbasis AI Computer Vision.
class CvScanScreen extends StatelessWidget {
  const CvScanScreen({super.key});

  String _categoryLabel(String category) {
    switch (category) {
      case 'road_damage':
        return 'Jalan Rusak (road_damage)';
      case 'sidewalk_hazard':
        return 'Trotoar & Pejalan Kaki (sidewalk_hazard)';
      case 'safety_facility':
        return 'Fasilitas Keselamatan (safety_facility)';
      default:
        return category;
    }
  }

  Future<void> _navigateToCreateReport(
    BuildContext context,
    CvScanProvider provider,
  ) async {
    final File? imageFile = provider.effectiveImage;
    if (imageFile == null) return;

    final bool? submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: RouteSettings(
          name: '/create-report',
          arguments: <String, dynamic>{
            'imageFile': imageFile,
            'cvResult': provider.analysisResult,
            'suggestedTitle': provider.suggestedTitle,
            'description': provider.description,
            'confidence': provider.confidence,
          },
        ),
        builder: (_) => const CreateReportFormScreen(),
      ),
    );

    if (submitted == true && context.mounted) {
      provider.reset();
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CvScanProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai Kerusakan Jalan'),
        actions: [
          if (provider.hasImage && !provider.isBusy)
            IconButton(
              onPressed: provider.reset,
              tooltip: 'Reset Foto',
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _IntroInfoCard(textTheme: textTheme),
              const SizedBox(height: AppTheme.standardPadding),
              _PhotoPreviewCard(
                imageFile: provider.effectiveImage,
                isCompressing: provider.isCompressing,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: provider.isBusy
                          ? null
                          : () => provider.pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Kamera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: provider.isBusy
                          ? null
                          : () => provider.pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeri'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.standardPadding),
              PrimaryButton(
                label: 'Analisis dengan AI',
                icon: Icons.auto_awesome_rounded,
                isLoading: provider.isAnalyzing,
                onPressed: (!provider.hasImage || provider.isBusy)
                    ? null
                    : () => provider.analyzeImage(),
              ),
              if (provider.isAnalyzing) ...[
                const SizedBox(height: AppTheme.standardPadding),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppTheme.standardPadding),
                    child: AppLoadingView(
                      message:
                          'AI sedang menganalisis kategori dan tingkat bahaya...',
                    ),
                  ),
                ),
              ],
              if (provider.errorMessage != null) ...[
                const SizedBox(height: AppTheme.standardPadding),
                _ErrorInfoBanner(
                  message: provider.errorMessage!,
                  onDismiss: provider.clearError,
                ),
              ],
              if (provider.analysisResult != null) ...[
                const SizedBox(height: AppTheme.standardPadding),
                _AnalysisResultCard(
                  result: provider.analysisResult!,
                  confidence: provider.confidence,
                  suggestedTitle: provider.suggestedTitle,
                  description: provider.description,
                  categoryLabel: _categoryLabel(
                    provider.analysisResult!.category,
                  ),
                ),
              ],
              if (provider.hasImage && !provider.isBusy) ...[
                const SizedBox(height: AppTheme.standardPadding),
                if (provider.hasResult)
                  PrimaryButton(
                    label: 'Lanjut ke Form Laporan',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => _navigateToCreateReport(context, provider),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => _navigateToCreateReport(context, provider),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Lanjut ke Form Laporan (Manual)'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroInfoCard extends StatelessWidget {
  final TextTheme textTheme;

  const _IntroInfoCard({required this.textTheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.standardPadding),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pemindaian Infrastruktur Bali',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ambil foto jalan rusak, gangguan trotoar, atau fasilitas keselamatan. AI akan menyarankan kategori dan tingkat bahaya yang tetap dapat Anda koreksi.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPreviewCard extends StatelessWidget {
  final File? imageFile;
  final bool isCompressing;

  const _PhotoPreviewCard({
    required this.imageFile,
    required this.isCompressing,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: isCompressing
            ? const AppLoadingView(message: 'Mengompres foto (< 1 MB)...')
            : imageFile != null
                ? Image.file(
                    imageFile!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_a_photo_outlined,
                        size: 48,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada foto dipilih',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pilih Kamera atau Galeri di bawah ini',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _ErrorInfoBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ErrorInfoBanner({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppTheme.standardPadding),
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
            Icons.warning_amber_rounded,
            color: AppColors.severityBahaya,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analisis AI Tidak Berhasil',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.severityBahaya,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: AppColors.textSecondary,
            tooltip: 'Tutup pesan',
          ),
        ],
      ),
    );
  }
}

class _AnalysisResultCard extends StatelessWidget {
  final CvAnalysisResult result;
  final double? confidence;
  final String? suggestedTitle;
  final String? description;
  final String categoryLabel;

  const _AnalysisResultCard({
    required this.result,
    required this.confidence,
    required this.suggestedTitle,
    required this.description,
    required this.categoryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final int confidencePercent =
        ((confidence ?? 0.0).clamp(0.0, 1.0) * 100).round();
    final String displayDescription =
        (description != null && description!.trim().isNotEmpty)
            ? description!.trim()
            : result.summary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Hasil Deteksi AI',
                  style: textTheme.titleMedium,
                ),
              ],
            ),
            const Divider(height: 24, color: AppColors.border),
            Text(
              'Kategori Terdeteksi',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              categoryLabel,
              style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tingkat Bahaya',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusBadge.severity(result.severity),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tingkat Keyakinan',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$confidencePercent%',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (suggestedTitle != null && suggestedTitle!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Saran Judul',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                suggestedTitle!,
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Saran Deskripsi',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              displayDescription.isNotEmpty
                  ? displayDescription
                  : 'Tidak ada deskripsi tambahan dari AI.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
