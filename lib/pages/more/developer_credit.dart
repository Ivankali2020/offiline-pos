import 'package:abpos/widgets/app_link_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

/// Who made the app, with a website, a phone number and a
/// Telegram account to tap.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key});

  static const _name = 'Ivan Phyo';
  static const _phone = '09453183072';
  static const _telegram = 'aphroditejr';
  static final _website = Uri.parse('https://ivankali2020.github.io/porfolio/');

  @override
  Widget build(BuildContext context) {
    return AppLinkGroup(
      title: 'developed_by'.tr,
      links: [
        AppLink(
          label: _name,
          detail: 'view_website'.tr,
          icon: LucideIcons.globe,
          onTap: () => _open(_website),
        ),
        AppLink(
          label: _phone,
          detail: 'tap_to_call'.tr,
          icon: LucideIcons.phone,
          onTap: () => _open(Uri(scheme: 'tel', path: _phone)),
        ),
        AppLink(
          label: '@$_telegram',
          detail: 'open_telegram'.tr,
          icon: LucideIcons.send,
          onTap: () => _open(Uri.https('t.me', _telegram)),
        ),
      ],
    );
  }

  /// Opens the browser, the phone app or Telegram.
  static Future<void> _open(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('Opening $uri failed: $error');
    }
    if (!opened) Get.snackbar('error'.tr, 'open_link_failed'.tr);
  }
}
