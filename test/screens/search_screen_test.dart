// Widget tests for the global SearchScreen (Ticket 1, mockup 04).
//
// Covers: the empty-query hint, that typing renders the mono count line + result
// rows grouped with category source tags + a lime title highlight, the
// no-results state, and that tapping a live result navigates.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/favorites/my_tools_item.dart';
import 'package:wlan_pros_toolbox/screens/guides/guide_reader_screen.dart';
import 'package:wlan_pros_toolbox/screens/search_screen.dart';
import 'package:wlan_pros_toolbox/screens/tools/educational/educational_resource_detail_screen.dart';
import 'package:wlan_pros_toolbox/screens/tools/educational/educational_resources_screen.dart'
    show kEducationalResourcesAsset;
import 'package:wlan_pros_toolbox/screens/tools/reference/wifi_glossary_screen.dart';
import 'package:wlan_pros_toolbox/services/educational/educational_resources_service.dart';
import 'package:wlan_pros_toolbox/services/glossary/glossary_service.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help.dart';
import 'package:wlan_pros_toolbox/services/help/tool_help_loader.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';
import 'package:wlan_pros_toolbox/widgets/content_type_chip.dart';
import 'package:wlan_pros_toolbox/widgets/tool_row.dart';

Widget _harness({Map<String, WidgetBuilder>? routes}) => MaterialApp(
  theme: AppTheme.dark(),
  home: const SearchScreen(),
  routes: routes ?? <String, WidgetBuilder>{},
);

