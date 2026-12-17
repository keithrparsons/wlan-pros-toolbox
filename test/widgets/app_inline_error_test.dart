import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wlan_pros_toolbox/theme/app_color_scheme.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';
import 'package:wlan_pros_toolbox/theme/app_tokens.dart';
import 'package:wlan_pros_toolbox/widgets/app_inline_error.dart';

void main() {
  testWidgets('shows the message beside an error glyph in a danger border', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: AppInlineError(message: 'Could not open')),
      ),
    );

    expect(find.text('Could not open'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);

    final BuildContext context = tester.element(find.byType(AppInlineError));
    final BoxDecoration box =
        tester.widget<Container>(find.byType(Container).first).decoration!
            as BoxDecoration;
    expect(box.color, context.colors.surface1);
    expect(box.borderRadius, BorderRadius.circular(AppRadius.card));
    expect(
      (box.border! as Border).top.color,
      context.colors.statusDanger,
    );
  });
}
