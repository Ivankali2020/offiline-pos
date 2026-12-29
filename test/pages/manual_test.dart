import 'package:abpos/data/translations.dart';
import 'package:abpos/pages/manual/manual_chapter_page.dart';
import 'package:abpos/pages/manual/manual_page.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/manual_markdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<Map<String, ManualChapter>> _loadChapters() async => {
  for (final (title: _, :path) in parseManualContents(
    await rootBundle.loadString('README.md'),
  ))
    path: parseManualChapter(await rootBundle.loadString(path), path: path),
};

Iterable<String> _linesOf(ManualChapter chapter) => chapter.sections.expand(
  (section) => [
    ?section.title,
    for (final block in section.blocks)
      ...switch (block) {
        ManualHeading(:final text) => [text],
        ManualText(:final lines) => lines,
        ManualBullets(:final items) => items,
        ManualTable(:final rows) => rows.expand((row) => row),
        ManualImages() => const <String>[],
      },
  ],
);

const _font = 'Futura MYA';

/// Opens [route] on a small phone and waits for the files and pictures.
Future<void> _open(WidgetTester tester, String route, {String? target}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(Get.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light(_font),
      translations: AppTranslations(),
      locale: const Locale('my', 'MM'),
      home: const SizedBox(),
      getPages: [
        GetPage(name: AppRoutes.manual, page: () => const ManualPage()),
        GetPage(
          name: AppRoutes.manualChapter,
          page: () => const ManualChapterPage(),
        ),
      ],
    ),
  );
  Get.toNamed(route, arguments: target);
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The font of the tests is much wider than a real one.
  setUpAll(
    () =>
        (FontLoader(_font)..addFont(
              rootBundle.load('assets/fonts/Futura100-MYA-VF-Upright.ttf'),
            ))
            .load(),
  );

  test(
    'every chapter, link and picture of the guide works in the app',
    () async {
      final chapters = await _loadChapters();
      expect(chapters, isNotEmpty);

      for (final MapEntry(key: path, value: chapter) in chapters.entries) {
        expect(chapter.title, isNotEmpty, reason: path);
        expect(chapter.sections.length, greaterThan(1), reason: path);

        for (final image in chapter.images) {
          await rootBundle.load(image.asset);
        }
        for (final span in _linesOf(chapter).expand(parseManualLine)) {
          // Anything left is Markdown or HTML that the app can't show.
          expect(
            span.text,
            isNot(matches(RegExp(r'\*\*|[<>`#\[\]]'))),
            reason: path,
          );
          if (span.link case final link?) {
            final target = Uri.parse(resolveManualPath(link, from: path));
            expect(chapters, contains(target.path), reason: '$path: $link');
            if (target.hasFragment) {
              expect(
                chapters[target.path]!.sections.map((section) => section.id),
                contains(target.fragment),
                reason: '$path: $link',
              );
            }
          }
        }
      }
    },
  );

  testWidgets('opens a chapter from the contents', (tester) async {
    await _open(tester, AppRoutes.manual);
    await tester.tap(find.text('ရောင်းချခြင်း'));
    await _settle(tester);

    expect(find.byType(ManualChapterPage), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('starts at the section of a link', (tester) async {
    await _open(
      tester,
      AppRoutes.manualChapter,
      target: 'guide/settings.md#settings-backup',
    );

    // The first one is the link in the contents of the chapter.
    final title = find.text('၅။ ဒေတာ သိမ်းဆည်းနည်း').last;
    expect(tester.getTopLeft(title).dy, inInclusiveRange(0, 200));
  });

  testWidgets('no chapter is too wide for a small phone', (tester) async {
    final chapters = await tester.runAsync(_loadChapters);
    for (final path in chapters!.keys) {
      await _open(tester, AppRoutes.manualChapter, target: path);
      expect(find.byType(Image), findsWidgets, reason: path);
      expect(tester.takeException(), isNull, reason: path);
      // A wide table doesn't fail by itself, it is only cut off.
      for (final element in find.byType(Table).evaluate()) {
        final table = find.byElementPredicate((other) => other == element);
        final cells = find.descendant(of: table, matching: find.byType(Text));
        for (var i = 0; i < cells.evaluate().length; i++) {
          expect(
            tester.getRect(cells.at(i)).right,
            lessThan(tester.getRect(table).right),
            reason: path,
          );
        }
      }
      await tester.pumpWidget(const SizedBox());
      Get.reset();
    }
  });
}
