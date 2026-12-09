// Every user-facing statement of Nearby AP Scan's platforms names the platforms
// the code actually scans on.
//
// WHY: on 2026-12-08 the README still said the scan "runs on Android today"
// with Windows "planned", months after Windows joined
// ApScanService.wiredPlatforms (2026-09-06). The expected names come from that
// set, so ADDING a platform fails here until the wording follows. Removing one
// is NOT caught: the text may still name a platform the set has dropped.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/screens/tools/network/ap_scan_screen.dart';
import 'package:wlan_pros_toolbox/services/network/ap_scan_service.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';

void main() {
  final List<String> wiredNames = <String>[
    for (final String p in ApScanService.wiredPlatforms)
      ApScanService(platformOverride: p).platformName ??
          (throw StateError(
            'ApScanService.platformName has no display name for wired '
            'platform "$p". Add a case for it.',
          )),
  ];

  void expectNamesEveryWiredPlatform(String text, String where) {
    final String lower = text.toLowerCase();
    for (final String name in wiredNames) {
      expect(
        lower,
        contains(name.toLowerCase()),
        reason: '$where must name $name',
      );
    }
    expect(
      lower,
      isNot(contains('planned')),
      reason: '$where must not call a wired platform planned',
    );
  }

  test('README Nearby AP scan note names every wired platform', () {
    final String line = File('README.md').readAsLinesSync().singleWhere(
      (String l) => l.startsWith('- **Nearby AP scan**'),
    );
    expectNamesEveryWiredPlatform(line, 'README');
  });

  test('help entry names every wired platform', () {
    final Map<String, dynamic> help =
        (jsonDecode(File('assets/help/tool_help.json').readAsStringSync())
                as Map<String, dynamic>)['tools']
            as Map<String, dynamic>;
    final Map<String, dynamic> entry =
        help['nearby-ap-scan'] as Map<String, dynamic>;
    expectNamesEveryWiredPlatform(entry['purpose'] as String, 'help purpose');
    final String platformNote = (entry['fieldNotes'] as List<dynamic>)
        .cast<String>()
        .singleWhere((String n) => n.startsWith('RUNS ON'));
    expectNamesEveryWiredPlatform(platformNote, 'help platform field note');
  });

  test('field manual names every wired platform', () {
    final List<String> lines = File(
      'assets/guides/field-manual.md',
    ).readAsLinesSync();
    final int start = lines.indexOf('### Nearby AP Scan');
    final List<String> section = lines
        .skip(start + 1)
        .takeWhile((String l) => !l.startsWith('#'))
        .where((String l) => l.toLowerCase().contains('runs on'))
        .toList();
    expect(section, hasLength(2), reason: 'intro line and platform note');
    for (final String line in section) {
      expectNamesEveryWiredPlatform(line, 'field manual');
    }
  });

  testWidgets('unavailable card names every wired platform', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: ApScanScreen(service: ApScanService(platformOverride: 'linux')),
      ),
    );
    await tester.pumpAndSettle();

    final List<String> availability = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text t) => t.data ?? '')
        .where((String s) => s.toLowerCase().contains('available on'))
        .toList();
    expect(availability, hasLength(2), reason: 'heading and detail');
    for (final String text in availability) {
      expectNamesEveryWiredPlatform(text, 'unavailable card');
    }
  });
}
