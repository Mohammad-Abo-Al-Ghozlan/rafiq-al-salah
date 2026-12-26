import 'package:material_ui/material_ui.dart';

/// Colour tokens from the design system. Every text colour passes 4.5:1 on
/// all three backgrounds of its theme.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.raised,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.danger,
  });

  static const AppColors night = AppColors(
    background: Color(0xFF0E1512),
    surface: Color(0xFF17211D),
    raised: Color(0xFF1F2C27),
    text: Color(0xFFF2ECDF),
    muted: Color(0xFFA9B3AC),
    primary: Color(0xFF7FC4A8),
    onPrimary: Color(0xFF0E1512),
    accent: Color(0xFFE0B866),
    danger: Color(0xFFF08A7A),
  );

  static const AppColors dawn = AppColors(
    background: Color(0xFFF7F2E8),
    surface: Color(0xFFFFFDF8),
    raised: Color(0xFFEFE8DA),
    text: Color(0xFF1F2A24),
    muted: Color(0xFF56605A),
    primary: Color(0xFF1F5C4A),
    onPrimary: Color(0xFFFFFDF8),
    accent: Color(0xFF825812),
    danger: Color(0xFF9C3426),
  );

  final Color background;
  final Color surface;
  final Color raised;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color danger;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      raised: mix(raised, other.raised),
      text: mix(text, other.text),
      muted: mix(muted, other.muted),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      accent: mix(accent, other.accent),
      danger: mix(danger, other.danger),
    );
  }
}

abstract final class Space {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadius {
  static const BorderRadius control = BorderRadius.all(Radius.circular(12));
  static const BorderRadius card = BorderRadius.all(Radius.circular(20));
}

abstract final class Motion {
  static const Duration state = Duration(milliseconds: 200);
  static const Curve curve = Cubic(0.32, 0.72, 0, 1);

  /// Zero when the user asked the system to reduce motion.
  static Duration of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : state;
}

extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

abstract final class AppTheme {
  static const String duaFont = 'Amiri';

  static final ThemeData night = _build(AppColors.night, Brightness.dark);
  static final ThemeData dawn = _build(AppColors.dawn, Brightness.light);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.accent,
      onSecondary: c.background,
      error: c.danger,
      onError: c.background,
      surface: c.background,
      onSurface: c.text,
      onSurfaceVariant: c.muted,
      outline: c.muted,
      surfaceContainerHighest: c.raised,
    );
    TextStyle style(double size, FontWeight weight, {Color? color}) =>
        TextStyle(
          fontFamily: 'PlexArabic',
          fontSize: size,
          fontWeight: weight,
          height: 1.4,
          color: color ?? c.text,
        );
    final text = TextTheme(
      displayMedium: style(56, FontWeight.w300),
      headlineMedium: style(28, FontWeight.w600),
      titleLarge: style(22, FontWeight.w600),
      titleMedium: style(17, FontWeight.w600),
      bodyLarge: style(16, FontWeight.w400),
      bodyMedium: style(15, FontWeight.w400),
      bodySmall: style(13, FontWeight.w400, color: c.muted),
      labelLarge: style(16, FontWeight.w600),
      labelSmall: style(12, FontWeight.w400, color: c.muted),
    );
    const buttonSize = Size(64, 52);
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'PlexArabic',
      scaffoldBackgroundColor: c.background,
      textTheme: text,
      extensions: [c],
      appBarTheme: AppBarThemeData(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.raised,
        elevation: 0,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? c.primary : c.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return style(
            12,
            selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? c.primary : c.muted,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: c.primary,
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surface,
        hintStyle: style(16, FontWeight.w400, color: c.muted),
        errorStyle: style(13, FontWeight.w400, color: c.danger),
        errorMaxLines: 2,
        contentPadding: const EdgeInsets.all(Space.l),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.raised,
        contentTextStyle: text.bodyMedium,
        actionTextColor: c.primary,
      ),
    );
  }
}
