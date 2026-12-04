// Unit tests for the whole-app search (tools plus Educational Resources).
//
// REGRESSION (3 DEC 2026): a user searched "bufferbloat" in the web Toolbox
// and got 2 tools, while three Educational Resources entries on the subject
// sat one page deeper where the main search never looked. Keith picked one
// mixed list, each row tagged with where it lives.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/data/tool_search.dart';
import 'package:wlan_pros_toolbox/services/educational/educational_resources_service.dart';
import 'package:wlan_pros_toolbox/services/glossary/glossary_service.dart';
import 'package:wlan_pros_toolbox/services/guides/guide_sections.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help_loader.dart';

List<EducationalResource> _shippedResources() =>
    EducationalResourcesService.fromJson(
      File('assets/data/educational_resources.json').readAsStringSync(),
    ).all;

List<GlossaryTerm> _shippedGlossary() => GlossaryService.fromJson(
  File('assets/data/glossary.json').readAsStringSync(),
).all;

List<GlossaryTerm> _shippedAuthGlossary() => GlossaryService.fromJson(
  File('assets/data/wifi_auth_glossary.json').readAsStringSync(),
).all;

List<GuideSection> _shippedGuide() =>
    parseGuideSections(File('assets/guides/user-guide.md').readAsStringSync());

List<SearchHit> _searchEverything(String q) => searchAll(
  q,
  resources: _shippedResources(),
  glossary: _shippedGlossary(),
  authGlossary: _shippedAuthGlossary(),
  guideSections: _shippedGuide(),
);

