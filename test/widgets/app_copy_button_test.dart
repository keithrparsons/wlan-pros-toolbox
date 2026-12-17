// AppCopyButton: the labeled "Copy ..." button confirms in place (GL-003
// §8.16), the way AppCopyAction does in the AppBar: the glyph swaps to a check
// and the label to "Copied" for 1.5 s, a screen-reader announcement fires, and
// no SnackBar appears.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wlan_pros_toolbox/theme/app_theme.dart';
import 'package:wlan_pros_toolbox/widgets/app_copy_button.dart';

void main() {
  late String? clipboard;
  final List<String> announcements = <String>[];

  setUp(() {
    clipboard = null;
    announcements.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility,
            (Object? message) async {
      final Map<Object?, Object?> m = message! as Map<Object?, Object?>;
      if (m['type'] == 'announce') {
        announcements.add((m['data']! as Map<Object?, Object?>)['message']! as String);
      }
      return null;
    });
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: AppCopyButton(
            text: '40.7608,-111.8910',
            label: 'Copy lat,long',
            icon: Icons.copy,
            copiedAnnouncement: 'Coordinates copied',
          ),
        ),
      ));

  testWidgets('copies the text and confirms in place, with no SnackBar',
      (WidgetTester tester) async {
    await pump(tester);
    await tester.tap(find.text('Copy lat,long'));
    await tester.pump();

    expect(clipboard, '40.7608,-111.8910');
    expect(find.text('Copied'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(announcements, <String>['Coordinates copied']);
    await tester.pump(const Duration(milliseconds: 1600)); // close the window
  });

  testWidgets('reverts to its label after 1.5 s', (WidgetTester tester) async {
    await pump(tester);
    await tester.tap(find.text('Copy lat,long'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));

    expect(find.text('Copy lat,long'), findsOneWidget);
    expect(find.byIcon(Icons.copy), findsOneWidget);
  });
}
