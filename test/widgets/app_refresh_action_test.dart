// AppRefreshAction: the AppBar Refresh confirms like AppCopyAction (GL-003
// §8.16): glyph swap for 1500 ms, label flip, one announcement per tap.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/theme/app_color_scheme.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';
import 'package:wlan_pros_toolbox/theme/app_tokens.dart';
import 'package:wlan_pros_toolbox/widgets/app_refresh_action.dart';

void main() {
  final List<String> announcements = <String>[];
  RefreshOutcome outcome = RefreshOutcome.updated;
  int refreshes = 0;

  setUp(() {
    announcements.clear();
    outcome = RefreshOutcome.updated;
    refreshes = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
          Object? message,
        ) async {
          final Map<Object?, Object?> m = message! as Map<Object?, Object?>;
          if (m['type'] == 'announce') {
            announcements.add(
              (m['data']! as Map<Object?, Object?>)['message']! as String,
            );
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        );
  });

  Future<void> pump(
    WidgetTester tester, {
    bool loading = false,
    bool reduceMotion = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(
        appBar: AppBar(
          actions: <Widget>[
            AppRefreshAction(
              loading: loading,
              idleLabel: 'Refresh Wi-Fi information',
              updatedLabel: 'Wi-Fi information updated',
              declinedLabel: 'Fresh scan declined: showing the last scan',
              onRefresh: () async {
                refreshes++;
                return outcome;
              },
            ),
          ],
        ),
      ),
    ),
  );

  Color iconColor(WidgetTester tester, IconData icon) =>
      tester.widget<Icon>(find.byIcon(icon)).color!;

  testWidgets('idle: refresh glyph and the idle label', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pump(tester);

    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.bySemanticsLabel('Refresh Wi-Fi information'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('loading: a spinner replaces the button', (tester) async {
    await pump(tester, loading: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('updated: check in statusSuccess, label flips, one announcement, '
      'reverts after 1500 ms', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pump(tester);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(AppMotion.fast);

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      iconColor(tester, Icons.check),
      tester.element(find.byType(AppRefreshAction)).colors.statusSuccess,
    );
    expect(find.bySemanticsLabel('Wi-Fi information updated'), findsOneWidget);
    expect(announcements, <String>['Wi-Fi information updated']);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.bySemanticsLabel('Refresh Wi-Fi information'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('declined: history in textSecondary and the declined words', (
    tester,
  ) async {
    outcome = RefreshOutcome.declined;
    await pump(tester);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(AppMotion.fast);

    expect(
      iconColor(tester, Icons.history),
      tester.element(find.byType(AppRefreshAction)).colors.textSecondary,
    );
    expect(announcements, <String>[
      'Fresh scan declined: showing the last scan',
    ]);
    await tester.pump(const Duration(milliseconds: 1500));
  });

  testWidgets('failed: no swap and no announcement', (tester) async {
    outcome = RefreshOutcome.failed;
    await pump(tester);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(AppMotion.fast);

    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(announcements, isEmpty);
  });

  testWidgets('re-tap inside the window restarts it and announces again', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.tap(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 1000));

    expect(refreshes, 2);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(announcements, hasLength(2));

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  testWidgets('reduced motion collapses the cross-fade to zero', (
    tester,
  ) async {
    await pump(tester, reduceMotion: true);

    expect(
      tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
      Duration.zero,
    );
  });
}
