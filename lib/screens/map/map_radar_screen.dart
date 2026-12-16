import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';

class MapRadarScreen extends StatelessWidget {
  const MapRadarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MapRadarScreen'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Text(
            'MapRadarScreen - Dalam Pengerjaan (Amel)',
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
