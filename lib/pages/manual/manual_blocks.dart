import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/manual_markdown.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Burmese letters are tall, and a guide is read line by line.
final _textStyle = AppText.body.copyWith(height: 1.7);

/// Smaller, so that all columns fit on a phone.
final _cellStyle = _textStyle.copyWith(fontSize: AppText.detail.fontSize);

/// The content of one section of the user guide.
class ManualBlocks extends StatelessWidget {
  const ManualBlocks({super.key, required this.blocks, required this.onLink});

  final List<ManualBlock> blocks;
  final ValueChanged<String> onLink;

  /// The number of a step, or the sign of a note.
  static final _mark = RegExp(r'^([၀-၉]+။|💡|⚠️) *');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        for (final block in blocks)
          switch (block) {
            ManualHeading(:final text) => Text(text, style: AppText.strong),
            ManualText(:final lines) => _buildLines([
              for (final line in lines) _buildLine(line),
            ]),
            ManualBullets(:final items) => _buildLines([
              for (final item in items) _buildMarked('•', item),
            ]),
            ManualTable(:final rows) => _buildTable(rows),
            ManualImages(:final images) => _buildImages(images),
          },
      ],
    );
  }

  Widget _buildLines(List<Widget> lines) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: lines,
  );

  Widget _buildLine(String line) {
    final mark = _mark.firstMatch(line);
    return mark == null
        ? _buildText(line)
        : _buildMarked(mark[1]!, line.substring(mark.end));
  }

  /// Keeps the next lines of a step under its text and not under its number.
  Widget _buildMarked(String mark, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 28),
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: Text(
              mark,
              style: _textStyle.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(child: _buildText(text)),
      ],
    );
  }

  Widget _buildText(String line, {TextStyle? style}) =>
      _ManualLine(line, style: style ?? _textStyle, onLink: onLink);

  Widget _buildTable(List<List<String>> rows) {
    return Table(
      border: TableBorder.all(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(AppSpace.sm),
      ),
      defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
      children: [
        for (final (index, row) in rows.indexed)
          TableRow(
            children: [
              for (final cell in row)
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: _buildText(
                    index == 0 ? '**$cell**' : cell,
                    style: _cellStyle,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildImages(List<ManualImage> images) {
    return Wrap(
      spacing: AppSpace.md,
      runSpacing: AppSpace.md,
      children: [
        for (final image in images)
          Image.asset(
            image.asset,
            width: image.width,
            semanticLabel: image.label,
          ),
      ],
    );
  }
}

/// A line with bold words and links.
class _ManualLine extends StatefulWidget {
  const _ManualLine(this.line, {required this.style, required this.onLink});

  final String line;
  final TextStyle style;
  final ValueChanged<String> onLink;

  @override
  State<_ManualLine> createState() => _ManualLineState();
}

class _ManualLineState extends State<_ManualLine> {
  late final _spans = [
    for (final span in parseManualLine(widget.line))
      (
        span: span,
        tap: span.link == null
            ? null
            : (TapGestureRecognizer()..onTap = () => widget.onLink(span.link!)),
      ),
  ];

  @override
  void dispose() {
    for (final (span: _, :tap) in _spans) {
      tap?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          for (final (:span, :tap) in _spans)
            TextSpan(
              text: span.text,
              recognizer: tap,
              style: TextStyle(
                color: tap == null ? null : AppColors.primary,
                fontWeight: span.isBold ? FontWeight.w600 : null,
              ),
            ),
        ],
      ),
      style: widget.style,
    );
  }
}
