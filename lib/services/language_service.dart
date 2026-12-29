import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language of the app, remembered for the next start.
abstract final class LanguageService {
  static const _key = 'language';

  static const burmese = Locale('my', 'MM');
  static const english = Locale('en', 'US');

  /// Each language with its own name.
  static final names = {burmese: 'မြန်မာ', english: 'English'};

  static Future<Locale> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) == english.languageCode ? english : burmese;
  }

  static Future<void> change(Locale locale) async {
    await Get.updateLocale(locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale.languageCode);
  }
}
