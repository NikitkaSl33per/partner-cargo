import 'package:flutter/material.dart';

import '../theme/tokens.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

enum AppButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final palette = switch (variant) {
      AppButtonVariant.primary => _Palette(
          bg: AppColors.brand,
          fg: Colors.white,
          border: null,
          pressed: AppColors.brandDark,
        ),
      AppButtonVariant.secondary => _Palette(
          bg: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
          fg: isDark ? AppColors.inkOnDark : AppColors.ink,
          border: null,
          pressed: isDark ? AppColors.borderDark : AppColors.border,
        ),
      AppButtonVariant.ghost => _Palette(
          bg: Colors.transparent,
          fg: AppColors.brand,
          border: null,
          pressed: AppColors.brandSoft,
        ),
      AppButtonVariant.danger => _Palette(
          bg: AppColors.danger,
          fg: Colors.white,
          border: null,
          pressed: const Color(0xFFC81E1E),
        ),
    };

    final height = switch (size) {
      AppButtonSize.sm => 40.0,
      AppButtonSize.md => 48.0,
      AppButtonSize.lg => 56.0,
    };

    final fontSize = switch (size) {
      AppButtonSize.sm => 13.0,
      AppButtonSize.md => 15.0,
      AppButtonSize.lg => 16.0,
    };

    final disabled = onPressed == null || isLoading;

    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation(palette.fg),
            ),
          )
        : Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: fontSize + 4, color: palette.fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.fg,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(trailingIcon, size: fontSize + 4, color: palette.fg),
              ],
            ],
          );

    return AnimatedOpacity(
      duration: AppDurations.fast,
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: palette.bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          splashColor: palette.pressed.withValues(alpha: 0.3),
          highlightColor: palette.pressed.withValues(alpha: 0.2),
          child: Container(
            height: height,
            width: fullWidth ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: palette.border,
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Palette {
  const _Palette({
    required this.bg,
    required this.fg,
    required this.pressed,
    this.border,
  });
  final Color bg;
  final Color fg;
  final Color pressed;
  final BoxBorder? border;
}
