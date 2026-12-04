// Widget tests for the global SearchScreen (Ticket 1, mockup 04).
//
// Covers: the empty-query hint, that typing renders the mono count line + result
// rows grouped with category source tags + a lime title highlight, the
// no-results state, and that tapping a live result navigates.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/favorites/my_tools_item.dart';
import 'package:wlan_pros_toolbox/screens/search_screen.dart';
import 'package:wlan_pros_toolbox/screens/tools/educational/educational_resource_detail_screen.dart';
import 'package:wlan_pros_toolbox/screens/tools/reference/wifi_glossary_screen.dart';
import 'package:wlan_pros_toolbox/services/educational/educational_resources_service.dart';
import 'package:wlan_pros_toolbox/services/glossary/glossary_service.dart';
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
    expect(find.text('Start typing to search all tools'), findsOneWidget);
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
    expect(find.textContaining('No tools match'), findsOneWidget);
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
}
