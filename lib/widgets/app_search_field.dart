import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/form/barcode_scanner_button.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.canScan = false,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final bool canScan;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        style: AppText.body,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        onChanged: onChanged,
        // Otherwise the keyboard returns when coming back from a result.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(
          hintText: hint,
          fillColor: AppColors.background,
          contentPadding: EdgeInsets.zero,
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 18,
            color: AppColors.muted,
          ),
          suffixIcon: ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isNotEmpty) {
                return IconButton(
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                );
              }
              if (!canScan) return const SizedBox.shrink();
              return BarcodeScannerButton(
                onScan: (code) {
                  controller.text = code;
                  onChanged(code);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
