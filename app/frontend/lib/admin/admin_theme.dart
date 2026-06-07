import 'package:flutter/material.dart';

class AdminColors {
  AdminColors._();

  // Backgrounds
  static const bg = Color(0xFF0B1020);          // канвас
  static const surface = Color(0xFF111733);     // карточки
  static const surfaceAlt = Color(0xFF161D3A);  // вторичная поверхность
  static const sidebar = Color(0xFF0E1430);
  static const border = Color(0xFF243056);
  static const borderSoft = Color(0xFF1C2545);

  // Text
  static const ink = Color(0xFFF8FAFC);
  static const inkMuted = Color(0xFF94A3B8);
  static const inkSubtle = Color(0xFF64748B);

  // Brand & semantic
  static const brand = Color(0xFF6366F1);        // indigo-500
  static const brandSoft = Color(0xFF4F46E5);    // indigo-600
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const info = Color(0xFF38BDF8);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F46E5), Color(0xFF8B5CF6)],
  );
}

class AdminRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
}

class AdminSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class AdminTheme {
  static ThemeData build() {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = base.textTheme.apply(
      bodyColor: AdminColors.ink,
      displayColor: AdminColors.ink,
      fontFamily: 'Inter',
    );

    return base.copyWith(
      scaffoldBackgroundColor: AdminColors.bg,
      canvasColor: AdminColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AdminColors.brand,
        secondary: AdminColors.brand,
        surface: AdminColors.surface,
        error: AdminColors.danger,
        onPrimary: Colors.white,
        onSurface: AdminColors.ink,
      ),
      textTheme: textTheme,
      dividerColor: AdminColors.border,
      cardTheme: CardThemeData(
        color: AdminColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AdminColors.borderSoft),
          borderRadius: BorderRadius.circular(AdminRadius.lg),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AdminColors.bg,
        foregroundColor: AdminColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminColors.surfaceAlt,
        hintStyle: const TextStyle(color: AdminColors.inkSubtle),
        labelStyle: const TextStyle(color: AdminColors.inkMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminRadius.md),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminRadius.md),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminRadius.md),
          borderSide: const BorderSide(color: AdminColors.brand, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminColors.brand,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AdminRadius.md),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AdminColors.brand,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AdminRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminColors.ink,
          side: const BorderSide(color: AdminColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AdminRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AdminColors.brand),
      ),
      iconTheme: const IconThemeData(color: AdminColors.ink),
      dialogTheme: DialogThemeData(
        backgroundColor: AdminColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminRadius.lg),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AdminColors.surface,
        contentTextStyle: const TextStyle(color: AdminColors.ink),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminRadius.md),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AdminColors.borderSoft,
        thickness: 1,
        space: 1,
      ),
      dataTableTheme: const DataTableThemeData(
        headingTextStyle: TextStyle(
          color: AdminColors.inkMuted,
          fontWeight: FontWeight.w600,
          fontSize: 12,
          letterSpacing: 0.4,
        ),
        dataTextStyle: TextStyle(color: AdminColors.ink, fontSize: 13.5),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AdminColors.surfaceAlt,
        side: BorderSide(color: AdminColors.border),
        labelStyle: TextStyle(color: AdminColors.ink),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AdminColors.brand),
    );
  }
}
