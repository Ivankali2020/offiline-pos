import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF0F766E);
  static const background = Color(0xFFF6F7FB);
  static const surface = Colors.white;
  static const border = Color(0xFFE5E7EB);
  static const text = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);

  // Status only, never decoration.
  static const success = Color(0xFF047857);
  static const warning = Color(0xFFB45309);
  static const danger = Color(0xFFDC2626);
}

abstract final class AppSpace {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;

  /// Between the fields of a form, whose labels sit on the border.
  static const double xl = 24;
}

abstract final class AppRadius {
  static const double card = 12;
}

/// The only text sizes used in the app. Burmese glyphs are tall, so nothing
/// goes below 12.
abstract final class AppText {
  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.text,
  );
  static const strong = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.text,
  );
  static const detail = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.muted,
  );
  static const badge = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
}

extension AppFontStyle on TextStyle {
  /// Adds the chosen font to a style that replaces the one around it, like that
  /// of a button. A normal `Text` gets the font by itself.
  TextStyle withAppFont(BuildContext context) =>
      copyWith(fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily);
}

abstract final class AppTheme {
  static final _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.card),
  );

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// Without a [fontFamily] the app uses the font of the phone.
  static ThemeData light([String? fontFamily]) {
    const minButtonSize = Size(64, 48);
    final title = AppText.title.copyWith(fontFamily: fontFamily);
    final body = AppText.body.copyWith(fontFamily: fontFamily);
    final detail = AppText.detail.copyWith(fontFamily: fontFamily);
    final badge = AppText.badge.copyWith(fontFamily: fontFamily);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineSmall: AppText.title,
        titleLarge: AppText.title,
        titleMedium: AppText.strong,
        titleSmall: AppText.strong,
        bodyLarge: AppText.body,
        bodyMedium: AppText.body,
        bodySmall: AppText.detail,
        labelLarge: AppText.strong,
        labelSmall: AppText.badge,
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: 60,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: title,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => badge.copyWith(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        selectedIconTheme: const IconThemeData(color: AppColors.primary),
        unselectedIconTheme: const IconThemeData(color: AppColors.muted),
        selectedLabelTextStyle: badge.copyWith(color: AppColors.primary),
        unselectedLabelTextStyle: badge.copyWith(color: AppColors.muted),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: _shape,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          minimumSize: minButtonSize,
          shape: _shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.border),
          minimumSize: minButtonSize,
          shape: _shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: 14,
        ),
        labelStyle: body.copyWith(color: AppColors.muted),
        hintStyle: body.copyWith(color: AppColors.muted),
        border: _inputBorder(AppColors.border),
        enabledBorder: _inputBorder(AppColors.border),
        focusedBorder: _inputBorder(AppColors.primary, width: 2),
        errorBorder: _inputBorder(AppColors.danger),
        focusedErrorBorder: _inputBorder(AppColors.danger, width: 2),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: detail.copyWith(color: AppColors.text),
        elevation: 0,
        pressElevation: 0,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: _shape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: _shape,
        titleTextStyle: title,
        contentTextStyle: body,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.surface,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
