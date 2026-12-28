import 'dart:math';

/// How much of the prices goes back when products of an order are returned.
///
/// A customer gets back what they paid for the products: the prices without the
/// discount of the order. The delivery fee and the tax are not refunded.
class RefundTerms {
  const RefundTerms({required this.paidShare, required this.remaining});

  /// The part of the prices that was paid, from 0 to 1.
  final double paidShare;

  /// What was paid for the products and has not been refunded yet.
  final double remaining;

  /// The part of [price], the full price of everything in one return, that goes
  /// back. It is never more than what [remaining] allows.
  double shareOf(double price) =>
      price <= 0 ? 0 : min(paidShare, remaining / price);
}
