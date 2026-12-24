import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// Shortcuts so feature code reads `context.colors.primary`,
/// `context.textTheme.titleLarge`, `context.isDark` …
extension ContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Pale brand tints that stay readable at night: the light tint in
  /// light mode, a translucent brand wash over the dark surface in
  /// dark mode (a fixed pale box under near-white dark text was the
  /// white-on-white bug of item 32).
  Color get primaryTint => isDark
      ? AppColors.primary.withValues(alpha: 0.18)
      : AppColors.primaryLight;
  Color get secondaryTint => isDark
      ? AppColors.secondary.withValues(alpha: 0.18)
      : AppColors.secondaryLight;

  /// Text/icon colour that reads on [secondaryTint] in both modes.
  Color get onSecondaryTint =>
      isDark ? AppColors.secondary : AppColors.secondaryTextOnLight;
  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(this).colorScheme.error : null,
        ),
      );
  }

  Future<void> showAppDialog(Widget dialog) =>
      showDialog<void>(context: this, builder: (_) => dialog);
}
