import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/cache_helper.dart';

/// Holds the app's locale (Arabic primary, English secondary),
/// persisted in SharedPreferences under [StorageKeys.localeCode].
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._cache) : super(const Locale('ar'));

  final CacheHelper _cache;

  static const supported = [Locale('ar'), Locale('en')];

  void load() {
    final code = _cache.getString(StorageKeys.localeCode);
    if (code != null && supported.any((l) => l.languageCode == code)) {
      emit(Locale(code));
    }
  }

  Future<void> setLocale(Locale locale) async {
    emit(locale);
    await _cache.setString(StorageKeys.localeCode, locale.languageCode);
  }
}
