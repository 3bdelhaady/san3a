import 'package:material_ui/material_ui.dart';

/// The whole palette of the app. Only black, white and neutral grays.
/// No accent colour exists on purpose: state is shown with text and shape.
class AppColors {
  AppColors._();

  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  /// Secondary text.
  static const Color gray700 = Color(0xFF4D4D4D);

  /// Hints and disabled text.
  static const Color gray500 = Color(0xFF8A8A8A);

  /// Borders and dividers.
  static const Color gray300 = Color(0xFFD4D4D4);

  /// Subtle surfaces (received chat bubbles, notes, photo placeholders).
  static const Color gray100 = Color(0xFFF2F2F2);
}
