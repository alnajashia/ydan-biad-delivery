import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The ONE header row every courier screen uses (Ahmed,
/// 2026-12-31): back button at the start edge (right in Arabic
/// RTL) and the title geometrically centred — nothing at the
/// far-left edge, no decorative icon and no header actions.
/// Functional actions live in the screen body (or the bottom
/// navigation), never in this row. Flat, no shadow, no
/// explanatory text.
class AppScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppScreenHeader({
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
    this.backgroundColor,
  });

  final String title;

  /// Pushed screens show the back button; shell tabs do not.
  final bool showBack;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;

  /// Overrides the app-bar background (DeliveryScaffold passes
  /// its themed surface so header and body stay one surface).
  final Color? backgroundColor;

  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color:
          backgroundColor ??
          theme.appBarTheme.backgroundColor ??
          theme.scaffoldBackgroundColor,
      elevation: 0,
      shadowColor: AppColors.transparent,
      surfaceTintColor: AppColors.transparent,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 64),
                child: Text(
                  title,
                  key: const ValueKey('app-screen-header-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      theme.appBarTheme.titleTextStyle ??
                      theme.textTheme.headlineSmall,
                ),
              ),
              if (showBack)
                PositionedDirectional(
                  start: AppSpacing.sm,
                  child: IconButton(
                    key: const ValueKey('app-screen-header-back'),
                    tooltip: 'رجوع',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
