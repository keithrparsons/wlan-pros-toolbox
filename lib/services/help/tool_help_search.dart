// Whole-app search over tool help text (ADDED 4 DEC 2026).
//
// A tool's help entry (assets/help/tool_help.json, the same text the help
// sheet and Help & Documentation show) is the longest explanation of what the
// tool is for, so the whole-app search reads it too: a search that matches a
// tool only in its help finds the tool, tagged "matches in help". The text is
// built from the loaded help store, never typed out again, so a new or edited
// help entry is searchable with no second list to update.

import '../../data/search_match.dart';
import 'tool_help.dart';
import 'tool_help_loader.dart';

/// Every searchable sentence of [help], joined: purpose, why it is here, the
/// steps, input names, algorithm, example and both kinds of notes. The tool
/// name is left out on purpose; the catalog title is already matched.
String toolHelpSearchText(ToolHelp help) {
  final StringBuffer b = StringBuffer()
    ..writeln(help.purpose)
    ..writeln(help.whyHere);
  for (final String step in help.howToUse) {
    b.writeln(step);
  }
  for (final ToolHelpInput input in help.inputs) {
    b
      ..writeln(input.name)
      ..writeln(input.unit);
  }
  if (help.algorithm != null) b.writeln(help.algorithm);
  if (help.example != null) b.writeln(help.example);
  for (final String note in help.topNotes) {
    b.writeln(note);
  }
  for (final String note in help.fieldNotes) {
    b.writeln(note);
  }
  return b.toString();
}

ToolHelpStore? _cachedFor;
final Map<String, String> _lower = <String, String>{};
final Map<String, String> _folded = <String, String>{};

void _syncCache() {
  final ToolHelpStore? store = ToolHelpLoader.store;
  if (!identical(store, _cachedFor)) {
    _cachedFor = store;
    _lower.clear();
    _folded.clear();
  }
}

/// True when [lowercaseQuery] is in the help text of the tool [toolId].
/// False when that tool has no help entry or help has not loaded. Follows the
/// same rule as [searchTextContains], with the lower-case and separator-free
/// forms of each tool's help text cached, since the text is long.
bool toolHelpMatches(String toolId, String lowercaseQuery) {
  _syncCache();
  final ToolHelp? help = ToolHelpLoader.store?.forId(toolId);
  if (help == null || lowercaseQuery.isEmpty) return false;
  final String lower = _lower.putIfAbsent(
    toolId,
    () => toolHelpSearchText(help).toLowerCase(),
  );
  if (lower.contains(lowercaseQuery)) return true;
  if (!queryHasSeparator(lowercaseQuery)) return false;
  final String q = foldForSearch(lowercaseQuery);
  if (q.length < kMinFoldedQueryLength) return false;
  return _folded.putIfAbsent(toolId, () => foldForSearch(lower)).contains(q);
}
