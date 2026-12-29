import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:abpos/widgets/app_status.dart';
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
      onPressed: () => Get.toNamed(route),
    );
  }
}

/// A page that explains a part of the app, with an example for each kind of
/// shop.
class AppGuidePage extends StatefulWidget {
  const AppGuidePage({
    super.key,
    required this.title,
    required this.sections,
    required this.examples,
    required this.notes,
  });

  final String title;

  /// Usually [GuideTopics] and [GuideSteps].
  final List<Widget> sections;

  /// The example of each kind of shop, by the name of the shop.
  final Map<String, Widget> examples;
  final List<String> notes;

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
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          for (final section in widget.sections) ...[
            section,
            const SizedBox(height: AppSpace.md),
          ],
          const SizedBox(height: AppSpace.md),
          Text('guide_examples'.tr, style: AppText.strong),
          const SizedBox(height: AppSpace.md),
          Wrap(
            // The chips already have room above and below them.
            spacing: AppSpace.sm,
            children: [
              for (final (index, shop) in examples.keys.indexed)
                ChoiceChip(
                  label: Text(shop),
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
