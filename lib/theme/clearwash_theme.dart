import 'package:flutter/material.dart';

import '../models/carwash_order.dart';

/// InspoAI Stripe-inspired fintech design tokens, chromatic shadows, and typography helpers.
abstract final class ClearWashTheme {
  // Core Surface & Ink Tokens (Stripe Financial Palette)
  static const Color canvas = Color(0xFFF6F9FC);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF4F5FF);
  static const Color slateInk = Color(0xFF061B31);
  static const Color slateSecondary = Color(0xFF273951);
  static const Color slateMuted = Color(0xFF64748D);
  static const Color slateSubtleText = Color(0xFF64748D);
  static const Color actionCobalt = Color(0xFF533AFD);
  static const Color brightCobalt = Color(0xFF4434D4);
  static const Color brandDark = Color(0xFF1C1E54);
  static const Color darkNavy = Color(0xFF0D253D);
  static const Color purpleLight = Color(0xFFB9B9F9);
  static const Color purpleSoftBorder = Color(0xFFD6D9FC);
  static const Color rubyAccent = Color(0xFFEA2261);
  static const Color magentaAccent = Color(0xFFF96BEE);
  static const Color borderSlate = Color(0xFFD4DEE9);
  static const Color borderHairline = Color(0xFFE5EDF5);

  // Operational Status Tokens (Stripe Semantic Palette)
  static const Color waitingBg = Color(0xFFFEF8EE);
  static const Color waitingAccent = Color(0xFFD99438);
  static const Color waitingText = Color(0xFF9B6829);

  static const Color washingBg = Color(0xFFEEF0FF);
  static const Color washingAccent = Color(0xFF533AFD);
  static const Color washingText = Color(0xFF2E2B8C);

  static const Color readyBg = Color(0xFFE7F8ED);
  static const Color readyAccent = Color(0xFF15BE53);
  static const Color readyText = Color(0xFF108C3D);

  static const Color errorRed = Color(0xFFEA2261);
  static const Color errorBg = Color(0xFFFEEBF1);
  static const Color errorBorder = Color(0xFFF7B4CA);

  // Motion defaults
  static const Duration motionDuration = Duration(milliseconds: 180);
  static const Curve motionCurve = Curves.easeOutCubic;

  /// Stripe multi-layer blue-tinted chromatic card shadow (Standard Level 2).
  static List<BoxShadow> get softShadow => const [
    BoxShadow(
      color: Color(0x1632325D),
      blurRadius: 18,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 8,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  /// Deep indigo-tinted multi-layer elevation for hero & dark cards (Level 3).
  static List<BoxShadow> get featuredShadow => const [
    BoxShadow(
      color: Color(0x3332325D),
      blurRadius: 28,
      spreadRadius: -8,
      offset: Offset(0, 14),
    ),
    BoxShadow(
      color: Color(0x16000000),
      blurRadius: 12,
      spreadRadius: -4,
      offset: Offset(0, 6),
    ),
  ];

  /// Shared Stripe-style container with crisp hairline border and blue-tinted lift.
  static BoxDecoration cardDecoration({
    Color color = surfaceCard,
    Color? borderColor,
    double borderWidth = 1.0,
    double radius = 10,
    bool elevated = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? borderHairline,
        width: borderWidth,
      ),
      boxShadow: elevated ? softShadow : null,
    );
  }

  /// Fintech bottom sheet surface decoration.
  static BoxDecoration sheetDecoration() => const BoxDecoration(
    color: surfaceCard,
    borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
  );

  /// Subtle centered handle shared across modal sheets.
  static Widget sheetGrabber() {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: borderSlate,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  /// Tabular numerals (`tnum`) for prices/timers; fixed-width monospace for 58mm thermal/CSV.
  static TextStyle monoStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = slateInk,
    double? letterSpacing = -0.2,
    double? height,
    bool fixedWidth = false,
  }) {
    return TextStyle(
      fontFamily: fixedWidth ? 'monospace' : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Measured Stripe-style headline typography in Deep Navy with tight negative tracking.
  static TextStyle headingStyle({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w600,
    Color color = slateInk,
    double letterSpacing = -0.35,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Crisp technical micro-label for section tags and metadata.
  static TextStyle sectionLabelStyle({
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w600,
    Color color = slateMuted,
    double letterSpacing = 0.4,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Resolves the background, border accent, and text foreground for an [OrderStatus].
  static ({Color background, Color accent, Color foreground}) statusPalette(
    OrderStatus status,
  ) {
    return switch (status) {
      OrderStatus.waiting => (
        background: waitingBg,
        accent: waitingAccent,
        foreground: waitingText,
      ),
      OrderStatus.washing => (
        background: washingBg,
        accent: washingAccent,
        foreground: washingText,
      ),
      OrderStatus.ready => (
        background: readyBg,
        accent: readyAccent,
        foreground: readyText,
      ),
      OrderStatus.completed => (
        background: const Color(0xFFF1F5F9),
        accent: borderSlate,
        foreground: slateSecondary,
      ),
      OrderStatus.cancelled => (
        background: errorBg,
        accent: errorBorder,
        foreground: errorRed,
      ),
    };
  }
}
