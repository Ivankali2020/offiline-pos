/// The paper of the receipt printer. Both sizes have 8 dots per millimetre,
/// and the printer leaves a margin on both sides.
enum ReceiptPaper {
  mm58(width: 58, dots: 384, textScale: 0.8),
  mm80(width: 80, dots: 576, textScale: 1);

  const ReceiptPaper({
    required this.width,
    required this.dots,
    required this.textScale,
  });

  /// In millimetres, which is also how it is stored.
  final int width;

  /// How many dots the printer puts on one line.
  final double dots;

  /// Smaller text fits as many letters on a line of the small paper as usual.
  final double textScale;

  static ReceiptPaper ofWidth(int? width) => width == mm58.width ? mm58 : mm80;
}
