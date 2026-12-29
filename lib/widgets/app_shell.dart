import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:abpos/app_bindings.dart';
import 'package:abpos/data/translations.dart';
import 'package:abpos/routes/app_pages.dart';
import 'package:abpos/services/font_service.dart';
import 'package:abpos/services/language_service.dart';
import 'package:abpos/theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, this.locale = LanguageService.burmese});

  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'AB POS',
      debugShowCheckedModeBanner: false,
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      initialBinding: AppBindings(),
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: LanguageService.english,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: LanguageService.names.keys,
      theme: AppTheme.light(FontService.current.value.family),
    );
  }
}
