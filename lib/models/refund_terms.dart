import 'dart:math';

/// How much of the prices goes back when products of an order are returned.
///
/// A customer gets back what they paid for the products: the prices without the
/// discount of the order. The delivery fee and the tax are not refunded.
class RefundTerms {
  const RefundTerms({required this.paidShare, required this.remaining});

  /// [totalPrice] is what the order has left after [refunded] was taken off.
  factory RefundTerms.of({
    required double subTotal,
    required double deliveryFees,
    required double taxPrice,
    required double totalPrice,
    required double refunded,
  }) {
    final remaining = totalPrice - deliveryFees - taxPrice;
    return RefundTerms(
      paidShare: subTotal <= 0
          ? 1
          : ((remaining + refunded) / subTotal).clamp(0.0, 1.0),
      remaining: max(0, remaining),
    );
  }

  /// The part of the prices that was paid, from 0 to 1.
  final double paidShare;

  /// What was paid for the products and has not been refunded yet.
  final double remaining;

  /// The part of [price], the full price of everything in one return, that goes
  /// back. It is never more than what [remaining] allows.
  double shareOf(double price) =>
      price <= 0 ? 0 : min(paidShare, remaining / price);
}
