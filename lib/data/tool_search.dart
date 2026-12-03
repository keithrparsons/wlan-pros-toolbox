// Cross-category tool search — pure Dart, no dependency.
//
// Powers both the global search (search_screen.dart, all categories) and the
// in-category filter (category_screen.dart, scoped to one category). Reads
// [kToolCategories], which is the same full set on every platform (interface
// parity, Keith 2026-06-09) — on web the network tools are searchable too and
// open to their honest web-unavailable screen.
//
// Match rule (v1): case-insensitive SUBSTRING match against the tool's title,
// description, and each keyword. The matched FIELD is recorded so the results
// row can show the "matches '<term>' in content" sub-label for hits that only
// matched the description/keywords (mockup 04). Sort: title matches first, then
// description, then keyword; alphabetical by title within each tier. Empty query
// → empty list.

import '../services/educational/educational_resources_service.dart';
import '../services/glossary/glossary_service.dart';
import 'tool_catalog.dart';

/// Which field a search hit matched on, best-tier-first. Used both for sort
/// priority and to drive the results-row sub-label (title hits need no extra
/// note; description/keyword hits show "matches in content").
enum ToolMatchField { title, description, keyword }

/// A single search result: the tool, its owning category (for the grouped
/// results screen and the source tag), and which field matched.
class ToolSearchHit {
  const ToolSearchHit({
    required this.tool,
    required this.categoryId,
    required this.categoryTitle,
    required this.matchedOn,
    required this.matchedKeyword,
  });

  final ToolEntry tool;
  final String categoryId;
  final String categoryTitle;

  /// The strongest field that matched (title > description > keyword).
  final ToolMatchField matchedOn;

  /// When [matchedOn] is [ToolMatchField.keyword], the specific keyword that
  /// matched (so the row can quote it, e.g. matches "speed test"). Null for
  /// title/description hits.
  final String? matchedKeyword;
}

/// Searches every tool in [kToolCategories] (the full set on every platform)
/// for [query].
///
/// Returns hits sorted title-first, then description, then keyword, alphabetical
/// within each tier. An empty or whitespace-only query returns an empty list.
/// When [categoryId] is non-null, the search is scoped to that one category
/// (used by the in-category filter); otherwise it spans all categories.
List<ToolSearchHit> searchTools(String query, {String? categoryId}) {
  final String q = query.trim().toLowerCase();
  if (q.isEmpty) return const <ToolSearchHit>[];

  final List<ToolSearchHit> hits = <ToolSearchHit>[];

  for (final ToolCategory category in kToolCategories) {
    if (categoryId != null && category.id != categoryId) continue;

    for (final ToolEntry tool in category.tools) {
      final bool titleHit = tool.title.toLowerCase().contains(q);
      final bool descHit = tool.description.toLowerCase().contains(q);
      String? keywordHit;
      for (final String kw in tool.keywords) {
        if (kw.toLowerCase().contains(q)) {
          keywordHit = kw;
          break;
        }
      }

      if (!titleHit && !descHit && keywordHit == null) continue;

      // Strongest tier wins for sort + sub-label.
      final ToolMatchField matchedOn = titleHit
          ? ToolMatchField.title
          : (descHit ? ToolMatchField.description : ToolMatchField.keyword);

      hits.add(
        ToolSearchHit(
          tool: tool,
          categoryId: category.id,
          categoryTitle: category.title,
          matchedOn: matchedOn,
          matchedKeyword: matchedOn == ToolMatchField.keyword
              ? keywordHit
              : null,
        ),
      );
    }
  }

  hits.sort((ToolSearchHit a, ToolSearchHit b) {
    final int byTier = a.matchedOn.index.compareTo(b.matchedOn.index);
    if (byTier != 0) return byTier;
    return a.tool.title.toLowerCase().compareTo(b.tool.title.toLowerCase());
  });

  return hits;
}

/// Number of distinct categories represented in [hits] — for the
/// "N results across M categories" count line (mockup 04).
int distinctCategoryCount(List<ToolSearchHit> hits) =>
    hits.map((ToolSearchHit h) => h.categoryId).toSet().length;

/// One row of the whole-app search: a tool, an Educational Resources entry,
/// or a Wireless Glossary term. Exactly one of [tool], [resource] and
/// [glossaryTerm] is set.
class SearchHit {
  const SearchHit.tool(ToolSearchHit this.tool)
    : resource = null,
      glossaryTerm = null,
      _titleHit = false;

  const SearchHit.resource(EducationalResource this.resource, this._titleHit)
    : tool = null,
      glossaryTerm = null;

  const SearchHit.glossary(GlossaryTerm this.glossaryTerm, this._titleHit)
    : tool = null,
      resource = null;

  final ToolSearchHit? tool;
  final EducationalResource? resource;
  final GlossaryTerm? glossaryTerm;
  final bool _titleHit;

  String get title => tool?.tool.title ?? resource?.title ?? glossaryTerm!.term;

  bool get titleMatch =>
      tool != null ? tool!.matchedOn == ToolMatchField.title : _titleHit;

  // A resource or term that matched in its text ranks with a tool that matched
  // in its description: all are "matches in content".
  int get _tier => tool?.matchedOn.index ?? (_titleHit ? 0 : 1);
}

/// Searches every tool, Educational Resources entry and Wireless Glossary term
/// for [query], as one list. Title matches from any source come first, then
/// content matches; alphabetical by title within each tier.
///
/// ADDED 3 DEC 2026: a user searched "bufferbloat" and found 2 tools while
/// three resources on it sat inside Educational Resources. Keith picked one
/// mixed list, each row tagged with where it lives; glossary terms followed
/// the same day (Keith: "Yes, add glossary").
List<SearchHit> searchAll(
  String query, {
  required Iterable<EducationalResource> resources,
  Iterable<GlossaryTerm> glossary = const <GlossaryTerm>[],
}) {
  final String q = query.trim().toLowerCase();
  if (q.isEmpty) return const <SearchHit>[];

  final List<SearchHit> hits = <SearchHit>[
    for (final ToolSearchHit t in searchTools(q)) SearchHit.tool(t),
    for (final EducationalResource r in resources)
      if (resourceMatches(r, q))
        SearchHit.resource(r, r.title.toLowerCase().contains(q)),
    for (final GlossaryTerm g in glossary)
      if (glossaryTermMatches(g, q))
        SearchHit.glossary(g, glossaryNameMatches(g, q)),
  ];
  hits.sort((SearchHit a, SearchHit b) {
    final int byTier = a._tier.compareTo(b._tier);
    if (byTier != 0) return byTier;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return hits;
}
