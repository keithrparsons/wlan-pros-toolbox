// Sliders and switches take their colors from GL-003 tokens in both App
// Modes, per the slider and switch spec (Iris, 16 DEC): no slider paints lime
// (§8.10), lime reaches a switch only through its on track, overlays are
// neutral (§8.3), and every boundary a user must see clears the §8.9 3:1
// floor on the surfaces the controls sit on.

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
      test('slider: the unfilled track is the interactive boundary, 3:1', () {
        final SliderThemeData s = theme.sliderTheme;
        expect(s.inactiveTrackColor, c.borderStrong);
        for (final Color surface in <Color>[c.surface0, c.surface1]) {
          expect(
            contrast(s.inactiveTrackColor!, surface),
            greaterThanOrEqualTo(3.0),
          );
        }
      });

      test('slider: ink, not lime (§8.10)', () {
        final SliderThemeData s = theme.sliderTheme;
        expect(s.activeTrackColor, c.textPrimary);
        expect(s.thumbColor, c.textPrimary);
        expect(s.valueIndicatorColor, c.textPrimary);
        expect(s.valueIndicatorTextStyle!.color, c.surface1);
        expect(s.activeTickMarkColor, c.surface1);
        expect(s.inactiveTickMarkColor, c.surface1);
        expect(s.overlayColor, c.textPrimary.withValues(alpha: 0.10));
        expect(
          contrast(s.activeTrackColor!, s.inactiveTrackColor!),
          greaterThanOrEqualTo(3.0),
        );
      });

      test('slider: disabled uses the paired disabled tokens', () {
        final SliderThemeData s = theme.sliderTheme;
        expect(s.disabledActiveTrackColor, c.textDisabled);
        expect(s.disabledThumbColor, c.textDisabled);
        expect(s.disabledInactiveTrackColor, c.disabledFill);
      });

      test('switch: off has a 3:1 outline and a visible thumb', () {
        final SwitchThemeData s = theme.switchTheme;
        final Color outline = resolve(s.trackOutlineColor, <WidgetState>{});
        expect(outline, c.borderStrong);
        expect(contrast(outline, c.surface1), greaterThanOrEqualTo(3.0));
        expect(resolve(s.thumbColor, <WidgetState>{}), c.textTertiary);
      });

      test('switch: on is the 3:1 switch lime with a card-colored thumb', () {
        final SwitchThemeData s = theme.switchTheme;
        const Set<WidgetState> on = <WidgetState>{WidgetState.selected};
        final Color track = resolve(s.trackColor, on);
        final Color thumb = resolve(s.thumbColor, on);
        expect(track, c.textAccent);
        expect(resolve(s.trackOutlineColor, on), c.textAccent);
        expect(thumb, c.surface1);
        expect(contrast(track, c.surface1), greaterThanOrEqualTo(3.0));
        expect(contrast(thumb, track), greaterThanOrEqualTo(3.0));
      });

      test('switch: hover and press overlays are neutral, not lime', () {
        final SwitchThemeData s = theme.switchTheme;
        expect(
          resolve(s.overlayColor, <WidgetState>{WidgetState.hovered}),
          c.textPrimary.withValues(alpha: 0.06),
        );
        expect(
          resolve(s.overlayColor, <WidgetState>{WidgetState.pressed}),
          c.textPrimary.withValues(alpha: 0.10),
        );
      });

      // GL-003 §8.3's ring is 2 pt textPrimary. The lime ring other controls
      // use would vanish on a switch that is on, whose track is lime.
      test('switch: keyboard focus draws the §8.3 ring, on or off', () {
        final SwitchThemeData s = theme.switchTheme;
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{WidgetState.focused},
          <WidgetState>{WidgetState.focused, WidgetState.selected},
        ]) {
          final Color ring = resolve(s.trackOutlineColor, states);
          expect(ring, c.textPrimary);
          // The ring is the track's outer edge, so it is read against the
          // card around it, and it must differ from the unfocused edge.
          expect(contrast(ring, c.surface1), greaterThanOrEqualTo(3.0));
          final Set<WidgetState> unfocused = states.difference(<WidgetState>{
            WidgetState.focused,
          });
          expect(ring, isNot(resolve(s.trackOutlineColor, unfocused)));
          expect(s.trackOutlineWidth!.resolve(states), 2.0);
        }
      });

      test('switch: disabled thumb clears 3:1 on its track', () {
        final SwitchThemeData s = theme.switchTheme;
        for (final Set<WidgetState> states in <Set<WidgetState>>[
          <WidgetState>{WidgetState.disabled},
          <WidgetState>{WidgetState.disabled, WidgetState.selected},
        ]) {
          final Color thumb = resolve(s.thumbColor, states);
          final Color track = resolve(s.trackColor, states);
          expect(thumb, c.textDisabled);
          expect(track, c.disabledFill);
          expect(contrast(thumb, track), greaterThanOrEqualTo(3.0));
          // The outline keeps a disabled switch's left and right readable.
          expect(resolve(s.trackOutlineColor, states), c.textDisabled);
        }
      });
    });
  }
}
