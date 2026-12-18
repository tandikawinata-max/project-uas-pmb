import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/report_repository.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/report_card.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onLogoutSuccess;

  const ProfileScreen({super.key, this.onLogoutSuccess});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  int _avatarImageVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authUser = context.read<AuthProvider>().currentUser;
      context.read<ProfileProvider>().loadProfile(fallbackProfile: authUser);
    });
  }

  String _statValue(ProfileProvider profileProvider, int count) {
    if (!profileProvider.hasLoadedStats && profileProvider.isLoadingStats) {
      return '...';
    }
    return '$count';
  }

  bool _isPetugasRole(String role) {
    return role.trim().toLowerCase() == 'petugas';
  }

  String _getInitials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final profileProvider = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (profileProvider.isUploadingAvatar) return;

    try {
      final pickedImage = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedImage == null || !mounted) return;

      final bytes = await pickedImage.readAsBytes();
      if (!mounted) return;
      final extensionSeparator = pickedImage.name.lastIndexOf('.');
      if (extensionSeparator < 0 ||
          extensionSeparator == pickedImage.name.length - 1) {
        throw Exception('Ekstensi foto profil tidak dapat dikenali.');
      }

      final uploaded = await profileProvider.uploadAvatar(
        bytes,
        pickedImage.name.substring(extensionSeparator + 1),
      );
      if (!mounted) return;

      if (uploaded) {
        setState(() => _avatarImageVersion++);
        messenger.showSnackBar(
          const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              profileProvider.errorMessage ?? 'Gagal mengunggah foto profil.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memilih foto: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<void> _showEditProfileSheet(UserProfile profile) async {
    final messenger = ScaffoldMessenger.of(context);

    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _EditProfileSheetContent(profile: profile);
      },
    );

    if (!mounted) return;
    if (updated == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    }
  }

  void _openMyReports(
    UserProfile profile, {
    required bool isPetugas,
    required String title,
    String? initialStatus,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MyReportsScreen(
          userId: profile.id,
          isPetugas: isPetugas,
          title: title,
          initialStatus: initialStatus,
        ),
      ),
    );
  }

  void _openOfficerTaskSummary(UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _OfficerTaskSummaryScreen(profile: profile),
      ),
    );
  }

  void _openOfficerEquipment(UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _OfficerEquipmentScreen(profile: profile),
      ),
    );
  }

  void _openAccountSecurity(String email) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AccountSecurityScreen(email: email),
      ),
    );
  }

  Future<void> _confirmAndLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari Akun'),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari sesi CekJalan saat ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();

    await authProvider.logout();
    profileProvider.clearProfile();

    if (!mounted) return;

    if (widget.onLogoutSuccess != null) {
      widget.onLogoutSuccess!();
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer2<ProfileProvider, AuthProvider>(
      builder: (context, profileProvider, authProvider, _) {
        final profile = profileProvider.profile ?? authProvider.currentUser;
        final isPetugas = profile != null && _isPetugasRole(profile.role);
        final headerBg = isPetugas
            ? AppColors.primary
            : const Color(0xFF1D4ED8);

        return Scaffold(
          backgroundColor: const Color(0xFFF3F6FA),
          appBar: AppBar(
            backgroundColor: headerBg,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            title: Text(
              isPetugas ? 'Profil Petugas' : 'Profil Pelapor',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                tooltip: 'Edit Profil',
                icon: const Icon(Icons.settings_outlined),
                onPressed: profile == null
                    ? null
                    : () => _showEditProfileSheet(profile),
              ),
            ],
          ),
          body: SafeArea(
            child: _buildBody(
              context: context,
              theme: theme,
              profile: profile,
              isPetugas: isPetugas,
              headerBg: headerBg,
              profileProvider: profileProvider,
              authProvider: authProvider,
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required ThemeData theme,
    required UserProfile? profile,
    required bool isPetugas,
    required Color headerBg,
    required ProfileProvider profileProvider,
    required AuthProvider authProvider,
  }) {
    if (profileProvider.isLoading && profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (profileProvider.errorMessage != null && profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 52,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                'Gagal Memuat Profil',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(profileProvider.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Coba Lagi',
                onPressed: () => profileProvider.loadProfile(
                  fallbackProfile: authProvider.currentUser,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.person_off_outlined,
                size: 52,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Data Pengguna Tidak Tersedia',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sesi masuk Anda belum aktif atau sudah berakhir. Silakan masuk kembali.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Ke Halaman Masuk',
                onPressed: () {
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil('/login', (route) => false);
                },
              ),
            ],
          ),
        ),
      );
    }

    final phoneDisplay = profile.phone.trim().isNotEmpty
        ? profile.phone.trim()
        : '-';

    return RefreshIndicator(
      onRefresh: () => profileProvider.loadProfile(
        fallbackProfile: authProvider.currentUser,
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (profileProvider.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      profileProvider.errorMessage!,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                _IdentityCard(
                  profile: profile,
                  isPetugas: isPetugas,
                  headerBg: headerBg,
                  initials: _getInitials(profile.fullName),
                  phoneDisplay: phoneDisplay,
                  onPickAvatar: _pickAvatar,
                  isUploadingAvatar: profileProvider.isUploadingAvatar,
                  avatarImageVersion: _avatarImageVersion,
                ),
                const SizedBox(height: 12),
                if (isPetugas)
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.hourglass_top_rounded,
                          iconColor: AppColors.statusMenunggu,
                          value: _statValue(
                            profileProvider,
                            profileProvider.petugasMenungguCount,
                          ),
                          label: 'Menunggu',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.build_outlined,
                          iconColor: AppColors.statusDiproses,
                          value: _statValue(
                            profileProvider,
                            profileProvider.petugasDiprosesCount,
                          ),
                          label: 'Diproses',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle,
                          iconColor: AppColors.statusSelesai,
                          value: _statValue(
                            profileProvider,
                            profileProvider.petugasSelesaiCount,
                          ),
                          label: 'Selesai',
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.edit_note_outlined,
                          iconColor: AppColors.statusDiproses,
                          value: _statValue(
                            profileProvider,
                            profileProvider.pelaporTotalReports,
                          ),
                          label: 'Laporan',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle,
                          iconColor: AppColors.statusSelesai,
                          value: _statValue(
                            profileProvider,
                            profileProvider.pelaporDoneReports,
                          ),
                          label: 'Selesai',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.drafts_outlined,
                          iconColor: AppColors.primary,
                          value: _statValue(
                            profileProvider,
                            profileProvider.pelaporDraftCount,
                          ),
                          label: 'Draf',
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                if (isPetugas)
                  _MenuCard(
                    items: [
                      _MenuItemData(
                        icon: Icons.assignment_outlined,
                        iconColor: AppColors.primary,
                        title: 'Data Tugas & Penanganan',
                        onTap: () => _openOfficerTaskSummary(profile),
                      ),
                      _MenuItemData(
                        icon: Icons.description_outlined,
                        iconColor: AppColors.primary,
                        title: 'Laporan Ditugaskan',
                        onTap: () => _openMyReports(
                          profile,
                          isPetugas: true,
                          title: 'Laporan Ditugaskan',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.history,
                        iconColor: AppColors.primary,
                        title: 'Riwayat Penanganan',
                        onTap: () => _openMyReports(
                          profile,
                          isPetugas: true,
                          title: 'Riwayat Penanganan',
                          initialStatus: 'Selesai',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.construction_outlined,
                        iconColor: AppColors.primary,
                        title: 'Peralatan & Tim',
                        onTap: () => _openOfficerEquipment(profile),
                      ),
                      _MenuItemData(
                        icon: Icons.verified_user_outlined,
                        iconColor: AppColors.primary,
                        title: 'Keamanan Akun',
                        onTap: () => _openAccountSecurity(profile.email),
                      ),
                    ],
                  )
                else
                  _MenuCard(
                    items: [
                      _MenuItemData(
                        icon: Icons.person_outline,
                        iconColor: const Color(0xFF2563EB),
                        title: 'Informasi Pribadi',
                        onTap: () => _showEditProfileSheet(profile),
                      ),
                      _MenuItemData(
                        icon: Icons.description_outlined,
                        iconColor: const Color(0xFF2563EB),
                        title: 'Laporan Saya',
                        onTap: () => _openMyReports(
                          profile,
                          isPetugas: false,
                          title: 'Laporan Saya',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.verified_user_outlined,
                        iconColor: const Color(0xFF2563EB),
                        title: 'Keamanan Akun',
                        onTap: () => _openAccountSecurity(profile.email),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                const _TeamDevelopersCard(),
                const SizedBox(height: 12),
                _LogoutCard(
                  isLoading: authProvider.isLoading,
                  onTap: _confirmAndLogout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  final UserProfile profile;
  final bool isPetugas;
  final Color headerBg;
  final String initials;
  final String phoneDisplay;
  final ValueChanged<ImageSource>? onPickAvatar;
  final bool isUploadingAvatar;
  final int avatarImageVersion;

  const _IdentityCard({
    required this.profile,
    required this.isPetugas,
    required this.headerBg,
    required this.initials,
    required this.phoneDisplay,
    this.onPickAvatar,
    this.isUploadingAvatar = false,
    this.avatarImageVersion = 0,
  });

  String _withCacheVersion(String url, int version) {
    if (version == 0) return url;
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    return uri
        .replace(
          queryParameters: {
            ...uri.queryParameters,
            'avatar_version': '$version',
          },
        )
        .toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final storedAvatarUrl = profile.avatarUrl?.trim();
    final avatarImageUrl = storedAvatarUrl == null || storedAvatarUrl.isEmpty
        ? null
        : _withCacheVersion(storedAvatarUrl, avatarImageVersion);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: headerBg.withValues(alpha: 0.14),
                    backgroundImage: avatarImageUrl == null
                        ? null
                        : NetworkImage(avatarImageUrl),
                    child: avatarImageUrl == null
                        ? Text(
                            initials,
                            style: TextStyle(
                              color: headerBg,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                  if (isUploadingAvatar)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (onPickAvatar != null)
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: PopupMenuButton<ImageSource>(
                        enabled: !isUploadingAvatar,
                        tooltip: 'Ubah foto profil',
                        onSelected: (source) => onPickAvatar?.call(source),
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: ImageSource.gallery,
                            child: Row(
                              children: [
                                Icon(Icons.photo_library_outlined),
                                SizedBox(width: 10),
                                Text('Pilih dari galeri'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: ImageSource.camera,
                            child: Row(
                              children: [
                                Icon(Icons.camera_alt_outlined),
                                SizedBox(width: 10),
                                Text('Ambil foto'),
                              ],
                            ),
                          ),
                        ],
                        child: Material(
                          color: headerBg,
                          shape: const CircleBorder(),
                          child: const SizedBox(
                            width: 26,
                            height: 26,
                            child: Icon(
                              Icons.camera_alt,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isPetugas
                            ? const Color(0xFF0284C7)
                            : const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isPetugas
                            ? 'Petugas Lapangan • Dinas PU'
                            : 'Masyarakat • Pelapor Aktif',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          isPetugas
                              ? Icons.badge_outlined
                              : Icons.email_outlined,
                          size: 14,
                          color: Colors.grey[700],
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isPetugas
                                ? '${profile.email} • $phoneDisplay'
                                : profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isPetugas) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Petugas Lapangan (Dinas Pekerjaan Umum / PU)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF0369A1),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

class _MenuItemData {
  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  const _MenuItemData({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });
}

class _MenuCard extends StatelessWidget {
  final List<_MenuItemData> items;

  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              InkWell(
                onTap: items[i].onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(items[i].icon, color: items[i].iconColor, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          items[i].title,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: Colors.grey[400],
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              if (i < items.length - 1)
                Divider(height: 1, indent: 48, color: Colors.grey[200]),
            ],
          ],
        ),
      ),
    );
  }
}

class _LogoutCard extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _LogoutCard({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              if (isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: errorColor,
                  ),
                )
              else
                Icon(Icons.logout, color: errorColor, size: 20),
              const SizedBox(width: 12),
              Text(
                'Keluar',
                style: TextStyle(
                  color: errorColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyReportsScreen extends StatefulWidget {
  final String userId;
  final bool isPetugas;
  final String title;
  final String? initialStatus;

  const _MyReportsScreen({
    required this.userId,
    required this.isPetugas,
    required this.title,
    this.initialStatus,
  });

  @override
  State<_MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<_MyReportsScreen> {
  final ReportRepository _reportRepository = ReportRepository();
  List<Report> _reports = const [];
  String? _selectedStatus;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final reports = widget.isPetugas
          ? await _reportRepository.fetchReports()
          : await _reportRepository.fetchMyReports(userId: widget.userId);
      if (!mounted) return;
      setState(() => _reports = reports);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<Report> get _filteredReports {
    final status = _selectedStatus;
    if (status == null) return _reports;
    return _reports.where((report) => report.status == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleReports = _filteredReports;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          _buildStatusFilters(theme),
          Expanded(child: _buildReportsBody(visibleReports, theme)),
        ],
      ),
    );
  }

  Widget _buildStatusFilters(ThemeData theme) {
    final statuses = <String?>[null, ...AppConstants.reportStatuses];

    return Material(
      color: theme.colorScheme.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            for (final status in statuses)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(status ?? 'Semua'),
                  selected: _selectedStatus == status,
                  selectedColor:
                      (status == null
                              ? AppColors.primary
                              : AppColors.byStatus(status))
                          .withValues(alpha: 0.14),
                  labelStyle: theme.textTheme.labelLarge?.copyWith(
                    color: _selectedStatus == status
                        ? (status == null
                              ? AppColors.primary
                              : AppColors.byStatus(status))
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: _selectedStatus == status
                        ? (status == null
                              ? AppColors.primary
                              : AppColors.byStatus(status))
                        : AppColors.border,
                  ),
                  onSelected: (_) => setState(() => _selectedStatus = status),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsBody(List<Report> reports, ThemeData theme) {
    if (_isLoading && _reports.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _reports.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadReports,
        child: _buildStateList(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal Memuat Laporan',
          message: _errorMessage!,
          actionLabel: 'Coba Lagi',
          onAction: _loadReports,
        ),
      );
    }

    if (reports.isEmpty) {
      final hasStatusFilter = _selectedStatus != null;
      return RefreshIndicator(
        onRefresh: _loadReports,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            if (_errorMessage != null) ...[
              _buildErrorBanner(theme),
              const SizedBox(height: 20),
            ],
            SizedBox(
              height: 260,
              child: _StateMessage(
                icon: Icons.inbox_outlined,
                title: hasStatusFilter
                    ? 'Tidak Ada Laporan $_selectedStatus'
                    : 'Belum Ada Laporan',
                message: hasStatusFilter
                    ? 'Tidak ditemukan laporan dengan status $_selectedStatus.'
                    : 'Laporan yang tersedia akan muncul di halaman ini.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReports,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: reports.length + (_errorMessage == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (_errorMessage != null && index == 0) {
            return _buildErrorBanner(theme);
          }
          final reportIndex = index - (_errorMessage == null ? 0 : 1);
          final report = reports[reportIndex];
          return ReportCard(
            report: report,
            onTap: () => Navigator.of(
              context,
            ).pushNamed('/report-detail', arguments: report.id),
          );
        },
      ),
    );
  }

  Widget _buildStateList({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        SizedBox(
          height: 240,
          child: _StateMessage(icon: icon, title: title, message: message),
        ),
        Center(
          child: FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(color: theme.colorScheme.onErrorContainer),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 44, color: AppColors.textMuted),
        const SizedBox(height: 12),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _OfficerTaskSummaryScreen extends StatefulWidget {
  final UserProfile profile;

  const _OfficerTaskSummaryScreen({required this.profile});

  @override
  State<_OfficerTaskSummaryScreen> createState() =>
      _OfficerTaskSummaryScreenState();
}

class _OfficerTaskSummaryScreenState extends State<_OfficerTaskSummaryScreen> {
  final ReportRepository _reportRepository = ReportRepository();
  List<Report> _reports = const [];
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final reports = await _reportRepository.fetchReports();
      if (!mounted) return;
      setState(() => _reports = reports);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  int _countForStatus(String status) {
    return _reports.where((report) => report.status == status).length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phoneDisplay = widget.profile.phone.trim().isEmpty
        ? '-'
        : widget.profile.phone.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Data Tugas & Penanganan')),
      body: RefreshIndicator(
        onRefresh: _loadReports,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_isLoading && _reports.isEmpty)
              const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null && _reports.isEmpty) ...[
              SizedBox(
                height: 220,
                child: _StateMessage(
                  icon: Icons.cloud_off_outlined,
                  title: 'Gagal Memuat Ringkasan',
                  message: _errorMessage!,
                ),
              ),
              Center(
                child: FilledButton(
                  onPressed: _loadReports,
                  child: const Text('Coba Lagi'),
                ),
              ),
            ] else ...[
              if (_errorMessage != null) ...[
                _buildErrorBanner(theme),
                const SizedBox(height: 12),
              ],
              _IdentityCard(
                profile: widget.profile,
                isPetugas: true,
                headerBg: AppColors.primary,
                initials: _getInitials(widget.profile.fullName),
                phoneDisplay: phoneDisplay,
              ),
              const SizedBox(height: 16),
              Text(
                'Ringkasan Laporan',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.hourglass_top_rounded,
                      iconColor: AppColors.statusMenunggu,
                      value: '${_countForStatus('Menunggu')}',
                      label: 'Menunggu',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.build_outlined,
                      iconColor: AppColors.statusDiproses,
                      value: '${_countForStatus('Diproses')}',
                      label: 'Diproses',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle_outline,
                      iconColor: AppColors.statusSelesai,
                      value: '${_countForStatus('Selesai')}',
                      label: 'Selesai',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Total laporan: ${_reports.length}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getInitials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildErrorBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(color: theme.colorScheme.onErrorContainer),
      ),
    );
  }
}

class _EquipmentItem {
  final String name;
  final String description;
  final IconData icon;

  const _EquipmentItem({
    required this.name,
    required this.description,
    required this.icon,
  });
}

class _OfficerEquipmentScreen extends StatefulWidget {
  final UserProfile profile;

  const _OfficerEquipmentScreen({required this.profile});

  @override
  State<_OfficerEquipmentScreen> createState() =>
      _OfficerEquipmentScreenState();
}

class _OfficerEquipmentScreenState extends State<_OfficerEquipmentScreen> {
  static const _equipment = [
    _EquipmentItem(
      name: 'Kendaraan Operasional',
      description: 'Kendaraan untuk mobilitas dan inspeksi lapangan.',
      icon: Icons.local_shipping_outlined,
    ),
    _EquipmentItem(
      name: 'Rompi Keselamatan',
      description: 'Perlengkapan keselamatan petugas di area jalan.',
      icon: Icons.health_and_safety_outlined,
    ),
    _EquipmentItem(
      name: 'Kerucut Lalu Lintas',
      description: 'Penanda dan pembatas area pekerjaan.',
      icon: Icons.traffic_outlined,
    ),
    _EquipmentItem(
      name: 'Peralatan Perbaikan',
      description: 'Perkakas dasar untuk penanganan kerusakan jalan.',
      icon: Icons.handyman_outlined,
    ),
    _EquipmentItem(
      name: 'Kamera Dokumentasi',
      description: 'Dokumentasi kondisi awal dan hasil penanganan.',
      icon: Icons.camera_alt_outlined,
    ),
  ];
  static const _statuses = ['Siap', 'Digunakan', 'Perawatan'];
  late final List<String> _equipmentStatuses;

  @override
  void initState() {
    super.initState();
    _equipmentStatuses = List<String>.filled(_equipment.length, 'Siap');
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Digunakan':
        return AppColors.statusDiproses;
      case 'Perawatan':
        return AppColors.severitySedang;
      default:
        return AppColors.severityRingan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Peralatan & Tim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Peralatan Lapangan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (var index = 0; index < _equipment.length; index++) ...[
            _buildEquipmentCard(index, theme),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          Text(
            'Anggota Tim CekJalan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < _TeamDevelopersCard._members.length;
                    index++
                  ) ...[
                    if (index > 0) const Divider(height: 18),
                    _buildTeamMember(
                      _TeamDevelopersCard._members[index],
                      theme,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Petugas: ${widget.profile.fullName} • ${widget.profile.email}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(int index, ThemeData theme) {
    final equipment = _equipment[index];
    final currentStatus = _equipmentStatuses[index];

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(equipment.icon, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    equipment.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  currentStatus,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: _statusColor(currentStatus),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              equipment.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final status in _statuses)
                  ChoiceChip(
                    label: Text(status),
                    selected: currentStatus == status,
                    selectedColor: _statusColor(status).withValues(alpha: 0.14),
                    labelStyle: theme.textTheme.labelSmall?.copyWith(
                      color: currentStatus == status
                          ? _statusColor(status)
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide(
                      color: currentStatus == status
                          ? _statusColor(status)
                          : AppColors.border,
                    ),
                    onSelected: (_) {
                      setState(() => _equipmentStatuses[index] = status);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamMember(_DeveloperMember member, ThemeData theme) {
    return Row(
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Text(
            '${member.name.trim()[0]}${member.name.trim().split(RegExp(r"\s+")).last[0]}'
                .toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            member.name,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          member.nim,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _AccountSecurityScreen extends StatefulWidget {
  final String email;

  const _AccountSecurityScreen({required this.email});

  @override
  State<_AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<_AccountSecurityScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  bool _isSendingReset = false;
  bool _isUpdatingPassword = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  void initState() {
    super.initState();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendPasswordReset() async {
    setState(() {
      _isSendingReset = true;
      _feedback = null;
    });

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(widget.email);
      if (!mounted) return;
      setState(() {
        _feedback = 'Tautan reset kata sandi telah dikirim ke ${widget.email}.';
        _feedbackIsError = false;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _feedback = error.message;
        _feedbackIsError = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _feedback = error.toString().replaceFirst('Exception: ', '');
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isSendingReset = false);
      }
    }
  }

  Future<void> _updatePassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final newPassword = _passwordController.text;
    setState(() {
      _isUpdatingPassword = true;
      _feedback = null;
    });

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      if (!mounted) return;
      _passwordController.clear();
      _confirmPasswordController.clear();
      setState(() {
        _feedback = 'Kata sandi berhasil diperbarui.';
        _feedbackIsError = false;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _feedback = error.message;
        _feedbackIsError = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _feedback = error.toString().replaceFirst('Exception: ', '');
        _feedbackIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isUpdatingPassword = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmailVerified =
        Supabase.instance.client.auth.currentUser?.emailConfirmedAt != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan Akun')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Email',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.email,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        isEmailVerified
                            ? Icons.verified_outlined
                            : Icons.info_outline,
                        color: isEmailVerified
                            ? AppColors.severityRingan
                            : AppColors.severitySedang,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        isEmailVerified
                            ? 'Email terverifikasi'
                            : 'Email belum terverifikasi',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isEmailVerified
                              ? AppColors.severityRingan
                              : AppColors.severitySedang,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _isSendingReset ? null : _sendPasswordReset,
                    icon: _isSendingReset
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.mark_email_read_outlined),
                    label: const Text('Kirim Tautan Reset Kata Sandi'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ubah Kata Sandi',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      enabled: !_isUpdatingPassword,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi baru',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if ((value ?? '').length < 6) {
                          return 'Kata sandi minimal 6 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmPasswordController,
                      enabled: !_isUpdatingPassword,
                      obscureText: _obscureConfirmation,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Konfirmasi kata sandi baru',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirmation = !_obscureConfirmation,
                          ),
                          icon: Icon(
                            _obscureConfirmation
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'Konfirmasi kata sandi tidak sama.';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _updatePassword(),
                    ),
                    if (_feedback != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _feedbackIsError
                              ? theme.colorScheme.errorContainer
                              : AppColors.severityRingan.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _feedback!,
                          style: TextStyle(
                            color: _feedbackIsError
                                ? theme.colorScheme.onErrorContainer
                                : AppColors.severityRingan,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isUpdatingPassword ? null : _updatePassword,
                      icon: _isUpdatingPassword
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_reset),
                      label: const Text('Simpan Kata Sandi Baru'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamDevelopersCard extends StatelessWidget {
  const _TeamDevelopersCard();

  static const _members = [
    _DeveloperMember(name: 'Tandika Winata', nim: '2415051080'),
    _DeveloperMember(name: 'Ni Komang Mirna Asih', nim: '2415051018'),
    _DeveloperMember(
      name: 'Amelia Elsa Syah Fitri Situmorang',
      nim: '2415051042',
    ),
    _DeveloperMember(name: 'Made Wilasih', nim: '2415051088'),
    _DeveloperMember(name: 'Ni Komang Trisna Cahyani', nim: '2415051072'),
  ];

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.groups_2_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tim Pengembang',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Kolaborator di balik CekJalan',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_members.length} anggota',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < _members.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      _initials(_members[i].name),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _members[i].name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _members[i].nim,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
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

class _DeveloperMember {
  final String name;
  final String nim;

  const _DeveloperMember({required this.name, required this.nim});
}

class _EditProfileSheetContent extends StatefulWidget {
  final UserProfile profile;

  const _EditProfileSheetContent({required this.profile});

  @override
  State<_EditProfileSheetContent> createState() =>
      _EditProfileSheetContentState();
}

class _EditProfileSheetContentState extends State<_EditProfileSheetContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _phoneController = TextEditingController(text: widget.profile.phone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Consumer<ProfileProvider>(
        builder: (context, profileProvider, _) {
          final errorText = _localError ?? profileProvider.errorMessage;

          return Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Profil',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: profileProvider.isUpdating
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (errorText != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      errorText,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                TextFormField(
                  controller: _nameController,
                  enabled: !profileProvider.isUpdating,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Nama lengkap wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  enabled: !profileProvider.isUpdating,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'No. Telepon',
                    hintText: 'Contoh: 081234567890',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Simpan Perubahan',
                  isLoading: profileProvider.isUpdating,
                  onPressed: profileProvider.isUpdating
                      ? null
                      : () async {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setState(() => _localError = null);

                          final fullName = _nameController.text;
                          final phone = _phoneController.text;
                          final success = await profileProvider.updateProfile(
                            fullName: fullName,
                            phone: phone,
                          );

                          if (!context.mounted) return;
                          if (success) {
                            Navigator.of(context).pop(true);
                          } else {
                            setState(() {
                              _localError =
                                  profileProvider.errorMessage ??
                                  'Gagal memperbarui profil.';
                            });
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
