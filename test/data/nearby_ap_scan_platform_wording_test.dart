// Every user-facing statement of Nearby AP Scan's platforms names the platforms
// the code actually scans on.
//
// WHY: on 2026-12-08 the README still said the scan "runs on Android today"
// with Windows "planned", months after Windows joined
// ApScanService.wiredPlatforms (2026-09-06). The expected names come from that
// set, so adding or removing a platform fails here until the wording follows.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/services/network/ap_scan_service.dart';

void main() {
  final List<String> wiredNames = <String>[
    for (final String p in ApScanService.wiredPlatforms)
      ApScanService(platformOverride: p).platformName!,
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
    expectNamesEveryWiredPlatform(
      (entry['fieldNotes'] as List<dynamic>).first as String,
      'help first field note',
    );
  });
}
