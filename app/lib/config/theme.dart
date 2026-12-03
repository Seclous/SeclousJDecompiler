import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';

/// Theme-dependent styles for code, bytecode, hashes and archive paths, plus the syntax colors of the code
/// viewer (F5.1; each ≥ 4.5:1 on the surface). Access via `Theme.of(context).extension<CodeTheme>()!`.
@immutable
final class CodeTheme extends ThemeExtension<CodeTheme> {
  final TextStyle textStyle;
  final Color keyword;

  /// Type names (`type` would override `ThemeExtension.type`).
  final Color typeName;
  final Color string;
  final Color number;
  final Color comment;
  final Color annotation;

  /// Line numbers in the gutter.
  final Color lineNumber;

  /// Background of a line the viewer reveals (fades out); every syntax color stays >= 4.5:1 on it.
  final Color revealHighlight;

  const CodeTheme({
    required this.textStyle,
    required this.keyword,
    required this.typeName,
    required this.string,
    required this.number,
    required this.comment,
    required this.annotation,
    required this.lineNumber,
    required this.revealHighlight,
  });

  @override
  CodeTheme copyWith({
    TextStyle? textStyle,
    Color? keyword,
    Color? typeName,
    Color? string,
    Color? number,
    Color? comment,
    Color? annotation,
    Color? lineNumber,
    Color? revealHighlight,
  }) => CodeTheme(
    textStyle: textStyle ?? this.textStyle,
    keyword: keyword ?? this.keyword,
    typeName: typeName ?? this.typeName,
    string: string ?? this.string,
    number: number ?? this.number,
    comment: comment ?? this.comment,
    annotation: annotation ?? this.annotation,
    lineNumber: lineNumber ?? this.lineNumber,
    revealHighlight: revealHighlight ?? this.revealHighlight,
  );

  @override
  CodeTheme lerp(CodeTheme? other, double t) => other == null
      ? this
      : CodeTheme(
          textStyle: TextStyle.lerp(textStyle, other.textStyle, t)!,
          keyword: Color.lerp(keyword, other.keyword, t)!,
          typeName: Color.lerp(typeName, other.typeName, t)!,
          string: Color.lerp(string, other.string, t)!,
          number: Color.lerp(number, other.number, t)!,
          comment: Color.lerp(comment, other.comment, t)!,
          annotation: Color.lerp(annotation, other.annotation, t)!,
          lineNumber: Color.lerp(lineNumber, other.lineNumber, t)!,
          revealHighlight: Color.lerp(revealHighlight, other.revealHighlight, t)!,
        );
}

/// Semantic status colors (always paired with an icon or text) and the chart mark color.
/// Access via `Theme.of(context).extension<StatusTheme>()!`.
@immutable
final class StatusTheme extends ThemeExtension<StatusTheme> {
  final Color success;
  final Color warning;
  final Color danger;

  /// Fill of single-series chart marks (bars).
  final Color chartBar;

  const StatusTheme({required this.success, required this.warning, required this.danger, required this.chartBar});

  @override
  StatusTheme copyWith({Color? success, Color? warning, Color? danger, Color? chartBar}) => StatusTheme(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    chartBar: chartBar ?? this.chartBar,
  );

  @override
  StatusTheme lerp(StatusTheme? other, double t) => other == null
      ? this
      : StatusTheme(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
          danger: Color.lerp(danger, other.danger, t)!,
          chartBar: Color.lerp(chartBar, other.chartBar, t)!,
        );
}

/// Tint and strength of the hexagon backdrop (`AppBackdrop`): navy shading on the light background,
/// light-slate shading on the dark one. Access via `Theme.of(context).extension<BackdropTheme>()!`.
@immutable
final class BackdropTheme extends ThemeExtension<BackdropTheme> {
  final Color tint;

  /// Multiplier from the image's darkness (1 − luminance) to the tint's alpha; lower = more transparent.
  final double strength;

  const BackdropTheme({required this.tint, required this.strength});

  @override
  BackdropTheme copyWith({Color? tint, double? strength}) =>
      BackdropTheme(tint: tint ?? this.tint, strength: strength ?? this.strength);

  @override
  BackdropTheme lerp(BackdropTheme? other, double t) => other == null
      ? this
      : BackdropTheme(tint: Color.lerp(tint, other.tint, t)!, strength: strength + (other.strength - strength) * t);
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
      extensions: [_buildCodeTheme(), _buildStatusTheme(), _buildBackdropTheme()],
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

  StatusTheme _buildStatusTheme() {
    final light = _brightness == Brightness.light;
    return StatusTheme(
      success: AppColors.success,
      warning: light ? AppColors.warningOnLight : AppColors.warning,
      danger: AppColors.danger,
      chartBar: light ? AppColors.chartBarLight : AppColors.chartBarDark,
    );
  }

  BackdropTheme _buildBackdropTheme() {
    final light = _brightness == Brightness.light;
    return BackdropTheme(
      tint: _textPrimary,
      strength: light ? Styling.backdropLightStrength : Styling.backdropDarkStrength,
    );
  }

  CodeTheme _buildCodeTheme() {
    final light = _brightness == Brightness.light;
    return CodeTheme(
      keyword: light ? AppColors.codeKeywordLight : AppColors.codeKeywordDark,
      typeName: light ? AppColors.codeTypeLight : AppColors.codeTypeDark,
      string: light ? AppColors.codeStringLight : AppColors.codeStringDark,
      number: light ? AppColors.codeNumberLight : AppColors.codeNumberDark,
      comment: light ? AppColors.codeCommentLight : AppColors.codeCommentDark,
      annotation: light ? AppColors.codeAnnotationLight : AppColors.codeAnnotationDark,
      lineNumber: _textSecondary,
      revealHighlight: AppColors.brand.withValues(
        alpha: light ? Styling.revealHighlightLightAlpha : Styling.revealHighlightDarkAlpha,
      ),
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
