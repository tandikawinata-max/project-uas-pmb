import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/detail/petugas_followup_screen.dart';
import 'screens/detail/report_detail_screen.dart';
import 'screens/feed/home_feed_screen.dart';
import 'screens/feed/search_filter_screen.dart';
import 'screens/history/my_reports_screen.dart';
import 'screens/history/offline_draft_screen.dart';
import 'screens/map/area_summary_screen.dart';
import 'screens/map/map_radar_screen.dart';
import 'screens/map/nearby_reports_screen.dart';
import 'screens/profile/about_team_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/report/create_report_form_screen.dart';
import 'screens/report/cv_scan_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
    final supabaseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
    if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
    }
  } catch (error) {
    debugPrint('Inisialisasi .env/Supabase dilewati: $error');
  }

  runApp(const CekJalanApp());
}

abstract final class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String aboutTeam = '/about-team';
  static const String cvScan = '/cv-scan';
  static const String createReportForm = '/create-report';
  static const String homeFeed = '/home-feed';
  static const String searchFilter = '/search-filter';
  static const String mapRadar = '/map-radar';
  static const String nearbyReports = '/nearby-reports';
  static const String areaSummary = '/area-summary';
  static const String reportDetail = '/report-detail';
  static const String petugasFollowUp = '/petugas-followup';
  static const String myReports = '/my-reports';
  static const String offlineDraft = '/offline-draft';
}

class CekJalanApp extends StatelessWidget {
  const CekJalanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CekJalan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: Center(
          child: Text('CekJalan — Setup Proyek Siap'),
        ),
      ),
      routes: <String, WidgetBuilder>{
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.aboutTeam: (_) => const AboutTeamScreen(),
        AppRoutes.cvScan: (_) => const CvScanScreen(),
        AppRoutes.createReportForm: (_) => const CreateReportFormScreen(),
        AppRoutes.homeFeed: (_) => const HomeFeedScreen(),
        AppRoutes.searchFilter: (_) => const SearchFilterScreen(),
        AppRoutes.mapRadar: (_) => const MapRadarScreen(),
        AppRoutes.nearbyReports: (_) => const NearbyReportsScreen(),
        AppRoutes.areaSummary: (_) => const AreaSummaryScreen(),
        AppRoutes.reportDetail: (_) => const ReportDetailScreen(),
        AppRoutes.petugasFollowUp: (_) => const PetugasFollowUpScreen(),
        AppRoutes.myReports: (_) => const MyReportsScreen(),
        AppRoutes.offlineDraft: (_) => const OfflineDraftScreen(),
      },
    );
  }
}
