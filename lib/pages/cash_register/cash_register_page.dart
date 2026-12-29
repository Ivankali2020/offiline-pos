import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/controllers/settings_controller.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/pages/cash_register/cash_move_form.dart';
import 'package:abpos/pages/cash_register/close_register_form.dart';
import 'package:abpos/pages/cash_register/closed_register_page.dart';
import 'package:abpos/pages/cash_register/open_register_form.dart';
import 'package:abpos/pages/cash_register/register_movement_list.dart';
import 'package:abpos/pages/cash_register/register_report.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_filters.dart';
import 'package:abpos/widgets/app_guide.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_small_button.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/form/app_choice_cards.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What moved in the open register, or the closed ones when none is open. While
/// one is open, two cards at the top switch between them.
class CashRegisterPage extends StatefulWidget {
  const CashRegisterPage({super.key});

  @override
  State<CashRegisterPage> createState() => _CashRegisterPageState();
}

class _CashRegisterPageState extends State<CashRegisterPage> {
  final _controller = Get.find<CashRegisterController>();
  bool _showsHistory = false;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  Future<void> _open() async {
    await OpenRegisterForm.show(context);
    if (mounted) setState(() => _showsHistory = false);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final register = _controller.open.value;

      return AppPage(
        title: 'cash_register'.tr,
        actions: [
          AppGuideButton(
            title: 'cash_register_guide_title'.tr,
            route: AppRoutes.cashRegisterGuide,
          ),
        ],
        // The guide can turn the feature off. Then only the history is left.
        bottomBar:
            _controller.isLoading.value ||
                !Get.find<SettingsController>().usesCashRegister
            ? null
            : _buildButton(register),
        body: register == null
            ? _buildHistory()
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.lg,
                      AppSpace.lg,
                      AppSpace.lg,
                      0,
                    ),
                    child: AppChoiceCards(
                      options: {
                        false: 'register_current'.tr,
                        true: 'history'.tr,
                      },
                      selected: _showsHistory,
                      onSelected: (value) =>
                          setState(() => _showsHistory = value),
                    ),
                  ),
                  Expanded(
                    child: _showsHistory
                        ? _buildHistory()
                        : _buildMovements(register),
                  ),
                ],
              ),
      );
    });
  }

  Widget _buildButton(CashRegister? register) {
    return register == null
        ? AppBottomActionBar(actionLabel: 'register_open'.tr, onPressed: _open)
        : AppBottomActionBar(
            actionLabel: 'register_close'.tr,
            onPressed: () => CloseRegisterForm.show(context, register),
          );
  }

  /// Without the total, because staff count before they see it.
  Widget _buildMovements(CashRegister register) {
    return RegisterMovementList(
      register: register,
      cards: [RegisterDetails(register)],
      movements: _controller.movements.toList(),
      action: AppSmallButton(
        icon: LucideIcons.arrowDownUp,
        label: 'register_cash_in_out'.tr,
        onPressed: () => CashMoveForm.show(context),
      ),
    );
  }

  Widget _buildHistory() {
    final range = _controller.dateRange.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDateChips(
          range: range,
          onChanged: _controller.showRange,
          hasAll: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.sm,
            AppSpace.lg,
            0,
          ),
        ),
        Expanded(
          child: AppListView(
            items: _controller.closed.toList(),
            isLoading: _controller.isLoading.value,
            onRefresh: _controller.load,
            empty: AppEmptyState(
              icon: LucideIcons.history,
              message: range.isActive
                  ? 'no_results'.tr
                  : 'register_no_history'.tr,
            ),
            itemBuilder: (register) => _ClosedRegisterTile(register),
          ),
        ),
      ],
    );
  }
}

class _ClosedRegisterTile extends StatelessWidget {
  const _ClosedRegisterTile(this.register);

  final CashRegister register;

  @override
  Widget build(BuildContext context) {
    final opened = DateTime.parse(register.openedAt);
    final closed = DateTime.parse(register.closedAt!);
    final result = RegisterResult.of(register.difference);

    return AppListTile(
      title: formatDay(opened),
      detail: [
        '${formatTime(opened)} - ${formatTime(closed)}',
        ?register.closedBy ?? register.openedBy,
      ].join(' · '),
      badge: AppBadge(
        result == RegisterResult.correct
            ? result.label
            : '${result.label} ${formatSigned(register.difference)}',
        color: result.color,
      ),
      onTap: () => Get.to(() => ClosedRegisterPage(register: register)),
    );
  }
}
