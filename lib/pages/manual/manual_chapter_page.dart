import 'package:abpos/pages/manual/manual_blocks.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/manual_markdown.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_loading.dart';
import 'package:abpos/widgets/app_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// One chapter of the user guide. The argument is its asset, with `#id` to
/// start at a section.
class ManualChapterPage extends StatefulWidget {
  const ManualChapterPage({super.key});

  @override
  State<ManualChapterPage> createState() => _ManualChapterPageState();
}

class _ManualChapterPageState extends State<ManualChapterPage> {
  final _target = Uri.parse(Get.arguments as String);
  final _keys = <String, GlobalKey>{};
  ManualChapter? _chapter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final path = _target.path;
    final source = await rootBundle.loadString(path);
    final chapter = parseManualChapter(source, path: path);
    if (!mounted) return;

    // With their sizes known, the page does not jump while it scrolls to a
    // section.
    await Future.wait([
      for (final image in chapter.images)
        precacheImage(
          AssetImage(image.asset),
          context,
          onError: (error, _) => debugPrint('${image.asset}: $error'),
        ),
    ]);
    if (!mounted) return;

    setState(() => _chapter = chapter);
    if (_target.hasFragment) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showSection(_target.fragment, duration: Duration.zero),
      );
    }
  }

  void _showSection(
    String id, {
    Duration duration = const Duration(milliseconds: 300),
  }) {
    final section = _keys[id]?.currentContext;
    if (section != null) {
      Scrollable.ensureVisible(section, duration: duration);
    }
  }

  void _openLink(String link) {
    final target = resolveManualPath(link, from: _target.path);
    final uri = Uri.parse(target);
    if (uri.path == _target.path) {
      _showSection(uri.fragment);
    } else {
      Get.toNamed(
        AppRoutes.manualChapter,
        arguments: target,
        // It is the same route with another chapter.
        preventDuplicates: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chapter = _chapter;

    return AppPage(
      title: chapter?.title ?? '',
      body: AppLoading(
        skeleton: const SkeletonForm(),
        child: chapter == null
            ? null
            // Not a lazy list, because links jump to sections further down.
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.md,
                  children: [
                    for (final section in chapter.sections)
                      _buildSection(section),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSection(ManualSection section) {
    final blocks = ManualBlocks(blocks: section.blocks, onLink: _openLink);

    return KeyedSubtree(
      key: section.id == null
          ? null
          : _keys.putIfAbsent(section.id!, GlobalKey.new),
      child: section.title == null
          ? AppCard(padding: const EdgeInsets.all(AppSpace.lg), child: blocks)
          : AppSection(title: section.title!, child: blocks),
    );
  }
}
