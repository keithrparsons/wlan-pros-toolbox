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

List<EducationalResource> _shippedResources() =>
    EducationalResourcesService.fromJson(
      File('assets/data/educational_resources.json').readAsStringSync(),
    ).all;

List<GlossaryTerm> _shippedGlossary() => GlossaryService.fromJson(
  File('assets/data/glossary.json').readAsStringSync(),
).all;

void main() {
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
        for (final ToolSearchHit t in searchTools('bufferbloat')) t.tool.id,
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
}
