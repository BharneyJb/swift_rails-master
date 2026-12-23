import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_palette.dart';

class AppTheme {
  static const headingFont = 'Outfit';
  static const bodyFont = 'Inter';

  /// Outfit has no ₦ or Yoruba letters, so those come from Inter.
  static const headingFallback = [bodyFont];

  static final ThemeData lightTheme =
      _build(AppPalette.light, Brightness.light);
  static final ThemeData darkTheme = _build(AppPalette.dark, Brightness.dark);

  /// Turns the names StorageService saves into a [ThemeMode].
  static ThemeMode modeFrom(String name) => ThemeMode.values
      .firstWhere((m) => m.name == name, orElse: () => ThemeMode.light);

  static TextTheme _text(AppPalette p) {
    TextStyle heading(double size, FontWeight weight) => TextStyle(
          fontFamily: headingFont,
          fontFamilyFallback: headingFallback,
          fontSize: size,
          height: 1.25,
          fontWeight: weight,
          color: p.ink,
        );
    TextStyle body(double size, FontWeight weight, Color color) => TextStyle(
          fontFamily: bodyFont,
          fontSize: size,
          height: 1.45,
          letterSpacing: 0,
          fontWeight: weight,
          color: color,
        );
    return TextTheme(
      displayLarge: heading(34, FontWeight.w700),
      displayMedium: heading(30, FontWeight.w700),
      displaySmall: heading(27, FontWeight.w700),
      headlineLarge: heading(24, FontWeight.w600),
      headlineMedium: heading(22, FontWeight.w600),
      headlineSmall: heading(20, FontWeight.w600),
      titleLarge: heading(18, FontWeight.w600),
      titleMedium: heading(16, FontWeight.w600),
      titleSmall: heading(14, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400, p.ink),
      bodyMedium: body(14, FontWeight.w400, p.ink),
      bodySmall: body(13, FontWeight.w400, p.muted),
      labelLarge: body(14, FontWeight.w600, p.ink),
      labelMedium: body(12, FontWeight.w600, p.muted),
      labelSmall: body(11, FontWeight.w600, p.muted),
    );
  }

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final text = _text(p);
    final isDark = brightness == Brightness.dark;
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const buttonText = TextStyle(
        fontFamily: headingFont,
        fontFamilyFallback: headingFallback,
        fontSize: 16,
        fontWeight: FontWeight.w600);

    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: bodyFont,
      primaryColor: p.brand,
      scaffoldBackgroundColor: p.background,
      extensions: [p],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.brand,
        onPrimary: p.onBrand,
        primaryContainer: p.brandSoft,
        onPrimaryContainer: p.brand,
        secondary: p.accent,
        onSecondary: const Color(0xFF2B1600),
        secondaryContainer: p.brandSoft,
        onSecondaryContainer: p.brand,
        surface: p.surface,
        onSurface: p.ink,
        onSurfaceVariant: p.muted,
        surfaceContainerHighest: p.surfaceAlt,
        surfaceTint: Colors.transparent,
        outline: p.muted,
        outlineVariant: p.line,
        error: p.danger,
        onError: isDark ? const Color(0xFF3B0710) : Colors.white,
      ),
      textTheme: text,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: p.background,
        foregroundColor: p.ink,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: brightness,
        ),
        titleTextStyle: text.headlineSmall,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.brand,
          foregroundColor: p.onBrand,
          disabledBackgroundColor: p.surfaceAlt,
          disabledForegroundColor: p.muted,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.brand,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          side: BorderSide(color: p.line, width: 1.5),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.brand,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: field(p.line),
        enabledBorder: field(p.line),
        focusedBorder: field(p.brand, 2),
        errorBorder: field(p.danger),
        focusedErrorBorder: field(p.danger, 2),
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
        errorMaxLines: 3,
        hintStyle: text.bodyMedium?.copyWith(color: p.muted),
        labelStyle: text.bodyMedium?.copyWith(color: p.muted),
        errorStyle: text.bodySmall?.copyWith(color: p.danger),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.line),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: p.surface,
        indicatorColor: p.brandSoft,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected) ? p.brand : p.muted)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            text.labelMedium!.copyWith(
                color:
                    states.contains(WidgetState.selected) ? p.brand : p.muted)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.brandSoft,
        side: BorderSide(color: p.line),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: text.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? p.brandSoft : p.surface),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? p.brand : p.muted),
          side: WidgetStatePropertyAll(BorderSide(color: p.line)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.line,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.muted),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: p.ink, size: 24),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.brand),
    );
  }
}
