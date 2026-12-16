import 'package:material_ui/material_ui.dart';

/// Semantic colors extending Material 3 [ColorScheme] from the Stitch
/// `myOwnScanner Design System`.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
  });

  final Color success;
  final Color onSuccess;

  static const AppSemanticColors standard = AppSemanticColors(
    success: Color(0xFF00867B),
    onSuccess: Color(0xFF070707),
  );

  @override
  AppSemanticColors copyWith({Color? success, Color? onSuccess}) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
    );
  }

  @override
  AppSemanticColors lerp(covariant ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
    );
  }
}

/// Spacing tokens from the Stitch design system.
abstract final class AppSpacing {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;
  static const double section = 32;
  static const double pageMargin = 16;
}

/// Border radius tokens from the Stitch design system.
abstract final class AppRadii {
  static const double sm = 6;
  static const double regular = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double full = 9999;
}

/// Motion durations and curves from the Stitch design system.
abstract final class AppMotion {
  static const Duration stateChange = Duration(milliseconds: 150);
  static const Duration surfaceEnter = Duration(milliseconds: 280);
  static const Duration scanPulse = Duration(milliseconds: 400);
  static const Curve standardCurve = Cubic(0.2, 0.0, 0.0, 1.0);
}

/// Typography font families and custom styles from the Stitch design system.
abstract final class AppTypography {
  static const String displayFamily = 'Jost';
  static const String bodyFamily = 'Radio Canada Big';
  static const String monoFamily = 'Source Code Pro';

  static TextStyle monoMetric(Color color) => TextStyle(
        fontFamily: monoFamily,
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle monoBadge(Color color) => TextStyle(
        fontFamily: monoFamily,
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: color,
      );
}

/// Material 3 Light and Dark themes mapped 1:1 from the Stitch
/// `myOwnScanner Design System`.
abstract final class AppTheme {
  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF00685F),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF008378),
    onPrimaryContainer: Color(0xFFF4FFFC),
    secondary: Color(0xFF3F6560),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFC2EBE3),
    onSecondaryContainer: Color(0xFF456B66),
    tertiary: Color(0xFF924628),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFB05E3D),
    onTertiaryContainer: Color(0xFFFFFBFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFF5FAF8),
    onSurface: Color(0xFF171D1C),
    surfaceDim: Color(0xFFD6DBD9),
    surfaceBright: Color(0xFFF5FAF8),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F5F2),
    surfaceContainer: Color(0xFFEAEFED),
    surfaceContainerHigh: Color(0xFFE4E9E7),
    surfaceContainerHighest: Color(0xFFDEE4E1),
    onSurfaceVariant: Color(0xFF3D4947),
    outline: Color(0xFF6D7A77),
    outlineVariant: Color(0xFFBCC9C6),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2C3130),
    onInverseSurface: Color(0xFFEDF2F0),
    inversePrimary: Color(0xFF6BD8CB),
  );

  static const ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF6BD8CB),
    onPrimary: Color(0xFF003732),
    primaryContainer: Color(0xFF29A195),
    onPrimaryContainer: Color(0xFF00211D),
    secondary: Color(0xFFA6CFC8),
    onSecondary: Color(0xFF0E3632),
    secondaryContainer: Color(0xFF274D48),
    onSecondaryContainer: Color(0xFF95BDB6),
    tertiary: Color(0xFFFFB59A),
    onTertiary: Color(0xFF591C02),
    tertiaryContainer: Color(0xFFD27956),
    onTertiaryContainer: Color(0xFF390E00),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0F1413),
    onSurface: Color(0xFFDEE4E1),
    surfaceDim: Color(0xFF0F1413),
    surfaceBright: Color(0xFF353A39),
    surfaceContainerLowest: Color(0xFF0A0F0E),
    surfaceContainerLow: Color(0xFF171D1C),
    surfaceContainer: Color(0xFF1B2120),
    surfaceContainerHigh: Color(0xFF262B2A),
    surfaceContainerHighest: Color(0xFF303635),
    onSurfaceVariant: Color(0xFFBCC9C6),
    outline: Color(0xFF879391),
    outlineVariant: Color(0xFF3D4947),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFDEE4E1),
    onInverseSurface: Color(0xFF2C3130),
    inversePrimary: Color(0xFF006A61),
  );

  static ThemeData get light => _buildTheme(lightColorScheme);

  static ThemeData get dark => _buildTheme(darkColorScheme);

  static ThemeData _buildTheme(ColorScheme scheme) {
    final textTheme = _buildTextTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[
        AppSemanticColors.standard,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.regular),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutterXl,
            vertical: 14,
          ),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutterXl,
            vertical: 14,
          ),
          side: BorderSide(color: scheme.outlineVariant, width: 1),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutterLg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.regular),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.regular),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.regular),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.regular),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(ColorScheme scheme) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: AppTypography.displayFamily,
        fontSize: 36,
        height: 44 / 36,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      displayMedium: TextStyle(
        fontFamily: AppTypography.displayFamily,
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: AppTypography.displayFamily,
        fontSize: 24,
        height: 32 / 24,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: AppTypography.displayFamily,
        fontSize: 20,
        height: 28 / 20,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 16,
        height: 22 / 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 16,
        height: 22 / 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w400,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
