import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/register_movement.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_details.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// `+85,000 Ks` for what came in and `-5,000 Ks` for what went out.
String formatSigned(double amount) =>
    '${amount > 0 ? '+' : ''}${formatMoney(amount)}';

/// What a count says about the drawer.
enum RegisterResult {
  correct(AppColors.success),
  short(AppColors.danger),
  over(AppColors.warning);

  const RegisterResult(this.color);

  final Color color;

  String get label => 'register_$name'.tr;

  /// Amounts are shown without decimals, so less than that is no difference.
  static RegisterResult of(double difference) => switch (difference.round()) {
    0 => correct,
    < 0 => short,
    _ => over,
  };
}

/// The rows for the cash that moved, in this order.
const _cashRows = {
  RegisterMovementType.sale: 'register_cash_sales',
  RegisterMovementType.cashIn: 'register_cash_in',
  RegisterMovementType.cashOut: 'register_cash_out',
  RegisterMovementType.expense: 'register_cash_expenses',
  RegisterMovementType.refund: 'register_cash_refunds',
  RegisterMovementType.purchase: 'register_to_suppliers',
};

/// How much should be in the drawer and how much was counted. The other payment
/// methods follow apart, because their money is not in the drawer.
class RegisterReport extends StatelessWidget {
  const RegisterReport({
    super.key,
    required this.register,
    required this.totals,
    required this.expected,
    required this.counted,
  });

  final CashRegister register;
  final List<RegisterTotal> totals;
  final double expected;
  final double counted;

  @override
  Widget build(BuildContext context) {
    final payments = Get.find<PaymentController>();
    final cash = <RegisterMovementType, double>{};
    final others = <String, double>{};
    for (final total in totals) {
      if (total.isCash) {
        cash[total.type] = total.amount;
      } else {
        others.update(
          payments.paymentName(total.paymentId),
          (sum) => sum + total.amount,
          ifAbsent: () => total.amount,
        );
      }
    }
    others.removeWhere((_, amount) => amount.round() == 0);
    final difference = counted - expected;
    final result = RegisterResult.of(difference);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        if (register.openingAmount != 0)
          _AmountRow(
            'register_opening_cash'.tr,
            formatMoney(register.openingAmount),
          ),
        for (final MapEntry(key: type, value: label) in _cashRows.entries)
          if (cash[type] case final amount? when amount != 0)
            _AmountRow(label.tr, formatSigned(amount)),
        const Divider(),
        _AmountRow('register_expected'.tr, formatMoney(expected)),
        _AmountRow('register_counted'.tr, formatMoney(counted)),
        _AmountRow(
          result.label,
          formatSigned(difference.roundToDouble()),
          color: result.color,
        ),
        if (others.isNotEmpty) ...[
          const Divider(),
          Text('register_not_in_drawer'.tr, style: AppText.strong),
          for (final MapEntry(key: name, value: amount) in others.entries)
            _AmountRow(name, formatMoney(amount)),
        ],
      ],
    );
  }
}

/// A label and an amount. With a [color] the row stands out.
class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount, {this.color});

  final String label;
  final String amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = color == null
        ? AppText.body
        : AppText.strong.copyWith(color: color);

    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: AppSpace.md),
        Text(amount, style: style),
      ],
    );
  }
}

/// When a register was opened and closed, and by whom. The opening cash of a
/// closed one is in its [RegisterReport].
class RegisterDetails extends StatelessWidget {
  const RegisterDetails(this.register, {super.key});

  final CashRegister register;

  @override
  Widget build(BuildContext context) {
    final CashRegister(:closedAt, :keptAmount) = register;

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: AppDetails({
        'register_opened_at'.tr: _describe(
          register.openedAt,
          register.openedBy,
        ),
        if (closedAt == null)
          'register_opening_cash'.tr: formatMoney(register.openingAmount)
        else
          'register_closed_at'.tr: _describe(closedAt, register.closedBy),
        if (keptAmount != null) 'register_kept'.tr: formatMoney(keptAmount),
        'note'.tr: register.note,
      }),
    );
  }

  /// `28 Dec 2026, 08:30 AM` and the name on the next line.
  static String _describe(String at, String? name) =>
      [formatDateTime(at), ?name].join('\n');
}
