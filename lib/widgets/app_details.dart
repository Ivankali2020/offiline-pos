import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Labels with their values, one per line. Empty values are left out.
class AppDetails extends StatelessWidget {
  const AppDetails(this.details, {super.key});

  final Map<String, String?> details;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpace.md,
      children: [
        for (final MapEntry(key: label, :value) in details.entries)
          if (value != null && value.trim().isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: Text(label, style: AppText.detail)),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  flex: 3,
                  child: Text(
                    value.trim(),
                    textAlign: TextAlign.end,
                    style: AppText.body,
                  ),
                ),
              ],
            ),
      ],
    );
  }
}
