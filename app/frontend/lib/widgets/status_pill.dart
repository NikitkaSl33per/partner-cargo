import 'package:flutter/material.dart';

import '../theme/tokens.dart';

enum StatusTone { neutral, info, success, warning, danger, brand }

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = _tone(tone, isDark);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: colors.$2),
            const SizedBox(width: 4),
          ] else
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: colors.$2,
                shape: BoxShape.circle,
              ),
            ),
          Text(
            label,
            style: TextStyle(
              color: colors.$2,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _tone(StatusTone t, bool isDark) {
    return switch (t) {
      StatusTone.success => (AppColors.successSoft, const Color(0xFF0F8043)),
      StatusTone.warning => (AppColors.warningSoft, const Color(0xFFB45309)),
      StatusTone.danger => (AppColors.dangerSoft, const Color(0xFFB91C1C)),
      StatusTone.info => (AppColors.infoSoft, const Color(0xFF1D4ED8)),
      StatusTone.brand => (AppColors.brandSoft, AppColors.brandDark),
      StatusTone.neutral => (
          isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
          isDark ? AppColors.inkMutedDark : AppColors.inkMuted,
        ),
    };
  }
}
