// The one substring rule every part of the whole-app search shares: tools,
// Educational Resources, both glossaries and tool help text.
//
// ADDED 4 DEC 2026. The match used to be a bare lower-case substring, so
// "buffer bloat" missed "bufferbloat" and "wifi" missed "Wi-Fi". This keeps
// that rule and adds one fallback for a query typed as separate words: when the
// plain match fails and the query itself has a space, hyphen, underscore or
// dot, those are ignored on both sides. A single word never uses the fallback
// ("wifi" does not start matching every "Wi-Fi" in the app), and neither does a
// query shorter than [kMinFoldedQueryLength] letters once its separators are
// removed.

/// Shortest query (after separators are removed) that may use the
/// separator-blind fallback.
const int kMinFoldedQueryLength = 4;

final RegExp _separators = RegExp(r'[\s\-_.]+');

/// [text] lower-cased with spaces, hyphens, underscores and dots removed.
String foldForSearch(String text) =>
    text.toLowerCase().replaceAll(_separators, '');

/// True when the query has a space, hyphen, underscore or dot in it (so it was
/// typed as separate words).
bool queryHasSeparator(String query) => _separators.hasMatch(query.trim());

/// True when [lowercaseQuery] is found in [text]: as a plain substring first,
/// then, for a query with a separator in it and [kMinFoldedQueryLength] or more
/// letters, with separators ignored on both sides.
bool searchTextContains(String text, String lowercaseQuery) {
  if (lowercaseQuery.isEmpty) return false;
  if (text.toLowerCase().contains(lowercaseQuery)) return true;
  if (!queryHasSeparator(lowercaseQuery)) return false;
  final String folded = foldForSearch(lowercaseQuery);
  if (folded.length < kMinFoldedQueryLength) return false;
  return foldForSearch(text).contains(folded);
}
