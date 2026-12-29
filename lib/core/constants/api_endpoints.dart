/// Laravel (ydan-biad) API endpoints — verified against the backend
/// repo `alnajashia/ydan-biad` (routes/api.php, main @ 04db890).
/// Paths only, without the base URL (which already ends in `/api`).
abstract final class ApiEndpoints {
  // Public (throttled: register 10/min, login & refresh 5/min)
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/auth/refresh';

  // Password recovery / change (Ahmed, 2026-12-17). Forgot + reset
  // are public (phone is the identity; the reset code arrives by
  // SMS); changing the password (POST /me/password) needs the
  // signed-in session.
  /// Unified reference payload (backend PR #123): status labels,
  /// jobs, permissions, company, terms, FAQ, limits, vehicle
  /// types, templates. Public, ETag/If-None-Match cached.
  static const String reference = '/reference';

  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/me/password';

  // Authenticated (Sanctum)
  static const String logout = '/logout';
  static const String logoutAll = '/logout-all';

  /// Current user as a UserResource (`{"data": {...}}`).
  static const String currentUser = '/user';
  static const String me = '/me';

  // Courier tasks (role:courier) — the courier only ever sees
  // shipments assigned to them; other couriers' tasks answer 404.
  static const String courierTasks = '/courier/tasks';
  static String courierTask(Object id) => '/courier/tasks/$id';
  static String courierPricePreview(Object id) =>
      '/courier/tasks/$id/price-preview';
  static String courierVerifyPickup(Object id) =>
      '/courier/tasks/$id/verify-pickup';
  static String courierStartDelivery(Object id) =>
      '/courier/tasks/$id/start-delivery';

  // Hold / resume (Ahmed, 2026-12-29): the assigned courier puts
  // his own «لم تُنجز» / «قيد الإنجاز» task «معلقة» (optional
  // `hold_reason`) and later resumes it to its previous status.
  // Transfer trips follow the same carrier prefix.
  static String courierHold(Object id) => '/courier/tasks/$id/hold';
  static String courierResume(Object id) => '/courier/tasks/$id/resume';
  static String courierTransferTripHold(Object id) =>
      '/courier/transfer-trips/$id/hold';
  static String courierTransferTripResume(Object id) =>
      '/courier/transfer-trips/$id/resume';

  /// Final delivery confirmation with the recipient's code
  /// (custody verification, role:courier — assigned courier only).
  static String verifyDelivery(Object id) => '/shipments/$id/verify-delivery';

  // Shared notifications (every authenticated active user).
  // NOTE: the shared routes use POST for the read markers.
  static const String notifications = '/notifications';
  static String notificationRead(Object id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';

  // Users — admin only (role:admin), accounts must be active
  static const String users = '/users';
  static String userById(Object id) => '/users/$id';
  static String activateUser(Object id) => '/users/$id/activate';
  static String suspendUser(Object id) => '/users/$id/suspend';

  // Customers (account.active)
  static const String customers = '/customers';
  static String customerById(Object id) => '/customers/$id';
}
