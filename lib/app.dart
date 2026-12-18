import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'providers/auth_provider.dart';
import 'providers/cv_scan_provider.dart';
import 'providers/feed_provider.dart';
import 'providers/followup_provider.dart';
import 'providers/map_provider.dart';
import 'providers/offline_draft_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/report_detail_provider.dart';
import 'providers/report_form_provider.dart';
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
import 'screens/map/pick_location_map_screen.dart';
import 'screens/profile/about_team_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/report/create_report_form_screen.dart';
import 'screens/report/cv_scan_screen.dart';

/// Kerangka root aplikasi CekJalan dengan `MultiProvider` dan `MaterialApp`.
class CekJalanApp extends StatelessWidget {
  final List<SingleChildWidget>? providersOverride;

  const CekJalanApp({super.key, this.providersOverride});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers:
          providersOverride ??
          [
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
            ChangeNotifierProvider<CvScanProvider>(
              create: (_) => CvScanProvider(),
            ),
            ChangeNotifierProvider<ReportFormProvider>(
              create: (_) => ReportFormProvider(),
            ),
            ChangeNotifierProvider<FeedProvider>(
              create: (_) => FeedProvider(),
            ),
            ChangeNotifierProvider<MapProvider>(
              create: (_) => MapProvider(),
            ),
            ChangeNotifierProvider<ReportDetailProvider>(
              create: (_) => ReportDetailProvider(),
            ),
            ChangeNotifierProvider<FollowupProvider>(
              create: (_) => FollowupProvider(),
            ),
            ChangeNotifierProvider<OfflineDraftProvider>(
              create: (_) => OfflineDraftProvider(),
            ),
          ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
        routes: <String, WidgetBuilder>{
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/profile': (_) => const ProfileScreen(),
          '/about-team': (_) => const AboutTeamScreen(),
          '/cv-scan': (_) => const CvScanScreen(),
          '/create-report': (_) => const CreateReportFormScreen(),
          '/home-feed': (_) => const HomeFeedScreen(),
          '/search-filter': (_) => const SearchFilterScreen(),
          '/map-radar': (_) => const MapRadarScreen(),
          '/nearby-reports': (_) => const NearbyReportsScreen(),
          '/area-summary': (_) => const AreaSummaryScreen(),
          '/pick-location-map': (_) => const PickLocationMapScreen(),
          '/report-detail': (_) => const ReportDetailScreen(),
          '/petugas-followup': (_) => const PetugasFollowUpScreen(),
          '/my-reports': (_) => const MyReportsScreen(),
          '/offline-draft': (_) => const OfflineDraftScreen(),
        },
      ),
    );
  }
}
