import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_bottom_action_bar.dart';
import 'package:abpos/widgets/app_busy.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:abpos/widgets/confirm_action.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The header button that opens the guide of a page.
class AppGuideButton extends StatelessWidget {
  const AppGuideButton({super.key, required this.title, required this.route});

  /// The title of the guide.
  final String title;
  final String route;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: title,
      icon: const Icon(LucideIcons.info, size: 20),
      onPressed: () {
        // Otherwise the keyboard opens again on the way back.
        FocusManager.instance.primaryFocus?.unfocus();
        Get.toNamed(route);
      },
    );
  }
}

/// A page that explains a part of the app, with examples to choose from.
class AppGuidePage extends StatefulWidget {
  const AppGuidePage({
    super.key,
    required this.title,
    required this.sections,
    this.examplesTitle,
    required this.examples,
    required this.notes,
    this.bottomBar,
  });

  final String title;

  /// Usually [GuideTopics] and [GuideSteps].
  final List<Widget> sections;

  /// Replaces `Examples for your shop`.
  final String? examplesTitle;

  /// Each example by its name, usually the kind of shop.
  final Map<String, Widget> examples;
  final List<String> notes;
  final Widget? bottomBar;

  @override
  State<AppGuidePage> createState() => _AppGuidePageState();
}

class _AppGuidePageState extends State<AppGuidePage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final examples = widget.examples;

    return AppPage(
      title: widget.title,
      bottomBar: widget.bottomBar,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          for (final section in widget.sections) ...[
            section,
            const SizedBox(height: AppSpace.md),
          ],
          const SizedBox(height: AppSpace.md),
          Text(
            widget.examplesTitle ?? 'guide_examples'.tr,
            style: AppText.strong,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            // The chips already have room above and below them.
            spacing: AppSpace.sm,
            children: [
              for (final (index, name) in examples.keys.indexed)
                ChoiceChip(
                  label: Text(name),
                  selected: index == _selected,
                  onSelected: (_) => setState(() => _selected = index),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          examples.values.elementAt(_selected),
          const SizedBox(height: AppSpace.xl),
          AppSection(
            title: 'guide_notes'.tr,
            child: _GuideRows([
              for (final note in widget.notes)
                GuideRow(
                  icon: LucideIcons.triangleAlert,
                  color: AppColors.warning,
                  child: Text(note, style: AppText.body),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// The guide of a feature from the settings, with the button that turns the
/// feature on or off.
class FeatureGuide extends StatefulWidget {
  const FeatureGuide({
    super.key,
    required this.name,
    required this.isOn,
    required this.turnOffMessage,
    this.beforeTurnOff,
    required this.onChanged,
    required this.builder,
  });

  final String name;
  final bool isOn;

  /// What happens when it is turned off.
  final String turnOffMessage;

  /// Returns false when it can't be turned off now and the user knows why.
  final Future<bool> Function()? beforeTurnOff;

  /// Turns it on or off.
  final Future<void> Function(bool isOn) onChanged;

  /// Builds the [AppGuidePage] with the button as its bottom bar.
  final Widget Function(Widget button) builder;

  @override
  State<FeatureGuide> createState() => _FeatureGuideState();
}

class _FeatureGuideState extends State<FeatureGuide> {
  bool _isBusy = false;

  Future<void> _change() async {
    final isOn = !widget.isOn;
    if (!isOn && !await _confirmTurnOff()) return;
    if (!mounted) return;

    setState(() => _isBusy = true);
    try {
      await widget.onChanged(isOn);
      if (mounted) Navigator.pop(context);
      Get.snackbar(
        'success'.tr,
        (isOn ? 'feature_turned_on' : 'feature_turned_off').trParams({
          'name': widget.name,
        }),
      );
    } catch (error, stack) {
      debugPrint('Changing ${widget.name} failed: $error\n$stack');
      Get.snackbar('error'.tr, 'save_failed'.tr);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool> _confirmTurnOff() async {
    if (await widget.beforeTurnOff?.call() == false || !mounted) return false;

    final confirmed = await confirmAction(
      context,
      title: 'feature_turn_off_title'.trParams({'name': widget.name}),
      message: widget.turnOffMessage,
      confirmLabel: 'feature_turn_off'.tr,
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    return AppBusy(
      isBusy: _isBusy,
      child: widget.builder(
        AppBottomActionBar(
          actionLabel: widget.isOn
              ? 'feature_turn_off'.tr
              : 'feature_turn_on'.tr,
          onPressed: _change,
        ),
      ),
    );
  }
}

/// What to do, in order.
class GuideSteps extends StatelessWidget {
  const GuideSteps({super.key, required this.title, required this.steps});

  final String title;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return AppSection(
      title: title,
      child: _GuideRows([
        for (final (index, step) in steps.indexed)
          _GuideLine(
            leading: AppBadge('${index + 1}'),
            child: Text(step, style: AppText.body),
          ),
      ]),
    );
  }
}

typedef GuideTopic = ({IconData icon, String name, String text});

/// Words of the app and what they mean.
class GuideTopics extends StatelessWidget {
  const GuideTopics({super.key, required this.title, required this.topics});

  final String title;
  final List<GuideTopic> topics;

  @override
  Widget build(BuildContext context) {
    return AppSection(
      title: title,
      child: _GuideRows([
        for (final topic in topics)
          GuideRow(
            icon: topic.icon,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(topic.name, style: AppText.strong),
                Text(topic.text, style: AppText.detail),
              ],
            ),
          ),
      ]),
    );
  }
}

/// One line of a calculation in an example.
class GuideAmount extends StatelessWidget {
  const GuideAmount(this.label, this.amount, {super.key, this.isSum = false});

  final String label;
  final double amount;

  /// Whether the lines above add up to it.
  final bool isSum;

  @override
  Widget build(BuildContext context) {
    final style = isSum ? AppText.strong : AppText.body;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.md,
      children: [
        Expanded(child: Text(label, style: style)),
        Text(formatMoney(amount), style: style),
      ],
    );
  }
}

/// An icon with a text next to it.
class GuideRow extends StatelessWidget {
  const GuideRow({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    required this.child,
  });

  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => _GuideLine(
    leading: Icon(icon, size: 20, color: color),
    child: child,
  );
}

class _GuideRows extends StatelessWidget {
  const _GuideRows(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) =>
      Column(spacing: AppSpace.lg, children: rows);
}

class _GuideLine extends StatelessWidget {
  const _GuideLine({required this.leading, required this.child});

  final Widget leading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Align(alignment: Alignment.topLeft, child: leading),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(child: child),
      ],
    );
  }
}
