import 'package:path/path.dart' as p;

/// Reads the user guide: README.md with its contents and one file per chapter
/// in guide/. It knows only the Markdown and HTML that those files use, and
/// test/pages/manual_test.dart fails when a chapter uses anything else.

/// A chapter in the contents of README.md.
typedef ManualEntry = ({String title, String path});

/// A part of a line. [link] is the target as it is written in the file.
typedef ManualSpan = ({String text, bool isBold, String? link});

typedef ManualImage = ({String asset, String label, double width});

sealed class ManualBlock {
  const ManualBlock();
}

class ManualHeading extends ManualBlock {
  const ManualHeading(this.text);

  final String text;
}

/// One or more lines. A line can start with a number, 💡 or ⚠️.
class ManualText extends ManualBlock {
  const ManualText(this.lines);

  final List<String> lines;
}

class ManualBullets extends ManualBlock {
  const ManualBullets(this.items);

  final List<String> items;
}

/// The first row is the header.
class ManualTable extends ManualBlock {
  const ManualTable(this.rows);

  final List<List<String>> rows;
}

class ManualImages extends ManualBlock {
  const ManualImages(this.images);

  final List<ManualImage> images;
}

class ManualSection {
  ManualSection({this.id, this.title});

  /// What links point to.
  final String? id;

  /// Null for the text before the first title.
  final String? title;
  final List<ManualBlock> blocks = [];
}

class ManualChapter {
  const ManualChapter({required this.title, required this.sections});

  final String title;
  final List<ManualSection> sections;

  Iterable<ManualImage> get images => sections
      .expand((section) => section.blocks)
      .whereType<ManualImages>()
      .expand((block) => block.images);
}

final _entry = RegExp(r'^### \[(.+)\]\((.+)\)$', multiLine: true);
final _anchor = RegExp(r'^<a id="(.+)"></a>$');
final _image = RegExp(r'<img src="(.+?)" width="(\d+)" alt="(.*?)">');
final _span = RegExp(r'\*\*(.+?)\*\*|\[(.+?)\]\((.+?)\)');
final _lineBreak = RegExp(r'<br>$');
final _tableRule = RegExp(r'^[|\- ]+$');

List<ManualEntry> parseManualContents(String readme) => [
  for (final match in _entry.allMatches(readme))
    (title: match[1]!, path: match[2]!),
];

/// [path] is the asset of the chapter, because its pictures are next to it.
ManualChapter parseManualChapter(String source, {required String path}) {
  var title = '';
  String? id;
  final sections = [ManualSection()];

  for (final block in source.trim().split(RegExp(r'\n\s*\n'))) {
    final lines = block.trim().split('\n');
    final first = lines.first;

    // The page has its own back button, and cards instead of lines.
    if (first == '---' || first.endsWith('](../README.md)')) continue;

    if (_anchor.firstMatch(first) case final match?) {
      id = match[1];
    } else if (first.startsWith('# ')) {
      title = first.substring(2);
    } else if (first.startsWith('## ')) {
      sections.add(ManualSection(id: id, title: first.substring(3)));
      id = null;
    } else {
      sections.last.blocks.add(_parseBlock(lines, path));
    }
  }
  return ManualChapter(title: title, sections: sections);
}

ManualBlock _parseBlock(List<String> lines, String path) {
  final first = lines.first;

  if (first.startsWith('### ')) return ManualHeading(first.substring(4));
  if (first.startsWith('- ')) {
    return ManualBullets([for (final line in lines) line.substring(2)]);
  }
  if (first.startsWith('|')) {
    return ManualTable([
      for (final line in lines)
        if (!_tableRule.hasMatch(line))
          [
            for (final cell in line.substring(1, line.length - 1).split('|'))
              cell.trim(),
          ],
    ]);
  }
  if (first.startsWith('<img')) {
    return ManualImages([
      for (final match in _image.allMatches(lines.join(' ')))
        (
          asset: resolveManualPath(match[1]!, from: path),
          width: double.parse(match[2]!),
          label: match[3]!,
        ),
    ]);
  }
  return ManualText([
    for (final line in lines) line.replaceFirst(_lineBreak, ''),
  ]);
}

List<ManualSpan> parseManualLine(String line) {
  final spans = <ManualSpan>[];
  var end = 0;

  void addPlain(int until) {
    if (until > end) {
      spans.add((text: line.substring(end, until), isBold: false, link: null));
    }
  }

  for (final match in _span.allMatches(line)) {
    addPlain(match.start);
    spans.add((
      text: match[1] ?? match[2]!,
      isBold: match[1] != null,
      link: match[3],
    ));
    end = match.end;
  }
  addPlain(line.length);
  return spans;
}

/// The asset, with its `#id` if it has one, that [link] in the file [from]
/// points to.
String resolveManualPath(String link, {required String from}) =>
    link.startsWith('#')
    ? '$from$link'
    : p.posix.normalize(p.posix.join(p.posix.dirname(from), link));
