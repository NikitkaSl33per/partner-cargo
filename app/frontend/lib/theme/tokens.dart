import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand
  static const Color brand = Color(0xFF5B6CFF);
  static const Color brandDark = Color(0xFF3D4DDB);
  static const Color brandSoft = Color(0xFFEEF0FF);

  // Neutrals — light
  static const Color ink = Color(0xFF0B0B0F);
  static const Color inkMuted = Color(0xFF6B7280);
  static const Color paper = Color(0xFFF7F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1F2F5);
  static const Color border = Color(0xFFE5E7EB);

  // Neutrals — dark
  static const Color inkOnDark = Color(0xFFF7F7F9);
  static const Color inkMutedDark = Color(0xFF9CA3AF);
  static const Color paperDark = Color(0xFF0A0A0B);
  static const Color surfaceDark = Color(0xFF131318);
  static const Color surfaceAltDark = Color(0xFF1C1C22);
  static const Color borderDark = Color(0xFF26262E);

  // Semantic
  static const Color success = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoSoft = Color(0xFFDBEAFE);
}

class AppRadius {
  AppRadius._();
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

class AppShadows {
  AppShadows._();

  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> medium = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> sharp = [
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
}

class AppDurations {
  AppDurations._();
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);
}
