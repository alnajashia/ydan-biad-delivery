import 'package:flutter/widgets.dart';

/// Lets a finished pickup/delivery flow send the courier back to
/// the home tab (refreshed) instead of leaving him inside the flow
/// or on the tasks list he came from.
///
/// A registry rather than an [InheritedWidget]: the shell lives in
/// the first route, while the flow screens are pushed routes above
/// it, so they are not descendants of the shell and an inherited
/// lookup from them would find nothing. There is exactly one shell
/// in the app; it registers its go-home callback while mounted.
abstract final class CourierShellScope {
  static VoidCallback? _goHome;

  static void register(VoidCallback goHome) => _goHome = goHome;

  static void unregister(VoidCallback goHome) {
    if (_goHome == goHome) _goHome = null;
  }

  /// Switches the shell to the refreshed home tab. Returns false
  /// when no shell is mounted (tests, signed-out flows).
  static bool goHome() {
    final goHome = _goHome;
    if (goHome == null) return false;
    goHome();
    return true;
  }
}
