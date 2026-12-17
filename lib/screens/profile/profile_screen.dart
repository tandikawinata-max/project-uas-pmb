import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/primary_button.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onLogoutSuccess;

  const ProfileScreen({super.key, this.onLogoutSuccess});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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

  void _showInfoDialog(String title, String description) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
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
                        onTap: () => _showInfoDialog(
                          'Data Tugas & Penanganan',
                          'Rekap penanganan jalan rusak untuk ${profile.fullName} (${profile.email}).',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.description_outlined,
                        iconColor: AppColors.primary,
                        title: 'Laporan Ditugaskan',
                        onTap: () => _showInfoDialog(
                          'Laporan Ditugaskan',
                          'Daftar tiket laporan jalan yang sedang ditugaskan kepada petugas.',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.history,
                        iconColor: AppColors.primary,
                        title: 'Riwayat Penanganan',
                        onTap: () => _showInfoDialog(
                          'Riwayat Penanganan',
                          'Arsip laporan yang telah selesai diperbaiki dan diverifikasi.',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.construction_outlined,
                        iconColor: AppColors.primary,
                        title: 'Peralatan & Tim',
                        onTap: () => _showInfoDialog(
                          'Peralatan & Tim',
                          'Unit lapangan: Petugas Lapangan • Dinas PU\nKontak: $phoneDisplay',
                        ),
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
                        onTap: () => _showInfoDialog(
                          'Laporan Saya',
                          'Nama: ${profile.fullName}\nEmail: ${profile.email}\nNo. Telepon: $phoneDisplay',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.history,
                        iconColor: const Color(0xFF2563EB),
                        title: 'Riwayat Kontribusi',
                        onTap: () => _showInfoDialog(
                          'Riwayat Kontribusi',
                          'Kontribusi pelaporan kondisi jalan oleh ${profile.fullName}.',
                        ),
                      ),
                      _MenuItemData(
                        icon: Icons.verified_user_outlined,
                        iconColor: const Color(0xFF2563EB),
                        title: 'Keamanan Akun',
                        onTap: () => _showInfoDialog(
                          'Keamanan Akun',
                          'Akun terdaftar dengan email ${profile.email}.',
                        ),
                      ),
                    ],
                  ),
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

  const _IdentityCard({
    required this.profile,
    required this.isPetugas,
    required this.headerBg,
    required this.initials,
    required this.phoneDisplay,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              CircleAvatar(
                radius: 28,
                backgroundColor: headerBg.withValues(alpha: 0.14),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: headerBg,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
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
    return Container(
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
        children: [
          for (int i = 0; i < items.length; i++) ...[
            ListTile(
              dense: true,
              leading: Icon(items[i].icon, color: items[i].iconColor, size: 20),
              title: Text(
                items[i].title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
                size: 20,
              ),
              onTap: items[i].onTap,
            ),
            if (i < items.length - 1)
              Divider(height: 1, indent: 48, color: Colors.grey[200]),
          ],
        ],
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
    final errorColor = Theme.of(context).colorScheme.error;

    return Container(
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
      child: ListTile(
        dense: true,
        enabled: !isLoading,
        leading: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: errorColor,
                ),
              )
            : Icon(Icons.logout, color: errorColor, size: 20),
        title: Text(
          'Keluar',
          style: TextStyle(
            color: errorColor,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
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

                          final success = await profileProvider.updateProfile(
                            fullName: _nameController.text,
                            phone: _phoneController.text,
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
