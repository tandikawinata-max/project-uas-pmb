import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';

class PetugasFollowUpScreen extends StatelessWidget {
  const PetugasFollowUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PetugasFollowUpScreen'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.standardPadding),
          child: Text(
            'PetugasFollowUpScreen - Dalam Pengerjaan (Wila)',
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
