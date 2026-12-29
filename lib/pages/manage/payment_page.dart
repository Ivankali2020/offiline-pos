import 'package:abpos/controllers/payment_controller.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/models/payment_account.dart';
import 'package:abpos/pages/manage/payment_form.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_list_tile.dart';
import 'package:abpos/widgets/app_list_view.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_delete.dart';
import 'package:abpos/widgets/form/add_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The ways customers can pay, each with the accounts that receive the money.
class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PaymentController>();

    return AppPage(
      title: 'payments'.tr,
      search: AppSearch(
        hint: 'search_payments'.tr,
        onChanged: (value) => controller.searchQuery.value = value,
      ),
      onAdd: () => PaymentForm.show(context),
      body: Obx(
        () => AppListView(
          items: controller.filteredPayments.toList(),
          isLoading: controller.isLoading.value,
          skeletonCard: const SkeletonRecord(),
          onRefresh: controller.loadData,
          empty: AppEmptyState(
            icon: LucideIcons.wallet,
            message: controller.payments.isEmpty
                ? 'no_payment_methods'.tr
                : 'no_matching_payments'.tr,
          ),
          itemBuilder: (payment) => payment.isCash
              ? AppListTile(
                  title: payment.label,
                  detail: 'cash_in_drawer'.tr,
                  badge: const Icon(
                    LucideIcons.lock,
                    size: 18,
                    color: AppColors.muted,
                  ),
                )
              : _PaymentCard(
                  payment: payment,
                  accounts: controller.accountsForPayment(payment.id),
                ),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment, required this.accounts});

  final Payment payment;
  final List<PaymentAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PaymentController>();
    final note = payment.note?.trim() ?? '';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.md,
        4,
        AppSpace.md,
      ),
      onTap: () => PaymentForm.show(context, payment: payment),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.sm,
                  children: [
                    Text(payment.label, style: AppText.strong),
                    if (note.isNotEmpty) Text(note, style: AppText.detail),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              payment.isPublished
                  ? AppBadge('published'.tr, color: AppColors.success)
                  : AppBadge('hidden'.tr, color: AppColors.muted),
              AppMenuButton(
                items: [
                  AppMenuItem.edit(
                    () => PaymentForm.show(context, payment: payment),
                  ),
                  AppMenuItem.delete(
                    () => confirmDelete(
                      context,
                      title: 'delete_payment'.tr,
                      name: payment.label,
                      onConfirm: () => controller.deletePayment(payment.id!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(right: AppSpace.md),
            child: Divider(height: AppSpace.lg * 2),
          ),
          for (final account in accounts) _buildAccount(context, account),
          AddButton(
            label: 'add_account'.tr,
            onPressed: () => PaymentAccountForm.show(context, payment: payment),
          ),
        ],
      ),
    );
  }

  Widget _buildAccount(BuildContext context, PaymentAccount account) {
    void edit() =>
        PaymentAccountForm.show(context, payment: payment, account: account);

    return InkWell(
      onTap: edit,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(account.name, style: AppText.body),
                  Text(account.number, style: AppText.detail),
                ],
              ),
            ),
          ),
          AppMenuButton(
            items: [
              AppMenuItem.edit(edit),
              AppMenuItem.delete(
                () => confirmDelete(
                  context,
                  title: 'delete_account'.tr,
                  name: '${account.name} · ${account.number}',
                  onConfirm: () =>
                      Get.find<PaymentController>().deleteAccount(account.id!),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
