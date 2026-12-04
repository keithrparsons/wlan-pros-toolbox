// Sections of a bundled markdown guide, for the whole-app search (4 DEC 2026).
//
// The search reads the guide's own text, so a section added to
// assets/guides/user-guide.md is findable with no second list to update. A hit
// opens the reader scrolled to the section ([GuideSection.heading] is the exact
// heading text GuideReaderScreen.initialHeadingAnchor expects).
//
// Only the User Guide is indexed this way. The Field Manual is the help text of
// every tool in one document, and the search already reads that help text per
// tool (tool_help_search.dart), so indexing it again would list each tool twice.

import '../../data/search_match.dart';

/// One `##` or `###` section: its heading and the text up to the next heading.
class GuideSection {
  const GuideSection({
    required this.heading,
    required this.level,
    required this.body,
    this.assetPath,
    this.guideTitle,
  });

  /// Heading text, without the leading hashes.
  final String heading;

  /// 2 for `##`, 3 for `###`.
  final int level;

  /// The section's text with the markdown marks removed.
  final String body;

  /// The guide asset to open for this section, or null for the User Guide.
  final String? assetPath;

  /// The reader's title for [assetPath], or null for the User Guide.
  final String? guideTitle;
}

/// The Field Manual as one search entry. The manual is the help text of every
/// tool in one document, which the search already reads tool by tool, so it is
/// listed once, as a door to the whole thing, rather than section by section.
const GuideSection kFieldManualSection = GuideSection(
  heading: 'Field Manual',
  level: 1,
  body:
      'The professional reference for every tool in the app: what it does, why '
      'it is in the kit, how to use it, the formula behind it and field notes. '
      'Open it from Educational Resources.',
  assetPath: 'assets/guides/field-manual.md',
  guideTitle: 'Field Manual',
);

final RegExp _heading = RegExp(r'^(#{2,3})\s+(.+?)\s*#*\s*$');
final RegExp _link = RegExp(r'\[([^\]]*)\]\([^)]*\)');
final RegExp _marks = RegExp(r'[*_`>]+');

/// Splits [markdown] into its `##` and `###` sections, in document order. Text
/// before the first such heading (the title and its intro) belongs to no
/// section. Lines inside a fenced code block are never headings.
List<GuideSection> parseGuideSections(String markdown) {
  final List<GuideSection> out = <GuideSection>[];
  String heading = '';
  bool inSection = false;
  int level = 0;
  final StringBuffer body = StringBuffer();
  bool fenced = false;

  void flush() {
    if (inSection) {
      out.add(
        GuideSection(
          heading: heading,
          level: level,
          body: body
              .toString()
              .replaceAllMapped(_link, (Match m) => m[1] ?? '')
              .replaceAll(_marks, '')
              .trim(),
        ),
      );
    }
    body.clear();
  }

  for (final String line in markdown.split('\n')) {
    if (line.trimLeft().startsWith('```')) {
      fenced = !fenced;
      body.writeln(line);
      continue;
    }
    final Match? m = fenced ? null : _heading.firstMatch(line);
    if (m != null) {
      flush();
      level = m[1]!.length;
      heading = m[2]!.replaceAll(_marks, '').trim();
      inSection = true;
    } else {
      body.writeln(line);
    }
  }
  flush();
  return out;
}

/// True when [lowercaseQuery] is in the section's heading or text.
bool guideSectionMatches(GuideSection s, String lowercaseQuery) =>
    guideHeadingMatches(s, lowercaseQuery) ||
    searchTextContains(s.body, lowercaseQuery);

/// True when [lowercaseQuery] is in the section's heading: the guide's
/// equivalent of a title match.
bool guideHeadingMatches(GuideSection s, String lowercaseQuery) =>
    searchTextContains(s.heading, lowercaseQuery);
