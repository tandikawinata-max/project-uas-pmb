import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cek_jalan/app.dart';
import 'package:cek_jalan/core/app_theme.dart';
import 'package:cek_jalan/core/utils/validators.dart';
import 'package:cek_jalan/models/area_summary.dart';
import 'package:cek_jalan/models/report.dart';
import 'package:cek_jalan/models/user_profile.dart';
import 'package:cek_jalan/providers/auth_provider.dart';
import 'package:cek_jalan/providers/map_provider.dart';
import 'package:cek_jalan/screens/auth/register_screen.dart';
import 'package:cek_jalan/screens/profile/about_team_screen.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  UserProfile? get currentUser => null;

  @override
  bool get isLoggedIn => false;

  @override
  void clearError() {}

  @override
  Future<bool> login({
    required String email,
    required String password,
  }) async => false;

  @override
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async => false;

  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('CekJalanApp menampilkan LoginScreen pada halaman awal', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      CekJalanApp(
        providersOverride: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => _FakeAuthProvider(),
          ),
        ],
      ),
    );

    expect(find.text('CekJalan'), findsOneWidget);
    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });

  testWidgets('RegisterScreen menampilkan opsi Pelapor/Petugas tanpa field phone', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      ),
    );

    expect(find.text('Pelapor'), findsOneWidget);
    expect(find.text('Petugas'), findsOneWidget);
    expect(find.textContaining('Telepon'), findsNothing);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
  });

  testWidgets('AboutTeamScreen menampilkan seluruh 5 anggota tim dan NIM', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AboutTeamScreen(),
      ),
    );

    const expectedMembers = <String, String>{
      'Tandika': '2415051080',
      'Mirna': '2415051018',
      'Trisna': '2415051072',
      'Amel': '2415051042',
      'Wila': '2415051088',
    };

    for (final entry in expectedMembers.entries) {
      expect(find.textContaining(entry.key), findsWidgets);
      expect(find.textContaining(entry.value), findsOneWidget);
    }
  });

  group('UserProfile', () {
    test('fromJson menormalkan role Pelapor/Petugas dan memakai fallbackEmail', () {
      final pelapor = UserProfile.fromJson(
        {'id': 'u1', 'full_name': 'Mirna', 'role': 'masyarakat'},
        fallbackEmail: 'mirna@example.com',
      );
      final petugas = UserProfile.fromJson({
        'id': 'u2',
        'full_name': 'Petugas Bali',
        'email': 'petugas@example.com',
        'role': 'petugas',
      });

      expect(pelapor.role, 'Pelapor');
      expect(pelapor.email, 'mirna@example.com');
      expect(pelapor.isPetugas, isFalse);
      expect(petugas.role, 'Petugas');
      expect(petugas.isPetugas, isTrue);
    });
  });

  group('Validators', () {
    test('requiredField menolak input kosong atau spasi saja', () {
      expect(Validators.requiredField(null, label: 'Judul'), 'Judul wajib diisi');
      expect(Validators.requiredField('   ', label: 'Judul'), 'Judul wajib diisi');
      expect(Validators.requiredField('Jalan Berlubang', label: 'Judul'), isNull);
    });

    test('reportTitle & reportDescription menegakkan panjang minimal', () {
      expect(
        Validators.reportTitle('Rusak'),
        isNull,
      );
      expect(
        Validators.reportTitle('Jln'),
        'Judul laporan minimal ${Validators.minReportTitleLength} karakter',
      );
      expect(
        Validators.reportDescription('Pendek'),
        'Deskripsi laporan minimal ${Validators.minReportDescriptionLength} karakter',
      );
      expect(
        Validators.reportDescription('Lubang cukup dalam di lajur kiri jalan.'),
        isNull,
      );
    });

    test('email & password memvalidasi format dan panjang minimal', () {
      expect(Validators.email('bukan-email'), 'Format email tidak valid');
      expect(Validators.email('tandika@example.com'), isNull);
      expect(
        Validators.password('12345'),
        'Password minimal ${Validators.minPasswordLength} karakter',
      );
      expect(Validators.password('123456'), isNull);
    });
  });

  group('AreaSummary & MapProvider', () {
    test('AreaSummary.fromReports mengagregasi kategori, keparahan, dan status', () {
      const sampleReports = [
        Report(
          id: 'r1',
          userId: 'u1',
          title: 'Lubang Jalan Renon',
          description: 'Aspal berlubang cukup dalam di jalur utama.',
          category: 'road_damage',
          severity: 'Bahaya',
          status: 'Menunggu',
          imageUrl: 'https://example.com/1.jpg',
          latitude: -8.6705,
          longitude: 115.2126,
        ),
        Report(
          id: 'r2',
          userId: 'u2',
          title: 'Trotoar Rusak Sanur',
          description: 'Paving trotoar amblas di depan pertokoan.',
          category: 'sidewalk_hazard',
          severity: 'Sedang',
          status: 'Diproses',
          imageUrl: 'https://example.com/2.jpg',
          latitude: -8.6889,
          longitude: 115.2611,
        ),
        Report(
          id: 'r3',
          userId: 'u3',
          title: 'PJU Mati Kuta',
          description: 'Lampu penerangan jalan padam sepanjang 50 meter.',
          category: 'safety_facility',
          severity: 'Ringan',
          status: 'Selesai',
          imageUrl: 'https://example.com/3.jpg',
          latitude: -8.7185,
          longitude: 115.1686,
        ),
      ];

      final summary = AreaSummary.fromReports(sampleReports);

      expect(summary.totalReports, 3);
      expect(summary.isEmpty, isFalse);
      expect(summary.countForCategory('road_damage'), 1);
      expect(summary.countForCategory('sidewalk_hazard'), 1);
      expect(summary.countForCategory('safety_facility'), 1);
      expect(summary.countForSeverity('Bahaya'), 1);
      expect(summary.countForSeverity('Sedang'), 1);
      expect(summary.countForSeverity('Ringan'), 1);
      expect(summary.countForStatus('Menunggu'), 1);
      expect(summary.countForStatus('Diproses'), 1);
      expect(summary.countForStatus('Selesai'), 1);
      expect(AreaSummary.empty().isEmpty, isTrue);
    });

    test('MapProvider memformat jarak meter/km dan mengelola filter peta', () {
      final provider = MapProvider();

      expect(provider.formatDistance(420), '420 m');
      expect(provider.formatDistance(1500), '1.5 km');
      expect(provider.formatDistance(2000), '2 km');
      expect(provider.formatDistance(-5), '-');

      provider.setCategoryFilter('road_damage');
      provider.setSeverityFilter('Bahaya');
      provider.setStatusFilter('Menunggu');
      expect(provider.hasActiveFilter, isTrue);
      expect(provider.selectedCategory, 'road_damage');

      provider.setCategoryFilter('road_damage');
      expect(provider.selectedCategory, isNull);

      provider.clearFilters();
      expect(provider.hasActiveFilter, isFalse);

      provider.setMaxRadiusMeters(5000);
      expect(provider.maxRadiusMeters, 5000);
      provider.setMaxRadiusMeters(5000);
      expect(provider.maxRadiusMeters, isNull);
    });
  });
}
