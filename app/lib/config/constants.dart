import 'package:material_ui/material_ui.dart';

// Colors used to create the App-Theme (palette taken over from the reference repo).
abstract final class AppColors {
  // Brand (amber and slate accents)
  static const brand = Color(0xFFF5A622);
  static const onBrand = Color(0xFF000000);
  static const brandAccent = Color(0xFF3A4A63);
  static const onBrandAccent = Color(0xFFFFFFFF);

  // Light neutrals
  static const lightBg = Color(0xFFF5F3EF); // Cream background
  static const lightSurface = Color(0xFFFFFFFF); // White surface
  static const lightTextPrimary = Color(0xFF1A2234); // Dark navy
  static const lightTextSecondary = Color(0xFF3A4A63); // Slate blue
  static const lightSurfaceAlt = Color(0xFFEDEAE4); // Inputs, chips, status areas
  static const lightBorder = Color(0xFFDDD8CF); // Dividers and outlines of bars/cards

  // Dark neutrals
  static const darkBg = Color(0xFF0E1420); // Deepest navy
  static const darkSurface = Color(0xFF1F293B); // Dark surface
  static const darkTextPrimary = Color(0xFFE2E8F0); // Light cool gray
  // Deviates from the reference (0xFF2C3D57), which had too little contrast on the dark background.
  static const darkTextSecondary = Color(0xFF94A3B8); // Muted slate
  static const darkSurfaceAlt = Color(0xFF172031); // Inputs, chips, status areas
  static const darkBorder = Color(0xFF2C3A52); // Dividers and outlines of bars/cards

  // Semantic
  static const success = Color(0xFF30C880); // Green
  static const warning = Color(0xFFF5A622); // Amber
  static const danger = Color(0xFFEF6060); // Red
  static const onDanger = Color(0xFFFFFFFF);
  // Amber has only 2.0:1 on white; icons/marks need 3:1 (WCAG 1.4.11) → darker amber in light mode (4.2:1).
  static const warningOnLight = Color(0xFFB26A00);

  // Charts (single series): slate on light (9.0:1); the mockup's dark #5A6E8F has 2.8:1 → #7D93B5 (4.7:1).
  static const chartBarLight = Color(0xFF3A4A63);
  static const chartBarDark = Color(0xFF7D93B5);

  // Code viewer syntax colors (F5.1), each >= 4.5:1 on the light (#FFFFFF) / dark (#1F293B) surface.
  static const codeKeywordLight = Color(0xFF2448A8);
  static const codeTypeLight = Color(0xFF8A5300);
  static const codeStringLight = Color(0xFF2E7D32);
  static const codeNumberLight = Color(0xFFB0306A);
  static const codeCommentLight = Color(0xFF6B7280);
  static const codeAnnotationLight = Color(0xFF7C4DBA);
  static const codeKeywordDark = Color(0xFF8AB4FF);
  static const codeTypeDark = Color(0xFFF5C46B);
  static const codeStringDark = Color(0xFF9CD28B);
  static const codeNumberDark = Color(0xFFF29CC3);
  static const codeCommentDark = Color(0xFF94A3B8);
  static const codeAnnotationDark = Color(0xFFC9AEFF);
}

abstract final class Styling {
  static const headlineMediumFontWeight = FontWeight.w700;

  static const cardElevation = 0.0;
  static final cardShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  // Main window frame (see mockups/3-dashboard.html).
  static const topBarHeight = 44.0;
  static const statusBarHeight = 26.0;
  static const controlRadius = 6.0;
  static const searchFieldWidth = 280.0;
  static const searchFieldMinWidth = 160.0;
  static const workspaceSwitcherMaxWidth = 240.0;
  static const selectedTabAlpha = 0.22;

  // Amber background of a line the code viewer reveals (a usage): the most that keeps every code color >= 4.5:1
  // (light 4.51, dark 4.56); a solid amber bar at the line start makes it visible.
  static const revealHighlightBarWidth = 3.0;
  static const revealHighlightLightAlpha = 0.10;
  static const revealHighlightDarkAlpha = 0.12;

  // Hexagon backdrop (seclous.com background, see AppBackdrop). Alpha of a pixel = strength × (1 − luminance − floor):
  // the GIF's grey hexagon shading becomes the theme's tint, its white background transparent.
  static const backdropAsset = 'assets/images/seclous_hexagon_bg.gif';
  static const backdropLightStrength = 1.4;
  static const backdropDarkStrength = 2.0;
  static const backdropLuminanceFloor = 0.02;
  // Softens the GIF's aliased hexagon outlines and palette-stepped shading (both amplified by the strength).
  static const backdropBlurSigma = 2.0;

  static const codeFontFamily = 'monospace';
  static const codeFontFallback = ['Cascadia Mono', 'Consolas', 'DejaVu Sans Mono', 'Liberation Mono'];
}

/// 4-px spacing grid (see docs/ui-guidelines.md).
abstract final class Spacing {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}
