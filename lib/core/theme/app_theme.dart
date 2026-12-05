import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Single black-and-white theme. Everything visual is derived from here so a
/// screen never picks its own colour.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Cairo';

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.black,
      onPrimary: AppColors.white,
      secondary: AppColors.black,
      onSecondary: AppColors.white,
      // Errors are black too. They are told apart by message text and an icon.
      error: AppColors.black,
      onError: AppColors.white,
      surface: AppColors.white,
      onSurface: AppColors.black,
      outline: AppColors.gray300,
      outlineVariant: AppColors.gray300,
      surfaceContainerHighest: AppColors.gray100,
      surfaceContainerHigh: AppColors.gray100,
      surfaceContainer: AppColors.gray100,
      surfaceContainerLow: AppColors.white,
      surfaceContainerLowest: AppColors.white,
      onSurfaceVariant: AppColors.gray700,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.white,
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.gray100,
      dividerColor: AppColors.gray300,
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c, width: w),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.black,
        displayColor: AppColors.black,
        fontFamily: fontFamily,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.black,
        ),
        shape: Border(bottom: BorderSide(color: AppColors.gray300)),
      ),
      iconTheme: const IconThemeData(color: AppColors.black),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.black,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.gray100,
          disabledForegroundColor: AppColors.gray500,
          padding: buttonPadding,
          shape: shape,
          textStyle: buttonText,
          minimumSize: const Size(0, 52),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.black,
          disabledForegroundColor: AppColors.gray500,
          side: const BorderSide(color: AppColors.black, width: 1.2),
          padding: buttonPadding,
          shape: shape,
          textStyle: buttonText,
          minimumSize: const Size(0, 52),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.black,
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border(AppColors.gray300),
        enabledBorder: border(AppColors.gray300),
        focusedBorder: border(AppColors.black, 1.8),
        errorBorder: border(AppColors.black),
        focusedErrorBorder: border(AppColors.black, 1.8),
        labelStyle: const TextStyle(color: AppColors.gray700),
        hintStyle: const TextStyle(color: AppColors.gray500),
        errorStyle: const TextStyle(
          color: AppColors.black,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.black,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.white : AppColors.black,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: AppColors.black,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.black,
        side: const BorderSide(color: AppColors.black),
        showCheckmark: false,
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.black,
          fontSize: 14,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.gray300,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.black),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.black,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.white,
          fontSize: 15,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.black),
    );
  }
}
