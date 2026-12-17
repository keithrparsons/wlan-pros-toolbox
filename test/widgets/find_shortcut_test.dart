// Command-F (Control-F off the Mac) finds: it focuses the search field on the
// screen in front, or opens Search when that screen has none.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wlan_pros_toolbox/widgets/find_shortcut.dart';

void main() {
  late int opened;

  setUp(() => opened = 0);

  Widget app(Widget home) => MaterialApp(
    builder: (BuildContext context, Widget? child) =>
        FindShortcuts(onOpenSearch: () => opened++, child: child!),
    home: home,
  );

  Widget screenWithField() => Scaffold(
    body: Column(
      children: <Widget>[
        const TextField(key: Key('other')),
        FindTarget(
          builder: (BuildContext context, FocusNode node) =>
              TextField(key: const Key('search'), focusNode: node),
        ),
      ],
    ),
  );

  bool searchFocused(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('search'), skipOffstage: false))
      .focusNode!
      .hasFocus;

  Future<void> pressFind(WidgetTester tester) async {
    final bool mac =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final LogicalKeyboardKey modifier = mac
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(modifier);
    await tester.pump();
  }

  testWidgets(
    'focuses the search field on the screen in front',
    (WidgetTester tester) async {
      await tester.pumpWidget(app(screenWithField()));
      await tester.tap(find.byKey(const Key('other')));
      await tester.pump();

      await pressFind(tester);

      expect(searchFocused(tester), isTrue);
      expect(opened, 0);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'opens Search when the screen has no search field',
    (WidgetTester tester) async {
      await tester.pumpWidget(app(const Scaffold(body: TextField())));
      await tester.tap(find.byType(TextField));
      await tester.pump();

      await pressFind(tester);

      expect(opened, 1);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'ignores a search field on a screen underneath',
    (WidgetTester tester) async {
      await tester.pumpWidget(app(screenWithField()));
      final NavigatorState nav = tester.state(find.byType(Navigator));
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: TextField(key: Key('top'))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('top')));
      await tester.pump();

      await pressFind(tester);

      expect(opened, 1);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'ignores a field in a nested pane that a root route covers',
    (WidgetTester tester) async {
      // The wide category layout hosts tools in a nested Navigator.
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => screenWithField()),
            ),
          ),
        ),
      );
      final NavigatorState root = tester.state(find.byType(Navigator).first);
      root.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: TextField(key: Key('top'))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('top')));
      await tester.pump();

      await pressFind(tester);

      expect(searchFocused(tester), isFalse);
      expect(opened, 1);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'does nothing while a dialog is open',
    (WidgetTester tester) async {
      await tester.pumpWidget(app(screenWithField()));
      showDialog<void>(
        context: tester.element(find.byKey(const Key('other'))),
        builder: (_) =>
            const AlertDialog(content: TextField(key: Key('dialog'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dialog')));
      await tester.pump();

      await pressFind(tester);

      expect(searchFocused(tester), isFalse);
      expect(opened, 0);
    },
    variant: TargetPlatformVariant.desktop(),
  );
}
