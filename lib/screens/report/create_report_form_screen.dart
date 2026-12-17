import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../../models/cv_analysis_result.dart';
import '../../providers/feed_provider.dart';
import '../../providers/offline_draft_provider.dart';
import '../../providers/report_form_provider.dart';
import '../../repositories/location_repository.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';
import '../map/pick_location_map_screen.dart';

/// Halaman formulir pembuatan laporan kerusakan infrastruktur jalan.
/// Mendukung pre-fill hasil Computer Vision, koreksi manual kategori/keparahan,
/// pengambilan koordinat GPS otomatis, kirim cloud, dan simpan draft offline SQLite.
class CreateReportFormScreen extends StatefulWidget {
  final File? initialImageFile;
  final CvAnalysisResult? initialCvResult;
  final String? initialSuggestedTitle;
  final String? initialDescription;
  final double? initialConfidence;

  const CreateReportFormScreen({
    super.key,
    this.initialImageFile,
    this.initialCvResult,
    this.initialSuggestedTitle,
    this.initialDescription,
    this.initialConfidence,
  });

  @override
  State<CreateReportFormScreen> createState() => _CreateReportFormScreenState();
}

class _CreateReportFormScreenState extends State<CreateReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final Map<String, dynamic> args = rawArgs is Map
        ? Map<String, dynamic>.from(rawArgs)
        : const <String, dynamic>{};

    final File? imageFile =
        widget.initialImageFile ?? args['imageFile'] as File?;
    final CvAnalysisResult? cvResult =
        widget.initialCvResult ?? args['cvResult'] as CvAnalysisResult?;
    final String? suggestedTitle =
        widget.initialSuggestedTitle ?? args['suggestedTitle'] as String?;
    final String? argDescription =
        widget.initialDescription ?? args['description'] as String?;
    final double? confidence = widget.initialConfidence ??
        (args['confidence'] is num
            ? (args['confidence'] as num).toDouble()
            : null);

    if (suggestedTitle != null && suggestedTitle.trim().isNotEmpty) {
      _titleController.text = suggestedTitle.trim();
    }

    final initialDesc = (argDescription != null && argDescription.trim().isNotEmpty)
        ? argDescription.trim()
        : (cvResult?.summary.trim() ?? '');
    if (initialDesc.isNotEmpty && initialDesc != _titleController.text) {
      _descriptionController.text = initialDesc;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReportFormProvider>().initializeForm(
            imageFile: imageFile,
            cvResult: cvResult,
            confidence: confidence,
          );
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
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

  String _categorySubtitle(String category) {
    switch (category) {
      case 'road_damage':
        return 'Lubang aspal, retak, bahu amblas';
      case 'sidewalk_hazard':
        return 'Trotoar pecah, guiding block tertutup, kabel rendah';
      case 'safety_facility':
        return 'PJU mati/roboh, cermin tikungan, rambu/APILL';
      default:
        return '';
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
        return Icons.report_problem_outlined;
    }
  }

  void _showSnackBar(String message, {required Color backgroundColor}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
        ),
      );
  }

  bool _validateFormAndPrereqs(ReportFormProvider provider) {
    FocusScope.of(context).unfocus();
    final isFormValid = _formKey.currentState?.validate() ?? false;
    final prereqError = provider.validateBeforeSubmit(
      title: _titleController.text,
      description: _descriptionController.text,
    );
    if (!isFormValid) {
      if (prereqError != null &&
          (!provider.hasImage || !provider.hasLocation)) {
        _showSnackBar(
          prereqError,
          backgroundColor: AppColors.severityBahaya,
        );
      }
      return false;
    }
    if (prereqError != null) {
      _showSnackBar(
        prereqError,
        backgroundColor: AppColors.severityBahaya,
      );
      return false;
    }
    return true;
  }

  Future<void> _handleSubmitOnline() async {
    final provider = context.read<ReportFormProvider>();
    if (!_validateFormAndPrereqs(provider)) return;

    final created = await provider.submitOnline(
      title: _titleController.text,
      description: _descriptionController.text,
      addressLabel: _addressController.text,
    );
    if (!mounted) return;

    if (created != null) {
      context.read<FeedProvider>().refreshReports();
      _showSnackBar(
        'Laporan "${created.title}" berhasil dikirim.',
        backgroundColor: AppColors.statusSelesai,
      );
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleSaveOfflineDraft() async {
    final provider = context.read<ReportFormProvider>();
    if (!_validateFormAndPrereqs(provider)) return;

    final saved = await provider.saveOfflineDraft(
      title: _titleController.text,
      description: _descriptionController.text,
      addressLabel: _addressController.text,
    );
    if (!mounted) return;

    if (saved) {
      context.read<OfflineDraftProvider>().loadDrafts();
      _showSnackBar(
        'Laporan disimpan ke Draft Offline. Kirim kapan saja saat internet tersedia.',
        backgroundColor: AppColors.primary,
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportFormProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Formulir Laporan Jalan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PhotoSection(
                  imageFile: provider.imageFile,
                  isPickingImage: provider.isPickingImage,
                  isBusy: provider.isBusy,
                  onPickCamera: () => provider.pickImage(ImageSource.camera),
                  onPickGallery: () => provider.pickImage(ImageSource.gallery),
                ),
                if (provider.hasCvSuggestion) ...[
                  const SizedBox(height: AppTheme.standardPadding),
                  _CvSuggestionBanner(
                    suggestedCategory: provider.cvSuggestedCategory ?? '',
                    suggestedCategoryLabel: _categoryLabel(
                      provider.cvSuggestedCategory ?? '',
                    ),
                    suggestedSeverity: provider.cvResult!.severity,
                    confidence: provider.cvConfidence,
                    isCorrected: provider.isCvCorrected,
                  ),
                ],
                const SizedBox(height: AppTheme.standardPadding),
                _SectionTitle(
                  title: 'Kategori Masalah',
                  subtitle: provider.hasCvSuggestion
                      ? 'Periksa saran AI atau pilih kategori yang paling sesuai'
                      : 'Pilih 1 dari 3 kategori infrastruktur jalan',
                ),
                const SizedBox(height: 8),
                ...AppConstants.reportCategories.map((category) {
                  final isSelected = provider.selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _CategoryOptionCard(
                      icon: _categoryIcon(category),
                      title: _categoryLabel(category),
                      subtitle: _categorySubtitle(category),
                      code: category,
                      selected: isSelected,
                      enabled: !provider.isBusy,
                      onTap: () => provider.setCategory(category),
                    ),
                  );
                }),
                const SizedBox(height: AppTheme.standardPadding),
                const _SectionTitle(
                  title: 'Tingkat Keparahan',
                  subtitle: 'Tentukan tingkat risiko terhadap pengguna jalan',
                ),
                const SizedBox(height: 8),
                Row(
                  children: AppConstants.reportSeverities.map((severity) {
                    final isSelected = provider.selectedSeverity == severity;
                    final toneColor = AppColors.bySeverity(severity);
                    final isLast =
                        severity == AppConstants.reportSeverities.last;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 8),
                        child: InkWell(
                          borderRadius:
                              BorderRadius.circular(AppTheme.borderRadius),
                          onTap: provider.isBusy
                              ? null
                              : () => provider.setSeverity(severity),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? toneColor.withValues(alpha: 0.14)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppTheme.borderRadius,
                              ),
                              border: Border.all(
                                color:
                                    isSelected ? toneColor : AppColors.border,
                                width: isSelected ? 1.6 : 1.0,
                              ),
                            ),
                            child: Column(
                              children: [
                                StatusBadge.severity(severity),
                                const SizedBox(height: 6),
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? toneColor
                                      : AppColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppTheme.standardPadding),
                const _SectionTitle(
                  title: 'Detail Laporan',
                  subtitle: 'Lengkapi judul dan deskripsi kondisi lapangan',
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  enabled: !provider.isBusy,
                  textInputAction: TextInputAction.next,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Judul Laporan',
                    hintText: 'Contoh: Lubang besar di Jalan Raya Renon',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  validator: (value) => Validators.requiredField(
                    value,
                    label: 'Judul laporan',
                  ),
                  onChanged: (_) => provider.clearError(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !provider.isBusy,
                  maxLines: 4,
                  minLines: 3,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Kondisi',
                    hintText:
                        'Jelaskan kondisi kerusakan, ukuran, dan dampaknya terhadap pengendara atau pejalan kaki',
                    alignLabelWithHint: true,
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: Icon(Icons.description_outlined),
                    ),
                  ),
                  validator: (value) => Validators.requiredField(
                    value,
                    label: 'Deskripsi laporan',
                  ),
                  onChanged: (_) => provider.clearError(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  enabled: !provider.isBusy,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Patokan Lokasi / Alamat (Opsional)',
                    hintText: 'Contoh: Depan Pasar Badung, Denpasar',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: AppTheme.standardPadding),
                _LocationSectionCard(
                  provider: provider,
                  textTheme: textTheme,
                ),
                if (provider.errorMessage != null) ...[
                  const SizedBox(height: AppTheme.standardPadding),
                  _SubmissionErrorBanner(
                    message: provider.errorMessage!,
                    showSaveDraftAction: provider.isNetworkError,
                    onSaveDraft:
                        provider.isBusy ? null : _handleSaveOfflineDraft,
                    onDismiss: provider.clearError,
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Kirim Laporan',
                  icon: Icons.cloud_upload_outlined,
                  isLoading: provider.isSubmittingOnline,
                  onPressed: provider.isBusy ? null : _handleSubmitOnline,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: provider.isBusy ? null : _handleSaveOfflineDraft,
                  icon: provider.isSavingDraft
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    provider.isSavingDraft
                        ? 'Menyimpan Draft...'
                        : 'Simpan Draft Offline',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tip: Jika internet tidak stabil di lokasi, simpan sebagai Draft Offline lalu sinkronkan nanti.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PhotoSection extends StatelessWidget {
  final File? imageFile;
  final bool isPickingImage;
  final bool isBusy;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;

  const _PhotoSection({
    required this.imageFile,
    required this.isPickingImage,
    required this.isBusy,
    required this.onPickCamera,
    required this.onPickGallery,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: isPickingImage
                ? const AppLoadingView(message: 'Menyiapkan foto...')
                : imageFile != null
                    ? Image.file(
                        imageFile!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      )
                    : Container(
                        color: AppColors.background,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.image_not_supported_outlined,
                              size: 44,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada foto kerusakan',
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ambil dari kamera atau pilih dari galeri',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onPickCamera,
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(imageFile == null ? 'Kamera' : 'Foto Ulang'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onPickGallery,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Galeri'),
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

class _CvSuggestionBanner extends StatelessWidget {
  final String suggestedCategory;
  final String suggestedCategoryLabel;
  final String suggestedSeverity;
  final double? confidence;
  final bool isCorrected;

  const _CvSuggestionBanner({
    required this.suggestedCategory,
    required this.suggestedCategoryLabel,
    required this.suggestedSeverity,
    required this.confidence,
    required this.isCorrected,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final int confidencePercent =
        ((confidence ?? 0.0).clamp(0.0, 1.0) * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pre-fill Hasil Deteksi AI',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontSize: 14,
                  ),
                ),
              ),
              if (confidence != null)
                Text(
                  '$confidencePercent% yakin',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Saran: $suggestedCategoryLabel ($suggestedCategory)',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              StatusBadge.severity(suggestedSeverity),
            ],
          ),
          if (isCorrected) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppColors.severitySedang,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Kategori telah dikoreksi manual dari saran AI.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String code;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _CategoryOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.code,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.14)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 14,
                      color:
                          selected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$subtitle ($code)',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSectionCard extends StatelessWidget {
  final ReportFormProvider provider;
  final TextTheme textTheme;

  const _LocationSectionCard({
    required this.provider,
    required this.textTheme,
  });

  Future<void> _openManualMapPicker(BuildContext context) async {
    final result = await Navigator.of(context).push<Map<String, double>>(
      MaterialPageRoute<Map<String, double>>(
        builder: (_) => PickLocationMapScreen(
          initialLatitude: provider.hasLocation ? provider.latitude : null,
          initialLongitude: provider.hasLocation ? provider.longitude : null,
        ),
      ),
    );
    if (!context.mounted || result == null) return;

    final double? lat = result['latitude'];
    final double? lng = result['longitude'];
    if (lat != null && lng != null) {
      provider.setManualLocation(
        latitude: lat,
        longitude: lng,
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Koordinat Pin Manual di Peta berhasil diterapkan.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canOpenSettings =
        provider.locationFailureType == LocationFailureType.serviceDisabled ||
            provider.locationFailureType ==
                LocationFailureType.permissionDeniedForever;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  provider.hasLocation
                      ? (provider.isManualLocation
                          ? Icons.pin_drop_rounded
                          : Icons.gps_fixed_rounded)
                      : Icons.gps_not_fixed_rounded,
                  color: provider.hasLocation
                      ? AppColors.statusSelesai
                      : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Koordinat GPS Laporan',
                    style: textTheme.titleMedium,
                  ),
                ),
                if (provider.hasLocation)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusSelesai.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.statusSelesai.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      provider.isManualLocation ? 'Pin Manual' : 'GPS Terkunci',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.statusSelesai,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (provider.isFetchingLocation)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mengambil koordinat GPS perangkat... Anda juga tetap bisa memilih titik manual di peta.',
                      ),
                    ),
                  ],
                ),
              )
            else if (provider.hasLocation) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: provider.isManualLocation
                        ? AppColors.primary.withValues(alpha: 0.4)
                        : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (provider.isManualLocation
                                ? AppColors.primary
                                : AppColors.statusSelesai)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            provider.isManualLocation
                                ? Icons.pin_drop_rounded
                                : Icons.my_location_rounded,
                            size: 14,
                            color: provider.isManualLocation
                                ? AppColors.primary
                                : AppColors.statusSelesai,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            provider.isManualLocation
                                ? 'Sumber: Pin Manual di Peta'
                                : 'Sumber: Lokasi Sekarang (GPS)',
                            style: textTheme.bodySmall?.copyWith(
                              color: provider.isManualLocation
                                  ? AppColors.primary
                                  : AppColors.statusSelesai,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Latitude: ${provider.latitude!.toStringAsFixed(6)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Longitude: ${provider.longitude!.toStringAsFixed(6)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!provider.isManualLocation &&
                        provider.gpsAccuracyMeters != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Akurasi estimasi: ±${provider.gpsAccuracyMeters!.round()} meter',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (provider.locationErrorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.severityBahaya.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.severityBahaya.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${provider.locationErrorMessage!} Anda tetap dapat memilih titik lokasi secara manual melalui peta di bawah.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.severityBahaya,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ] else ...[
              Text(
                'Koordinat belum terkunci. Gunakan GPS perangkat atau pasang pin secara manual pada peta.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Pilih Metode Penentuan Lokasi:',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: provider.isFetchingLocation || provider.isBusy
                  ? null
                  : provider.fetchCurrentLocation,
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                provider.hasLocation && !provider.isManualLocation
                    ? 'Perbarui Lokasi Sekarang (GPS)'
                    : 'Gunakan Lokasi Sekarang (GPS)',
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed:
                  provider.isBusy ? null : () => _openManualMapPicker(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnPrimary,
              ),
              icon: const Icon(Icons.add_location_alt_rounded, size: 18),
              label: Text(
                provider.isManualLocation
                    ? 'Ubah Pin Manual di Peta'
                    : 'Pilih Manual di Peta',
              ),
            ),
            if (canOpenSettings) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: provider.isFetchingLocation
                    ? null
                    : provider.openLocationSettingsForFailure,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('Buka Pengaturan Lokasi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubmissionErrorBanner extends StatelessWidget {
  final String message;
  final bool showSaveDraftAction;
  final VoidCallback? onSaveDraft;
  final VoidCallback onDismiss;

  const _SubmissionErrorBanner({
    required this.message,
    required this.showSaveDraftAction,
    required this.onSaveDraft,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.severityBahaya,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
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
          if (showSaveDraftAction && onSaveDraft != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onSaveDraft,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Simpan sebagai Draft Offline'),
            ),
          ],
        ],
      ),
    );
  }
}
