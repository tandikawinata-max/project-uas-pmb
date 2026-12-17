import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';

/// Halaman informasi aplikasi CekJalan lingkup Bali dan daftar tim pengembang.
class AboutTeamScreen extends StatelessWidget {
  const AboutTeamScreen({super.key});

  static const String _appVersion = 'v1.0.0';

  static const List<_FeatureItem> _features = [
    _FeatureItem(
      icon: Icons.auto_awesome_rounded,
      title: 'Scan AI Computer Vision + Koreksi Manual',
      description:
          'Analisis foto kerusakan jalan otomatis via Gemini Vision API dengan opsi koreksi manual oleh pelapor.',
    ),
    _FeatureItem(
      icon: Icons.map_outlined,
      title: 'GPS & Peta Radar OpenStreetMap',
      description:
          'Penandaan koordinat presisi, radar sebaran titik kerusakan, daftar laporan terdekat, dan ringkasan area.',
    ),
    _FeatureItem(
      icon: Icons.cloud_off_rounded,
      title: 'Draft Offline SQLite',
      description:
          'Simpan laporan di perangkat saat sinyal tidak tersedia dan sinkronkan ke server begitu online.',
    ),
    _FeatureItem(
      icon: Icons.verified_outlined,
      title: 'Tindak Lanjut Closed-Loop Pelapor–Petugas',
      description:
          'Pelacakan status Menunggu → Diproses → Selesai yang wajib menyertakan foto bukti perbaikan.',
    ),
  ];

  static const List<_CategoryInfo> _categories = [
    _CategoryInfo(
      code: 'road_damage',
      title: 'Jalan Rusak',
      icon: Icons.add_road_rounded,
      description: 'Lubang aspal, jalan beton pecah, dan bahu jalan amblas.',
      toneColor: AppColors.severityBahaya,
    ),
    _CategoryInfo(
      code: 'sidewalk_hazard',
      title: 'Trotoar & Pejalan Kaki',
      icon: Icons.directions_walk_rounded,
      description:
          'Trotoar pecah, guiding block tertutup parkir/lapak, dan kabel menjuntai rendah.',
      toneColor: AppColors.severitySedang,
    ),
    _CategoryInfo(
      code: 'safety_facility',
      title: 'Fasilitas Keselamatan',
      icon: Icons.traffic_rounded,
      description:
          'Lampu PJU mati/roboh, cermin tikungan pecah, dan lampu rambu/APILL mati.',
      toneColor: AppColors.statusDiproses,
    ),
  ];

