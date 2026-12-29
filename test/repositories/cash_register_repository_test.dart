import 'package:abpos/data/local/db_provider.dart';
import 'package:abpos/data/repositories/cash_register_repository.dart';
import 'package:abpos/data/repositories/expense_repository.dart';
import 'package:abpos/data/repositories/order_repository.dart';
import 'package:abpos/data/repositories/order_return_repository.dart';
import 'package:abpos/data/repositories/payment_repository.dart';
import 'package:abpos/data/repositories/purchase_repository.dart';
import 'package:abpos/models/cash_register.dart';
import 'package:abpos/models/expense.dart';
import 'package:abpos/models/order_return.dart';
import 'package:abpos/models/order_return_product.dart';
import 'package:abpos/models/payment.dart';
import 'package:abpos/models/purchase.dart';
import 'package:abpos/models/purchase_payment.dart';
import 'package:abpos/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../shop_test_database.dart';

void main() {
  late Database db;
  late int product;
  final registers = CashRegisterRepository();
  final now = DateTime.now();
  final yesterday = DateTime(now.year, now.month, now.day - 1, 12);

  setUp(() async {
    db = await openShopTestDatabase();
    product = await addBiogesic(stock: 1000);
    await db.insert('expanse_categories', {'name': 'Transport'});
  });
  tearDown(() => DBProvider.instance.close());

  Future<double> expected([CashRegister? register]) async {
    final shown = register ?? (await registers.findOpen())!;
    return CashRegisterRepository.expectedCash(
      shown,
      await registers.findTotals(shown.id),
    );
  }

  Future<int> sale(double price, {int paymentId = cash, DateTime? date}) =>
      sell(
        [cartLine(product, price: price)],
        paymentId: paymentId,
        date: date,
      );

  Future<int> refund(int orderId, {int? paymentId}) async {
    final lines = await OrderRepository().findProductsByOrderId(orderId);
    final result = await OrderReturnRepository().createOrderReturn(
      OrderReturn(
        invoiceNumber: 'RET-$orderId',
        orderId: orderId,
        sellerId: 1,
        paymentId: paymentId,
      ),
      [
        OrderReturnProduct(
          orderReturnId: 0,
          orderProductId: lines.single.id!,
          quantity: 1,
          isRestocked: true,
        ),
      ],
    );
    return result.id!;
  }

  Expense expense(
    double amount, {
    int? id,
    String method = 'Cash',
    DateTime? date,
  }) => Expense(
    id: id,
    categoryId: 1,
    amount: amount,
    paymentMethod: method,
    transactionType: 'expense',
    createdAt: (date ?? now).toIso8601String(),
  );

  Future<int> purchase(double paid, {int paymentId = cash}) =>
      PurchaseRepository().savePurchaseWithProducts(
        Purchase(
          invoiceNumber: 'PUR-${DateTime.now().microsecondsSinceEpoch}',
          sellerId: 1,
          totalAmount: 50000,
          paidAmount: paid,
          dueAmount: 50000 - paid,
          status: 'pending',
          paymentId: paymentId,
          createdAt: now.toIso8601String(),
        ),
        const [],
      );

  test('the day of the plan', () async {
    await registers.open(amount: 10000, name: 'Su');
    final refunded = await sale(1300);
    await sale(83700);
    await sale(40000, paymentId: kbzPay);
    await ExpenseRepository().insert(expense(5000));
    await refund(refunded);
    final supplier = await purchase(15000);
    await PurchaseRepository().addPayment(
      PurchasePayment(
        purchaseId: supplier,
        amount: 5000,
        paymentId: cash,
        createdAt: now.toIso8601String(),
      ),
    );
    expect(await expected(), 68700);

    final open = (await registers.findOpen())!;
    final closed = await registers.close(
      open,
      counted: 68500,
      kept: 10000,
      note: 'Short',
    );
    expect(closed.isOpen, isFalse);
    expect(closed.difference, -200);
    expect(await registers.findOpen(), isNull);
    expect(await registers.findKeptAmount(), 10000);

    final totals = {
      for (final total in await registers.findTotals(open.id))
        '${total.type.value} ${total.paymentId}': total.amount,
    };
    expect(totals, {
      'sale 1': 85000,
      'sale 2': 40000,
      'expense 1': -5000,
      'refund 1': -1300,
      'purchase 1': -20000,
    });
    final movements = await registers.findMovements(open.id);
    expect(movements, hasLength(7));
    expect(movements.first.invoiceNumber, startsWith('PUR-'));
    expect(movements.last.invoiceNumber, startsWith('INV-'));
  });

  test('the open register follows changes, a closed one does not', () async {
    await registers.open(amount: 0);
    final order = await sale(1000);
    final first = await ExpenseRepository().insert(expense(100));
    final second = await ExpenseRepository().insert(expense(200));
    final returned = await refund(order);
    final supplier = await purchase(0);
    await PurchaseRepository().addPayment(
      PurchasePayment(purchaseId: supplier, amount: 300, paymentId: cash),
    );
    expect(await expected(), -600);

    await ExpenseRepository().update(expense(150, id: first));
    expect(await expected(), -650);
    await ExpenseRepository().update(expense(150, id: first, method: 'KBZPay'));
    expect(await expected(), -500);
    await ExpenseRepository().delete(second);
    expect(await expected(), -300);
    await OrderReturnRepository().deleteOrderReturn(returned);
    expect(await expected(), 700);
    final payment = (await PurchaseRepository().findPayments(supplier)).single;
    expect(payment.paymentId, cash);
    await PurchaseRepository().deletePayment(payment);
    expect(await expected(), 1000);

    final third = await ExpenseRepository().insert(expense(400));
    final closed = await registers.close(
      (await registers.findOpen())!,
      counted: 600,
      kept: 600,
    );
    await registers.open(amount: 600);
    await ExpenseRepository().update(expense(50, id: third));
    await ExpenseRepository().delete(third);
    expect(await expected(closed), 600);
    expect(await expected(), 600);

    // A refund of an older sale counts today.
    await refund(order, paymentId: cash);
    expect(await expected(closed), 600);
    expect(await expected(), -400);
  });

  test('does not count what an earlier opening count already had', () async {
    final before = await ExpenseRepository().insert(expense(100));
    await sale(1000);
    await registers.open(amount: 5000);
    expect(await expected(), 5000);

    await ExpenseRepository().insert(expense(200, date: yesterday));
    await sale(1000, date: yesterday);
    expect(await expected(), 5000);
    // Changing the description does not make it count.
    await ExpenseRepository().update(expense(100, id: before));
    expect(await expected(), 5000);

    // One that only had the wrong date does count.
    final old = await ExpenseRepository().insert(expense(300, date: yesterday));
    await ExpenseRepository().update(expense(300, id: old));
    expect(await expected(), 4700);
  });

  test('cash in and out', () async {
    await registers.open(amount: 1000);
    await registers.addCashMove(amount: 500, note: 'Small change');
    await registers.addCashMove(amount: -1200, note: 'Bank');
    expect(await expected(), 300);
    final movements = await registers.findMovements(1);
    expect(movements.map((move) => (move.type.value, move.note)), [
      ('cash_out', 'Bank'),
      ('cash_in', 'Small change'),
    ]);
  });

  test('a refund goes back like the sale was paid, or as chosen', () async {
    final order = await sale(1000, paymentId: kbzPay);
    await registers.open(amount: 0);
    final first = await refund(order);
    expect(
      (await OrderReturnRepository().getOrderReturn(first))!.paymentId,
      kbzPay,
    );
    expect(await expected(), 0);
    await refund(await sale(1000, paymentId: kbzPay), paymentId: cash);
    expect(await expected(), -1000);
  });

  test(
    'only one open register, and it must be closed to turn it off',
    () async {
      await registers.setEnabled(true);
      await registers.open(amount: 0);
      await expectLater(
        registers.open(amount: 0),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        registers.setEnabled(false),
        throwsA(isA<RegisterOpenException>()),
      );
      final open = (await registers.findOpen())!;
      await registers.close(open, counted: 0, kept: 0);
      await expectLater(
        registers.close(open, counted: 0, kept: 0),
        throwsStateError,
      );
      await registers.setEnabled(false);
      expect((await db.query('settings')).single['cash_register_enabled'], 0);
    },
  );

  test('closed registers by the day they were opened', () async {
    for (final day in [yesterday, now]) {
      await registers.open(amount: 0, now: day);
      await registers.close(
        (await registers.findOpen())!,
        counted: 0,
        kept: 0,
        now: day,
      );
    }
    expect(await registers.findClosed(DateRange.all), hasLength(2));
    final today = await registers.findClosed(
      DateRange.of(DateRangePreset.today),
    );
    expect(today.single.id, 2);
  });

  test('the cash method cannot be changed or deleted', () async {
    final payments = PaymentRepository();
    await payments.updatePayment(
      Payment(id: cash, name: 'Other', isPublished: false),
    );
    await payments.deletePayment(cash);
    final stored = (await payments.findPayments()).firstWhere((p) => p.isCash);
    expect((stored.id, stored.name, stored.isPublished), (cash, 'Cash', true));
    await expectLater(
      payments.insertPayment(
        Payment(name: 'Cash 2', isPublished: true, isCash: true),
      ),
      throwsA(isA<DatabaseException>()),
    );
  });
}
