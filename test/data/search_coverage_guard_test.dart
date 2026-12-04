// DRIFT GUARD (4 DEC 2026): everything a user can reach is in the whole-app
// search, taken from the content itself, so a new page is found without anyone
// remembering to add it to a list.
//
// Frank Borsik searched "bufferbloat" and found two tools while the Educational
// Resources pages on it were not in the results. The fix is only as good as its
// coverage, so these tests walk the real content: every Educational Resources
// entry, every Wireless and Authentication Glossary term, every tool in the
// catalog and every User Guide section must come back when searched by its own
// name. A page that cannot be found by its own title fails here.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/data/tool_catalog.dart';
import 'package:wlan_pros_toolbox/data/tool_search.dart';
import 'package:wlan_pros_toolbox/favorites/my_tools_item.dart';
import 'package:wlan_pros_toolbox/screens/guides/guide_reader_screen.dart';
import 'package:wlan_pros_toolbox/services/educational/educational_resources_service.dart';
import 'package:wlan_pros_toolbox/services/glossary/glossary_service.dart';
import 'package:wlan_pros_toolbox/services/guides/guide_sections.dart';

void main() {
  final EducationalResourcesService resourcesService =
      EducationalResourcesService.fromJson(
        File('assets/data/educational_resources.json').readAsStringSync(),
      );
  final List<GlossaryTerm> glossary = GlossaryService.fromJson(
    File('assets/data/glossary.json').readAsStringSync(),
  ).all;
  final List<GlossaryTerm> auth = GlossaryService.fromJson(
    File('assets/data/wifi_auth_glossary.json').readAsStringSync(),
  ).all;
  final List<GuideSection> guide = parseGuideSections(
    File('assets/guides/user-guide.md').readAsStringSync(),
  );

  List<SearchHit> run(String q) => searchAll(
    q,
    resources: resourcesService.all,
    glossary: glossary,
    authGlossary: auth,
    guideSections: guide,
  );

  test('the search reads the same resource list the Educational Resources '
      'screen shows, whole', () {
    MyToolsResources.instance.use(resourcesService.all);
    addTearDown(MyToolsResources.instance.reset);
    expect(MyToolsResources.instance.all.length, resourcesService.all.length);
    expect(resourcesService.all.length, greaterThanOrEqualTo(51));
  });

  test('every Educational Resources entry is found by its own title', () {
    for (final EducationalResource r in resourcesService.all) {
      final bool found = run(
        r.title,
      ).any((SearchHit h) => h.resource?.id == r.id && h.titleMatch);
      expect(found, isTrue, reason: 'resource "${r.id}" ("${r.title}")');
    }
  });

  test('every Educational Resources entry is found by each of its tags', () {
    for (final EducationalResource r in resourcesService.all) {
      for (final String tag in r.tags) {
        final bool found = run(
          tag,
        ).any((SearchHit h) => h.resource?.id == r.id);
        expect(found, isTrue, reason: 'resource "${r.id}", tag "$tag"');
      }
    }
  });

  test('every Wireless Glossary term is found by its own name', () {
    for (final GlossaryTerm t in glossary) {
      final bool found = run(t.term).any(
        (SearchHit h) =>
            h.glossaryTerm?.id == t.id &&
            h.glossaryKind == GlossaryKind.wireless,
      );
      expect(found, isTrue, reason: 'glossary term "${t.id}"');
    }
  });

  test('every Authentication Glossary term is found by its own name', () {
    for (final GlossaryTerm t in auth) {
      final bool found = run(t.term).any(
        (SearchHit h) =>
            h.glossaryTerm?.id == t.id &&
            h.glossaryKind == GlossaryKind.authentication,
      );
      expect(found, isTrue, reason: 'authentication term "${t.id}"');
    }
  });

  test('every tool in the catalog is found by its own title', () {
    for (final ToolCategory c in kToolCategories) {
      for (final ToolEntry t in c.tools) {
        final bool found = run(
          t.title,
        ).any((SearchHit h) => h.tool?.tool.id == t.id);
        expect(found, isTrue, reason: 'tool "${t.id}" ("${t.title}")');
      }
    }
  });

  test('every User Guide section is found by its own heading', () {
    expect(guide, isNotEmpty);
    for (final GuideSection s in guide) {
      final bool found = run(
        s.heading,
      ).any((SearchHit h) => h.guideSection?.heading == s.heading);
      expect(found, isTrue, reason: 'guide section "${s.heading}"');
    }
  });

  test('the Field Manual is a search entry that opens the manual', () {
    final List<SearchHit> hits = searchAll(
      'field manual',
      resources: resourcesService.all,
      guideSections: <GuideSection>[kFieldManualSection, ...guide],
    );
    final SearchHit manual = hits.firstWhere(
      (SearchHit h) => h.guideSection?.assetPath == kFieldManualAsset,
    );
    expect(manual.titleMatch, isTrue);
    expect(manual.guideSection!.guideTitle, 'Field Manual');
    expect(
      File(kFieldManualAsset).existsSync(),
      isTrue,
      reason: 'the entry must point at a bundled guide',
    );
  });

  test('the User Guide describes what the search covers, and the search '
      'covers each thing it names (help and search agree)', () {
    final GuideSection about = guide.firstWhere(
      (GuideSection s) => s.heading == 'Search: find anything in the app',
    );
    final String text = about.body.toLowerCase();
    for (final String named in <String>[
      'every tool',
      'help for every tool',
      'educational resources',
      'both glossaries',
      'this guide',
      'matches in help',
    ]) {
      expect(text, contains(named), reason: 'the guide names "$named"');
    }
    // And the code really does search each of them.
    expect(run('bufferbloat').any((SearchHit h) => h.resource != null), isTrue);
    expect(
      run(
        'eap-tls',
      ).any((SearchHit h) => h.glossaryKind == GlossaryKind.authentication),
      isTrue,
    );
    expect(
      run(
        'roaming',
      ).any((SearchHit h) => h.glossaryKind == GlossaryKind.wireless),
      isTrue,
    );
    expect(run('roads').any((SearchHit h) => h.guideSection != null), isTrue);
  });
}