  static const List<_TeamMember> _teamMembers = [
    _TeamMember(
      name: 'Tandika',
      nim: '2415051080',
      roleTitle: 'Ketua — Setup, AI CV & Pelaporan',
      modules:
          'Setup Proyek, Edge Function CV, CvScanScreen, CreateReportFormScreen, AboutTeamScreen',
      isLead: true,
    ),
    _TeamMember(
      name: 'Mirna',
      nim: '2415051018',
      roleTitle: 'Auth & Profil',
      modules: 'LoginScreen, RegisterScreen, ProfileScreen',
    ),
    _TeamMember(
      name: 'Trisna',
      nim: '2415051072',
      roleTitle: 'Feed, Pencarian & Riwayat',
      modules: 'HomeFeedScreen, SearchFilterScreen, MyReportsScreen',
    ),
    _TeamMember(
      name: 'Amel',
      nim: '2415051042',
      roleTitle: 'Spasial, Peta GPS & Statistik',
      modules: 'MapRadarScreen, NearbyReportsScreen, AreaSummaryScreen',
    ),
    _TeamMember(
      name: 'Wila',
      nim: '2415051088',
      roleTitle: 'Detail, Tindak Lanjut & Draft Offline',
      modules: 'ReportDetailScreen, PetugasFollowUpScreen, OfflineDraftScreen',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tentang CekJalan & Tim'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _IdentityHeaderCard(
                    appName: AppConstants.appName,
                    version: _appVersion,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: AppTheme.standardPadding),
                  _PurposeAndFeaturesCard(
                    features: _features,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: AppTheme.standardPadding),
                  _LockedCategoriesCard(
                    categories: _categories,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: AppTheme.standardPadding),
                  _TeamListCard(
                    members: _teamMembers,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: AppTheme.standardPadding),
                  _FooterCard(textTheme: textTheme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentityHeaderCard extends StatelessWidget {
  final String appName;
  final String version;
  final TextTheme textTheme;

  const _IdentityHeaderCard({
    required this.appName,
    required this.version,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent,
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.add_road_rounded,
              size: 38,
              color: AppColors.textOnPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                appName,
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  version,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Pelaporan & Audit Keselamatan Infrastruktur Jalan Lingkup Bali',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textOnPrimary.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PurposeAndFeaturesCard extends StatelessWidget {
  final List<_FeatureItem> features;
  final TextTheme textTheme;

  const _PurposeAndFeaturesCard({
    required this.features,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tujuan & Fitur Utama',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'CekJalan membantu warga dan petugas di Bali mencatat kerusakan jalan, trotoar, serta fasilitas keselamatan secara terstruktur dengan lokasi GPS presisi, dukungan mode offline, dan transparansi tindak lanjut perbaikan.',
              style: textTheme.bodyMedium,
            ),
            const Divider(height: 24, color: AppColors.border),
            ...features.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final isLast = index == features.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.titleMedium?.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.description,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _LockedCategoriesCard extends StatelessWidget {
  final List<_CategoryInfo> categories;
  final TextTheme textTheme;

  const _LockedCategoriesCard({
    required this.categories,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.category_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '3 Kategori Masalah Lingkup Bali',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Klasifikasi masalah terkunci agar pelaporan dan audit keselamatan seragam:',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            ...categories.asMap().entries.map((entry) {
              final index = entry.key;
              final cat = entry.value;
              final isLast = index == categories.length - 1;
              return Container(
                margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: cat.toneColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        cat.icon,
                        size: 20,
                        color: cat.toneColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                cat.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cat.toneColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  cat.code,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: cat.toneColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            cat.description,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TeamListCard extends StatelessWidget {
  final List<_TeamMember> members;
  final TextTheme textTheme;

  const _TeamListCard({
    required this.members,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.standardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.groups_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tim Pengembang (Kelompok 5)',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Dibangun secara kolaboratif oleh 5 anggota dengan pembagian modul vertikal:',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            ...members.asMap().entries.map((entry) {
              final index = entry.key;
              final member = entry.value;
              final isLast = index == members.length - 1;
              return Container(
                margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: member.isLead
                      ? AppColors.primary.withValues(alpha: 0.05)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: member.isLead
                        ? AppColors.primary.withValues(alpha: 0.3)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: member.isLead
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.14),
                      child: Text(
                        member.name.substring(0, 1).toUpperCase(),
                        style: textTheme.titleMedium?.copyWith(
                          color: member.isLead
                              ? AppColors.textOnPrimary
                              : AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                member.name,
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                member.nim,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (member.isLead)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(
                                      alpha: 0.2,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Ketua',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            member.roleTitle,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            member.modules,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _FooterCard extends StatelessWidget {
  final TextTheme textTheme;

  const _FooterCard({required this.textTheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.standardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            'Proyek UAS Pengembangan Aplikasi Mobile',
            style: textTheme.titleMedium?.copyWith(
              fontSize: 14,
              color: AppColors.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'CekJalan — Audit & Pelaporan Infrastruktur Jalan Bali',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });
}

class _CategoryInfo {
  final String code;
  final String title;
  final IconData icon;
  final String description;
  final Color toneColor;

  const _CategoryInfo({
    required this.code,
    required this.title,
    required this.icon,
    required this.description,
    required this.toneColor,
  });
}

class _TeamMember {
  final String name;
  final String nim;
  final String roleTitle;
  final String modules;
  final bool isLead;

  const _TeamMember({
    required this.name,
    required this.nim,
    required this.roleTitle,
    required this.modules,
    this.isLead = false,
  });
}