void main() {
  testWidgets(
    'the clear-search button exposes an accessible NAME, not just a tooltip '
    '(WCAG 2.2 AA SC 4.1.2)',
    (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(_harness());
      // The clear affordance only renders once the field has text.
      await tester.enterText(find.byType(TextField), 'channel');
      await tester.pump();

      // `tooltip:` maps to AXHelp, not AXTitle, so without the explicit
      // Semantics label this icon-only button reads as `label="" button=true`.
      // Removing that label (the mutation) drops this node → red.
      expect(find.bySemanticsLabel('Clear search'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Clear search')),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          label: 'Clear search',
        ),
        reason: 'the clear button must read as a named, ENABLED button to AT',
      );

      handle.dispose();
    },
  );

  testWidgets('empty query shows the start-typing hint', (tester) async {
    await tester.pumpWidget(_harness());
    await tester.pump();
    expect(
      find.text('Start typing to search the whole Toolbox'),
      findsOneWidget,
    );
    expect(find.byType(ToolRow), findsNothing);
  });

  testWidgets('typing renders the count line and result rows', (tester) async {
    await tester.pumpWidget(_harness());
    await tester.enterText(find.byType(TextField), 'channel');
    await tester.pump();

    // The "N results across M categories" count line.
    expect(find.textContaining('results across'), findsOneWidget);
    // At least a few result rows.
    expect(find.byType(ToolRow), findsWidgets);
    // Each result row carries a neutral source tag chip.
    expect(find.byType(ContentTypeChip), findsWidgets);
  });

  testWidgets('a matched term is highlighted (Text.rich) in a result title', (
    tester,
  ) async {
    await tester.pumpWidget(_harness());
    await tester.enterText(find.byType(TextField), 'channel');
    await tester.pump();
    // The highlight is rendered via Text.rich / RichText spans.
    expect(find.byType(RichText), findsWidgets);
  });

  testWidgets('a no-match query shows the no-results state', (tester) async {
    await tester.pumpWidget(_harness());
    await tester.enterText(find.byType(TextField), 'zzzznotarealterm');
    await tester.pump();
    expect(
      find.textContaining('Nothing in the Toolbox matches'),
      findsOneWidget,
    );
    expect(find.byType(ToolRow), findsNothing);
  });

  testWidgets('tapping a live result navigates to its route', (tester) async {
    bool navigated = false;
    await tester.pumpWidget(
      _harness(
        routes: <String, WidgetBuilder>{
          '/tools/fspl': (_) {
            navigated = true;
            return const Scaffold(body: Text('FSPL screen'));
          },
        },
      ),
    );
    // "fspl" matches the Free Space Path Loss tool by keyword/title.
    await tester.enterText(find.byType(TextField), 'free space path');
    await tester.pump();

    final Finder row = find.byType(ToolRow).first;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(navigated, isTrue);
  });

  group('Educational Resources in the main search (3 DEC 2026)', () {
    setUp(() {
      MyToolsResources.instance.use(
        EducationalResourcesService.fromJson(
          File('assets/data/educational_resources.json').readAsStringSync(),
        ).all,
      );
    });
    tearDown(MyToolsResources.instance.reset);

    testWidgets(
      '"bufferbloat" lists the resources, tagged with where they live',
      (tester) async {
        await tester.pumpWidget(_harness());
        await tester.enterText(find.byType(TextField), 'bufferbloat');
        await tester.pump();

        for (final String title in <String>[
          'Bufferbloat: Latency Under Load (bufferbloat.net)',
          'LibreQoS Bufferbloat Test',
          'Waveform Bufferbloat Test',
        ]) {
          await tester.scrollUntilVisible(
            find.textContaining(title, findRichText: true),
            200,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(
            find.textContaining(title, findRichText: true),
            findsOneWidget,
          );
        }
        expect(find.text('Educational Resources'), findsWidgets);
      },
    );

    testWidgets(
      'a resource hit is announced with its source tag, not hidden badges',
      (tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await tester.pumpWidget(_harness());
        await tester.enterText(find.byType(TextField), 'waveform bufferbloat');
        await tester.pump();

        final String label = tester
            .getSemantics(
              find.byKey(
                const ValueKey<String>(
                  'search-resource-waveform-bufferbloat-test',
                ),
              ),
            )
            .label;
        expect(label, contains('Educational Resources'));
        // The cost and level badges are not drawn in search results, so a
        // screen reader must not hear them either.
        expect(label, isNot(contains('Free')));
        expect(label, isNot(contains('Beginner')));
        semantics.dispose();
      },
    );

    testWidgets('tapping a resource hit opens its detail page', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.enterText(find.byType(TextField), 'waveform bufferbloat');
      await tester.pump();

      await tester.tap(
        find.textContaining('Waveform Bufferbloat Test', findRichText: true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EducationalResourceDetailScreen), findsOneWidget);
    });
  });

  group('Wireless Glossary in the main search (3 DEC 2026, phase 2)', () {
    final GlossaryService glossary = GlossaryService.fromJson(
      File('assets/data/glossary.json').readAsStringSync(),
    );
    Widget harness() => MaterialApp(
      theme: AppTheme.dark(),
      home: SearchScreen(glossary: glossary),
    );

    testWidgets(
      '"bufferbloat" lists the glossary term, tagged Wireless Glossary',
      (tester) async {
        await tester.pumpWidget(harness());
        await tester.enterText(find.byType(TextField), 'bufferbloat');
        await tester.pump();

        final Finder row = find.byKey(
          const ValueKey<String>('search-glossary-bufferbloat'),
        );
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text('Wireless Glossary')),
          findsOneWidget,
        );
      },
    );

    testWidgets('tapping it opens the glossary filtered to that term', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.enterText(find.byType(TextField), 'bufferbloat');
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey<String>('search-glossary-bufferbloat')),
      );
      // Not pumpAndSettle: the glossary screen's asset-load spinner never
      // settles under the test clock.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final WifiGlossaryScreen screen = tester.widget(
        find.byType(WifiGlossaryScreen),
      );
      expect(screen.initialQuery, 'Bufferbloat');
    });
  });

  group('The whole Toolbox in the main search (4 DEC 2026)', () {
    final GlossaryService auth = GlossaryService.fromJson(
      File('assets/data/wifi_auth_glossary.json').readAsStringSync(),
    );
    final String guide = File('assets/guides/user-guide.md').readAsStringSync();
    Widget harness() => MaterialApp(
      theme: AppTheme.dark(),
      home: SearchScreen(authGlossary: auth, guideMarkdown: guide),
    );

    testWidgets('the field and the hint say the search covers the Toolbox', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      final TextField field = tester.widget(find.byType(TextField));
      expect(field.decoration?.hintText, kSearchHint);
      expect(kSearchHint, 'Search the Toolbox…');
    });

    testWidgets('an Authentication Glossary term is listed and opens that '
        'glossary filtered to it', (tester) async {
      await tester.pumpWidget(harness());
      await tester.enterText(find.byType(TextField), 'eap-tls');
      await tester.pump();

      final Finder row = find.byWidgetPredicate(
        (Widget w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'search-auth-glossary-',
            ),
      );
      expect(row, findsWidgets);
      expect(
        find.descendant(
          of: row.first,
          matching: find.text('Wi-Fi Authentication Glossary'),
        ),
        findsOneWidget,
      );
      await tester.tap(row.first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final WifiGlossaryScreen screen = tester.widget(
        find.byType(WifiGlossaryScreen),
      );
      expect(screen.assetPath, kWifiAuthGlossaryAsset);
      expect(screen.title, 'Wi-Fi Authentication Glossary');
      expect(screen.initialQuery, isNotEmpty);
    });

    testWidgets('a User Guide section is listed and opens the guide at that '
        'section', (tester) async {
      await tester.pumpWidget(harness());
      await tester.enterText(find.byType(TextField), 'roads');
      await tester.pump();

      final Finder row = find.byKey(
        const ValueKey<String>('search-guide-Think of it as roads'),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(kUserGuideLabel)),
        findsOneWidget,
      );
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final GuideReaderScreen screen = tester.widget(
        find.byType(GuideReaderScreen),
      );
      expect(screen.assetPath, kUserGuideAsset);
      expect(screen.initialHeadingAnchor, 'Think of it as roads');
    });

    testWidgets('"field manual" lists the manual and opens it', (tester) async {
      await tester.pumpWidget(harness());
      await tester.enterText(find.byType(TextField), 'field manual');
      await tester.pump();
      final Finder row = find.byKey(
        const ValueKey<String>('search-guide-Field Manual'),
      );
      expect(row, findsOneWidget);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final GuideReaderScreen screen = tester.widget(
        find.byType(GuideReaderScreen),
      );
      expect(screen.assetPath, kFieldManualAsset);
      expect(screen.title, 'Field Manual');
    });

    testWidgets('a tool found only in its help text says "matches in help"', (
      tester,
    ) async {
      ToolHelpLoader.debugSetStore(
        ToolHelpStore.fromJson(
          File('assets/help/tool_help.json').readAsStringSync(),
        ),
      );
      addTearDown(() => ToolHelpLoader.debugSetStore(null));
      await tester.pumpWidget(harness());
      await tester.enterText(find.byType(TextField), 'arrl');
      await tester.pump();
      expect(find.text('matches in help'), findsWidgets);
    });

    testWidgets('a failed start-up read of the resources is retried here, '
        'so they are still searchable', (tester) async {
      MyToolsResources.instance.reset();
      addTearDown(MyToolsResources.instance.reset);
      // The bundle caches its first read of an asset, and an earlier test in
      // this file may have started that read inside its own fake clock.
      rootBundle.evict(kEducationalResourcesAsset);
      await tester.pumpWidget(harness());
      // Let the asset read started in initState finish.
      for (int i = 0; i < 5 && !MyToolsResources.instance.isLoaded; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
      }
      expect(MyToolsResources.instance.isLoaded, isTrue);
      await tester.enterText(find.byType(TextField), 'waveform bufferbloat');
      await tester.pump();
      expect(
        find.byKey(
          const ValueKey<String>('search-resource-waveform-bufferbloat-test'),
        ),
        findsOneWidget,
      );
    });
  });
}
