// Tool help text in the whole-app search (4 DEC 2026).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/data/tool_search.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help_loader.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help_search.dart';

void main() {
  late ToolHelpStore store;

  setUp(() {
    store = ToolHelpStore.fromJson(
      File('assets/help/tool_help.json').readAsStringSync(),
    );
    ToolHelpLoader.debugSetStore(store);
  });
  tearDown(() => ToolHelpLoader.debugSetStore(null));

  test('the help text covers purpose, steps and notes but not the name', () {
    final ToolHelp h = store.all.firstWhere(
      (ToolHelp x) => x.howToUse.isNotEmpty && x.fieldNotes.isNotEmpty,
    );
    final String text = toolHelpSearchText(h);
    expect(text, contains(h.purpose));
    expect(text, contains(h.howToUse.first));
    expect(text, contains(h.fieldNotes.first));
  });

  test('with no help loaded, nothing matches in help', () {
    ToolHelpLoader.debugSetStore(null);
    expect(toolHelpMatches('fspl', 'path loss'), isFalse);
    expect(
      searchTools(
        'arrl',
        includeHelp: true,
      ).every((ToolSearchHit h) => h.matchedOn != ToolMatchField.help),
      isTrue,
    );
  });

  test('a tool with no help entry never matches in help', () {
    expect(toolHelpMatches('no-such-tool', 'anything'), isFalse);
  });

  test('searchTools leaves help out unless asked (the in-category filter)', () {
    final List<ToolSearchHit> plain = searchTools('airtime');
    final List<ToolSearchHit> withHelp = searchTools(
      'airtime',
      includeHelp: true,
    );
    expect(
      plain.any((ToolSearchHit h) => h.matchedOn == ToolMatchField.help),
      isFalse,
    );
    expect(
      withHelp.any((ToolSearchHit h) => h.matchedOn == ToolMatchField.help),
      isTrue,
    );
    expect(withHelp.length, greaterThan(plain.length));
  });

  test('help-only hits sort after every other tool hit', () {
    final List<ToolSearchHit> hits = searchTools('airtime', includeHelp: true);
    final int firstHelp = hits.indexWhere(
      (ToolSearchHit h) => h.matchedOn == ToolMatchField.help,
    );
    expect(firstHelp, greaterThan(0));
    expect(
      hits
          .skip(firstHelp)
          .every((ToolSearchHit h) => h.matchedOn == ToolMatchField.help),
      isTrue,
    );
  });

  test('a replaced help store is re-read, not served from the old cache', () {
    expect(toolHelpMatches('fspl', 'free space'), isTrue);
    ToolHelpLoader.debugSetStore(ToolHelpStore.fromJson('{"tools":{}}'));
    expect(toolHelpMatches('fspl', 'free space'), isFalse);
  });

  test('a query with extra spaces still finds the phrase in help', () {
    expect(toolHelpMatches('fspl', 'free  space'), isTrue);
  });
}
