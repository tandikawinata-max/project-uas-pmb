import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Jenis badge semantik yang didukung oleh [StatusBadge].
enum StatusBadgeType { status, severity }

/// Badge berwarna otomatis untuk status laporan maupun tingkat keparahan.
class StatusBadge extends StatelessWidget {
  final String label;
  final StatusBadgeType type;

  const StatusBadge({
    super.key,
    required this.label,
    this.type = StatusBadgeType.status,
  });

  const StatusBadge.status(this.label, {super.key})
      : type = StatusBadgeType.status;

  const StatusBadge.severity(this.label, {super.key})
      : type = StatusBadgeType.severity;

  @override
  Widget build(BuildContext context) {
    final Color toneColor = type == StatusBadgeType.severity
        ? AppColors.bySeverity(label)
        : AppColors.byStatus(label);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: toneColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: toneColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: toneColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
