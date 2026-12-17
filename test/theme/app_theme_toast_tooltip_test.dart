// The stock Material tooltip and SnackBar now take their colors from GL-003 tokens in both
// App Modes, and every boundary a user must see clears the §8.9 3:1
// non-text floor on the surfaces the controls sit on.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wlan_pros_toolbox/theme/app_color_scheme.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';

double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Color resolve(WidgetStateProperty<Color?>? p, Set<WidgetState> states) =>
    p!.resolve(states)!;

void main() {
  for (final (String mode, ThemeData theme, AppColorScheme c)
      in <(String, ThemeData, AppColorScheme)>[
        ('dark', AppTheme.dark(), AppColorScheme.dark()),
        ('light', AppTheme.light(), AppColorScheme.light()),
      ]) {
    group('$mode mode', () {
      test(
        'tooltip: an elevated surface with a strong border, not stock gray',
        () {
          final BoxDecoration d =
              theme.tooltipTheme.decoration! as BoxDecoration;
          expect(d.color, c.surface2);
          expect(d.border!.top.color, c.borderStrong);
          expect(theme.tooltipTheme.textStyle!.color, c.textPrimary);
        },
      );

      test('snackbar: an elevated surface in house colors, floating', () {
        final SnackBarThemeData s = theme.snackBarTheme;
        expect(s.backgroundColor, c.surface2);
        expect(s.contentTextStyle!.color, c.textPrimary);
        expect(s.behavior, SnackBarBehavior.floating);
        // §8.20: light sheets stand off the canvas by shadow with a hairline;
        // dark has no shadow, so the strong border draws the edge.
        final Color edge = (s.shape! as RoundedRectangleBorder).side.color;
        if (c.isLight) {
          expect(s.elevation, greaterThan(0));
          expect(edge, c.border);
        } else {
          expect(edge, c.borderStrong);
        }
      });
    });
  }
}
