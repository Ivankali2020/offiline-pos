import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/data/repositories/order_filter.dart' show dayOf;
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/pages/cash_register/close_register_form.dart';
import 'package:abpos/pages/cash_register/open_register_form.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// In the place of the Sell page while the cash register is closed.
class RegisterClosedView extends StatelessWidget {
  const RegisterClosedView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: LucideIcons.lock,
      message: 'register_is_closed'.tr,
      actionLabel: 'register_open'.tr,
      onAction: () => OpenRegisterForm.show(context),
    );
  }
}

/// Reminds to close a register that is still open from an earlier day. Takes no
/// space otherwise.
class RegisterOpenSinceBar extends StatefulWidget {
  const RegisterOpenSinceBar({super.key});

  static bool isFromEarlierDay(CashRegister register, DateTime now) =>
      dayOf(register.openedAt).compareTo(formatDateInput(now)) < 0;

  @override
  State<RegisterOpenSinceBar> createState() => _RegisterOpenSinceBarState();
}

class _RegisterOpenSinceBarState extends State<RegisterOpenSinceBar> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app often stays open during the night, so look at the date again.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final register = Get.find<CashRegisterController>().open.value;
      if (register == null ||
          !RegisterOpenSinceBar.isFromEarlierDay(register, DateTime.now())) {
        return const SizedBox.shrink();
      }

      final time = DateTime.parse(register.openedAt);
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.only(left: AppSpace.lg, right: 4),
        child: Row(
          children: [
            const Icon(LucideIcons.clock, size: 18, color: AppColors.warning),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                'register_open_since'.trParams({
                  'time': DateFormat('dd MMM, hh:mm a').format(time),
                }),
                style: AppText.detail.copyWith(color: AppColors.warning),
              ),
            ),
            TextButton(
              onPressed: () => CloseRegisterForm.show(context, register),
              child: Text('register_close_button'.tr),
            ),
          ],
        ),
      );
    });
  }
}
