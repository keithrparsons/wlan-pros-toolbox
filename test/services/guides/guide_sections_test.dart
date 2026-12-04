// parseGuideSections: the User Guide's own text, as searchable sections.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/services/guides/guide_sections.dart';

void main() {
  const String sample = '''
# Title

Intro line.

## First

Some **bold** text and a [link](https://example.com).

### Nested

Nested body.

```
## not a heading
```

## Last
Final words.
''';

  test('splits on ## and ### headings, in order, with marks removed', () {
    final List<GuideSection> s = parseGuideSections(sample);
    expect(s.map((GuideSection x) => x.heading), <String>[
      'First',
      'Nested',
      'Last',
    ]);
    expect(s.map((GuideSection x) => x.level), <int>[2, 3, 2]);
    expect(s[0].body, 'Some bold text and a link.');
    expect(s[1].body, contains('Nested body.'));
    expect(s[1].body, contains('## not a heading'));
    expect(s[2].body, 'Final words.');
  });

  test('text before the first section belongs to none', () {
    final List<GuideSection> s = parseGuideSections(sample);
    expect(s.any((GuideSection x) => x.body.contains('Intro line')), isFalse);
  });

  test('a document with no sections parses to an empty list', () {
    expect(parseGuideSections('just text'), isEmpty);
    expect(parseGuideSections(''), isEmpty);
  });

  test('matching: a heading hit is a title match, a body hit is not', () {
    final List<GuideSection> s = parseGuideSections(sample);
    expect(guideHeadingMatches(s[0], 'first'), isTrue);
    expect(guideSectionMatches(s[0], 'bold'), isTrue);
    expect(guideHeadingMatches(s[0], 'bold'), isFalse);
    expect(guideSectionMatches(s[0], 'nope'), isFalse);
  });

  test('the shipped User Guide parses, and every heading is plain text the '
      'reader can jump to', () {
    final String raw = File('assets/guides/user-guide.md').readAsStringSync();
    final List<GuideSection> s = parseGuideSections(raw);
    expect(s.length, greaterThan(10));
    for (final GuideSection x in s) {
      expect(x.heading, isNotEmpty);
      expect(
        raw,
        contains(
          RegExp('^#{2,3} ${RegExp.escape(x.heading)}\\s*\$', multiLine: true),
        ),
        reason: 'heading "${x.heading}" must appear verbatim in the guide',
      );
    }
  });
}
