import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cek_jalan/app.dart';
import 'package:cek_jalan/core/app_theme.dart';
import 'package:cek_jalan/core/utils/validators.dart';
import 'package:cek_jalan/providers/auth_provider.dart';
import 'package:cek_jalan/repositories/auth_repository.dart';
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
    String phone = '',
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
}
