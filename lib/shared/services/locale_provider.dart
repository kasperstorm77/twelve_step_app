import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'data_refresh_service.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  LocaleProvider(DataRefreshService dataRefresh) {
    _loadSavedLocale();
    // A restore brings the language of the backup.
    dataRefresh.revision.addListener(() {
      final before = _locale;
      _loadSavedLocale();
      if (_locale != before) notifyListeners();
    });
  }

  Locale get locale => _locale;

  /// Load saved locale from Hive
  void _loadSavedLocale() {
    try {
      if (Hive.isBoxOpen('settings')) {
        final settingsBox = Hive.box('settings');
        final savedLanguageCode = settingsBox.get('language') as String?;
        if (savedLanguageCode != null) {
          _locale = Locale(savedLanguageCode);
        }
      }
    } catch (e) {
      // If loading fails, use default locale
      _locale = const Locale('en');
    }
  }

  /// Change locale and persist to Hive
  Future<void> changeLocale(Locale locale) async {
    if (_locale != locale) {
      _locale = locale;
      notifyListeners();

      // Save to Hive
      try {
        if (Hive.isBoxOpen('settings')) {
          final settingsBox = Hive.box('settings');
          await settingsBox.put('language', locale.languageCode);
        }
      } catch (e) {
        // Persist failed, but locale change still applied in memory
      }
    }
  }
}
