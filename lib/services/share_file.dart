import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the share sheet of the phone for the file at [path].
Future<void> shareFile(
  BuildContext context,
  String path, {
  required String title,
}) {
  // An iPad shows the sheet next to this position.
  final box = context.findRenderObject() as RenderBox?;
  return SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      text: title,
      subject: title,
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}
