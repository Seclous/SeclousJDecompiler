import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';

/// Theme-dependent styles for code, bytecode, hashes and archive paths.
/// Access via `Theme.of(context).extension<CodeTheme>()!`.
@immutable
final class CodeTheme extends ThemeExtension<CodeTheme> {
  final TextStyle textStyle;

  const CodeTheme({required this.textStyle});

  @override
  CodeTheme copyWith({TextStyle? textStyle}) => CodeTheme(textStyle: textStyle ?? this.textStyle);

  @override
  CodeTheme lerp(CodeTheme? other, double t) =>
      other == null ? this : CodeTheme(textStyle: TextStyle.lerp(textStyle, other.textStyle, t)!);
}

final class AppTheme {
  // ----- COLORS -----
  final Brightness _brightness;
  final Color _surface;
  final Color _background;
  final Color _textPrimary;
  final Color _textSecondary;
  final Color _surfaceAlt;
  final Color _border;
  // ----- COLORS -----

  /// Constructor sets values depending on brightness...
  AppTheme._(this._brightness)
    : _surface = _brightness == Brightness.light ? AppColors.lightSurface : AppColors.darkSurface,
      _background = _brightness == Brightness.light ? AppColors.lightBg : AppColors.darkBg,
      _textPrimary = _brightness == Brightness.light ? AppColors.lightTextPrimary : AppColors.darkTextPrimary,
      _textSecondary = _brightness == Brightness.light ? AppColors.lightTextSecondary : AppColors.darkTextSecondary,
      _surfaceAlt = _brightness == Brightness.light ? AppColors.lightSurfaceAlt : AppColors.darkSurfaceAlt,
      _border = _brightness == Brightness.light ? AppColors.lightBorder : AppColors.darkBorder;

  static ThemeData get light => AppTheme._(Brightness.light)._buildTheme();
  static ThemeData get dark => AppTheme._(Brightness.dark)._buildTheme();

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: _brightness,
      scaffoldBackgroundColor: _background,

      colorScheme: _buildColorScheme(),
      textTheme: _buildTextTheme(),
      appBarTheme: _buildAppBarTheme(),
      cardTheme: _buildCardTheme(),
      dividerTheme: DividerThemeData(color: _border, space: 1, thickness: 1),
      extensions: [_buildCodeTheme()],
    );
  }

  ColorScheme _buildColorScheme() {
    return ColorScheme(
      brightness: _brightness,
      primary: AppColors.brand,
      onPrimary: AppColors.onBrand,
      secondary: AppColors.brandAccent,
      onSecondary: AppColors.onBrandAccent,
      error: AppColors.danger,
      onError: AppColors.onDanger,
      surface: _surface,
      onSurface: _textPrimary,
      onSurfaceVariant: _textSecondary,
      outline: _textSecondary,
      outlineVariant: _border,
      surfaceContainerHighest: _surfaceAlt,
    );
  }

  TextTheme _buildTextTheme() {
    return TextTheme(
      headlineMedium: TextStyle(color: _textPrimary, fontWeight: Styling.headlineMediumFontWeight),
      titleMedium: TextStyle(color: _textPrimary),
      bodyLarge: TextStyle(color: _textPrimary),
      bodyMedium: TextStyle(color: _textPrimary),
      bodySmall: TextStyle(color: _textSecondary),
    );
  }

  AppBarTheme _buildAppBarTheme() {
    return AppBarTheme(backgroundColor: _surface, foregroundColor: _textPrimary, elevation: 0, centerTitle: false);
  }

  CardThemeData _buildCardTheme() {
    return CardThemeData(color: _surface, elevation: Styling.cardElevation, shape: Styling.cardShape);
  }

  CodeTheme _buildCodeTheme() {
    return CodeTheme(
      textStyle: TextStyle(
        fontFamily: Styling.codeFontFamily,
        fontFamilyFallback: Styling.codeFontFallback,
        fontSize: 13,
        height: 1.4,
        color: _textPrimary,
      ),
    );
  }
}