void main() {
  setUp(() {
    ToolHelpLoader.debugSetStore(
      ToolHelpStore.fromJson(
        File('assets/help/tool_help.json').readAsStringSync(),
      ),
    );
  });
  tearDown(() => ToolHelpLoader.debugSetStore(null));

  test('"bufferbloat" finds the Wireless Glossary term (phase 2)', () {
    final List<SearchHit> hits = searchAll(
      'bufferbloat',
      resources: _shippedResources(),
      glossary: _shippedGlossary(),
    );
    final SearchHit term = hits.singleWhere(
      (SearchHit h) => h.glossaryTerm?.id == 'bufferbloat',
    );
    expect(term.titleMatch, isTrue);
    expect(term.title, 'Bufferbloat');
  });

  test('a glossary abbreviation counts as a title match', () {
    final GlossaryTerm withAbbr = _shippedGlossary().firstWhere(
      (GlossaryTerm t) => t.abbr != null,
    );
    final List<SearchHit> hits = searchAll(
      withAbbr.abbr!,
      resources: const <EducationalResource>[],
      glossary: <GlossaryTerm>[withAbbr],
    );
    expect(
      hits.singleWhere((SearchHit h) => h.glossaryTerm != null).titleMatch,
      isTrue,
    );
  });

  test('"bufferbloat" finds the Educational Resources entries', () {
    final List<SearchHit> hits = searchAll(
      'bufferbloat',
      resources: _shippedResources(),
    );
    final Set<String> resourceIds = <String>{
      for (final SearchHit h in hits)
        if (h.resource != null) h.resource!.id,
    };
    expect(
      resourceIds,
      containsAll(<String>[
        'bufferbloat-net',
        'libreqos-bufferbloat-test',
        'waveform-bufferbloat-test',
      ]),
    );
  });

  test('the tool hits are still there, the same ones searchTools finds', () {
    final List<SearchHit> hits = searchAll(
      'bufferbloat',
      resources: _shippedResources(),
    );
    expect(
      <String>[
        for (final SearchHit h in hits)
          if (h.tool != null) h.tool!.tool.id,
      ],
      unorderedEquals(<String>[
        for (final ToolSearchHit t in searchTools(
          'bufferbloat',
          includeHelp: true,
        ))
          t.tool.id,
      ]),
    );
  });

  test('one mixed list: title matches first, from either source', () {
    final List<SearchHit> hits = searchAll(
      'bufferbloat',
      resources: _shippedResources(),
    );
    final int lastTitleHit = hits.lastIndexWhere((SearchHit h) => h.titleMatch);
    final int firstOtherHit = hits.indexWhere((SearchHit h) => !h.titleMatch);
    expect(lastTitleHit, greaterThanOrEqualTo(0));
    if (firstOtherHit >= 0) expect(lastTitleHit, lessThan(firstOtherHit));
  });

  test('empty query and no-match query return nothing', () {
    expect(searchAll('  ', resources: _shippedResources()), isEmpty);
    expect(
      searchAll('zzzznotarealterm', resources: _shippedResources()),
      isEmpty,
    );
  });

  group('the whole Toolbox (4 DEC 2026)', () {
    Set<String> sourcesOf(List<SearchHit> hits) => <String>{
      for (final SearchHit h in hits)
        if (h.tool != null) 'tool',
      for (final SearchHit h in hits)
        if (h.resource != null) 'resource',
      for (final SearchHit h in hits)
        if (h.glossaryKind == GlossaryKind.wireless) 'glossary',
      for (final SearchHit h in hits)
        if (h.glossaryKind == GlossaryKind.authentication) 'auth-glossary',
      for (final SearchHit h in hits)
        if (h.guideSection != null) 'guide',
    };

    test('"bufferbloat" finds tools, resources and the glossary term', () {
      final List<SearchHit> hits = _searchEverything('bufferbloat');
      expect(
        sourcesOf(hits),
        containsAll(<String>['tool', 'resource', 'glossary']),
      );
      expect(hits.length, greaterThanOrEqualTo(6));
    });

    test(
      '"buffer bloat" (two words) finds the same things as "bufferbloat"',
      () {
        List<String> keys(List<SearchHit> hits) => <String>[
          for (final SearchHit h in hits) '${h.title}|${h.glossaryKind}',
        ]..sort();
        expect(
          keys(_searchEverything('buffer bloat')),
          keys(_searchEverything('bufferbloat')),
        );
      },
    );

    test('"wifi 7" finds the Wi-Fi 7 entries; plain "wifi" is unchanged', () {
      final List<SearchHit> seven = _searchEverything('wifi 7');
      expect(seven.any((SearchHit h) => h.title.contains('Wi-Fi 7')), isTrue);
      // A single word keeps the plain rule: no hit that only matches because
      // a hyphen was ignored.
      for (final SearchHit h in _searchEverything('wifi')) {
        final String hay = <String>[
          h.title,
          h.tool?.tool.description ?? '',
          h.resource?.summary ?? '',
          h.resource?.description ?? '',
          h.glossaryTerm?.definition ?? '',
          h.guideSection?.body ?? '',
          ...?h.tool?.tool.keywords,
          ...?h.resource?.tags,
        ].join('\n').toLowerCase();
        final bool help = h.tool?.matchedOn == ToolMatchField.help;
        expect(hay.contains('wifi') || help || h.resource != null, isTrue);
      }
    });

    for (final MapEntry<String, List<String>> e in <String, List<String>>{
      'latency': <String>['tool', 'resource', 'glossary'],
      'RSSI': <String>['tool', 'glossary'],
      'roaming': <String>[
        'tool',
        'resource',
        'glossary',
        'auth-glossary',
        'guide',
      ],
      'DFS': <String>['tool', 'glossary'],
      'MCS': <String>['tool', 'resource', 'glossary', 'guide'],
      '802.1X': <String>['tool', 'resource', 'auth-glossary'],
    }.entries) {
      test('"${e.key}" is found in ${e.value.join(', ')}', () {
        expect(sourcesOf(_searchEverything(e.key)), containsAll(e.value));
      });
    }

    test(
      '"bufferbloat" still sorts title matches first, across all sources',
      () {
        final List<SearchHit> hits = _searchEverything('bufferbloat');
        final int lastTitle = hits.lastIndexWhere(
          (SearchHit h) => h.titleMatch,
        );
        final int firstOther = hits.indexWhere((SearchHit h) => !h.titleMatch);
        expect(lastTitle, greaterThanOrEqualTo(0));
        if (firstOther >= 0) expect(lastTitle, lessThan(firstOther));
      },
    );

    test('a hit found only in a tool\'s help text is listed, and last', () {
      final List<SearchHit> hits = _searchEverything('arrl');
      final Iterable<SearchHit> helpOnly = hits.where(
        (SearchHit h) => h.tool?.matchedOn == ToolMatchField.help,
      );
      expect(helpOnly, isNotEmpty);
      for (final SearchHit h in helpOnly) {
        expect(
          hits.indexOf(h),
          greaterThan(
            hits.lastIndexWhere(
              (SearchHit x) => x.tool?.matchedOn == ToolMatchField.title,
            ),
          ),
        );
      }
    });
  });
}
