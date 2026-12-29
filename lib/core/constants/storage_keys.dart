/// Keys for local storage. Sensitive values (tokens) live in secure
/// storage; everything else lives in SharedPreferences.
abstract final class StorageKeys {
  // Secure storage (flutter_secure_storage)
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';

  // SharedPreferences
  static const String themeMode = 'settings.theme_mode';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingDone = 'app.onboarding_done';
  static const String cachedUser = 'cache.current_user';

  // GET /api/reference cache: payload verbatim + its ETag/version,
  // so status labels work offline and before login.
  static const String referencePayload = 'cache.reference_payload';
  static const String referenceEtag = 'cache.reference_etag';
  static const String referenceVersion = 'cache.reference_version';

  // Courier local task state (no backend field exists for these):
  // favorites, tasks the courier started, tasks they completed,
  // and the last-seen copy of every task (the backend list only
  // returns current tasks, so past tasks survive here).
  static const String courierFavorites = 'courier.favorite_task_ids';
  static const String courierInProgress = 'courier.in_progress_task_ids';
  static const String courierCompleted = 'courier.completed_task_ids';
  static const String courierCachedTasks = 'courier.cached_tasks';
  static const String courierCachedTransferTrips =
      'courier.cached_transfer_trips';
}
