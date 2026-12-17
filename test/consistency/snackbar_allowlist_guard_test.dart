// A status message lives where the thing it reports is (GL-003 §8.16). A
// SnackBar is allowed only for a message with no on-screen home, and every one
// is listed here by name. A new SnackBar fails this test until it is added with
// a reason.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the two My Tools messages may call showSnackBar(', () {
    final Set<String> callers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .where((File f) => f.readAsStringSync().contains('showSnackBar('))
        .map((File f) => f.path)
        .toSet();

    expect(callers, <String>{
      // Add / Remove / Replace: Educational Resources rows show no My Tools mark.
      'lib/favorites/my_tools_actions.dart',
      // One-time hint fired from navigation; it belongs to no screen.
      'lib/favorites/my_tools_tip.dart',
    });
  });
}
