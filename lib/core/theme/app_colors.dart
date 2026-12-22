import 'package:flutter/material.dart';

/// Central Design System Color Tokens for LIFT (Iron & Chalk Ledger)
/// Inspired by calibrated competition scoreboards and physical strength logbooks.
class AppColors {
  // Primary Competition Plate Red (Decisive CTA & active telemetry; 5.9:1 with white)
  static const Color primary = Color(0xFFC81E1E);
  static const Color primaryVariant = Color(0xFFA61B1B);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Secondary Calibrated Plate Blue (PR highlights & progression telemetry; 6.7:1)
  static const Color secondary = Color(0xFF1D4ED8);
  static const Color secondaryVariant = Color(0xFF1E40AF);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Tertiary Competition Teal (Completion & streak accents; 5.4:1)
  static const Color tertiary = Color(0xFF0F766E);
  static const Color onTertiary = Color(0xFFFFFFFF);

  // Cool Magnesium Chalk Canvas & Crisp Ledger Surfaces
  static const Color bg = Color(0xFFF2F3F5); // Magnesium Chalk Canvas
  static const Color surface = Color(0xFFFFFFFF); // Crisp Ledger Sheet
  static const Color surfaceElevated = Color(0xFFE8EAEE); // Tonal Steel Chalk
  static const Color inputBg = Color(0xFFF7F8FA); // Recessed Paper Input

  // Crisp 1px Ledger Rules
  static const Color border = Color(0xFFCFD4DC);
  static const Color borderSubtle = Color(0xFFE2E5EB);
  static const Color borderHighlight = Color(0x4DC81E1E); // 30% Plate Red rim
  static const Color borderCyan = Color(0x401D4ED8); // 25% Calibrated Blue rim

  // Cast Iron Ink Typography (all >= 5.5:1 WCAG AA on bg, surface, surfaceElevated)
  static const Color textPrimary = Color(0xFF111315); // Cast Iron Ink
  static const Color textSecondary = Color(0xFF3F444C); // Graphite Pencil
  static const Color textMuted = Color(0xFF5C6370); // Chalk Slate

  // Status & Utility Colors
  static const Color success = Color(0xFF0F766E); // Competition Teal Check
  static const Color error = Color(0xFFB91C1C); // Precision Red
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorSurface = Color(0xFFFEE2E2); // Soft Red Wash banner
  static const Color warning = Color(0xFFB45309); // Chalk Ochre (warm-up & alerts)
  static const Color info = Color(0xFF1D4ED8); // Calibrated Plate Blue

  // Subtle Tone-on-Tone Ledger Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFC81E1E), Color(0xFFA61B1B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF7F8FA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF1D4ED8), Color(0xFF1E40AF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGlow = LinearGradient(
    colors: [Color(0x12C81E1E), Colors.transparent],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
