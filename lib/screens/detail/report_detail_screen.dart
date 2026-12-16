import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ReportDetailScreen'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Text(
            'ReportDetailScreen - Dalam Pengerjaan (Wila)',
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
