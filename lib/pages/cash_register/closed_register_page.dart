import 'package:abpos/controllers/cash_register_controller.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/pages/cash_register/register_movement_list.dart';
import 'package:abpos/pages/cash_register/register_report.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The report of a closed register, and what moved in it.
class ClosedRegisterPage extends StatefulWidget {
  const ClosedRegisterPage({super.key, required this.register});

  final CashRegister register;

  @override
  State<ClosedRegisterPage> createState() => _ClosedRegisterPageState();
}

class _ClosedRegisterPageState extends State<ClosedRegisterPage> {
  final _controller = Get.find<CashRegisterController>();
  late final _data = (
    _controller.findTotals(widget.register),
    _controller.findMovements(widget.register),
  ).wait;

  @override
  Widget build(BuildContext context) {
    final register = widget.register;

    return AppPage(
      title: formatDate(DateTime.parse(register.openedAt)),
      body: FutureBuilder(
        future: _data,
        builder: (context, snapshot) {
          final (totals, movements) = snapshot.data ?? (null, null);

          return RegisterMovementList(
            register: register,
            cards: [
              AppCard(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: RegisterReport(
                  register: register,
                  totals: totals ?? const [],
                  expected: register.expectedAmount ?? 0,
                  counted: register.countedAmount ?? 0,
                ),
              ),
              RegisterDetails(register),
            ],
            movements: movements,
          );
        },
      ),
    );
  }
}
