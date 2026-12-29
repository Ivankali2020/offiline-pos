import 'package:abpos/theme/app_theme.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The fonts to choose from. Receipts always keep their own.
enum AppFont {
  /// The font of the phone.
  system(null),
  futura('Futura MYA');

  const AppFont(this.family);

  /// As declared in `pubspec.yaml`.
  final String? family;
}

/// The font of the app, remembered for the next start.
abstract final class FontService {
  static const _key = 'font';

  static final current = AppFont.system.obs;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    current.value =
        AppFont.values.asNameMap()[prefs.getString(_key)] ?? AppFont.system;
  }

  static Future<void> change(AppFont font) async {
    current.value = font;
    Get.changeTheme(AppTheme.light(font.family));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, font.name);
  }
}
