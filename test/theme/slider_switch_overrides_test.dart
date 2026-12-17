// Sliders and switches take their colors from the theme alone
// (app_theme.dart, GL-003 §8.9). A screen that passes its own colors keeps the
// faint pre-theme track or a lime thumb on a lime track, so none may.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const List<String> _controls = <String>[
  'Slider',
  'Slider.adaptive',
  'RangeSlider',
  'Switch',
  'Switch.adaptive',
  'SwitchListTile',
  'SwitchListTile.adaptive',
];

final RegExp _colorArgument = RegExp(
  r'\b(activeColor|inactiveColor|secondaryActiveColor|thumbColor|'
  r'activeThumbColor|inactiveThumbColor|activeTrackColor|inactiveTrackColor|'
  r'trackColor|trackOutlineColor)\s*:',
);

/// The text of the call's own arguments, with nested calls blanked out.
String _topLevelArguments(String source, int openParen) {
  final StringBuffer top = StringBuffer();
  int depth = 0;
  for (int i = openParen; i < source.length; i++) {
    final String char = source[i];
    if (char == '(') {
      depth++;
      if (depth == 1) continue;
    } else if (char == ')') {
      depth--;
      if (depth == 0) break;
    }
    top.write(depth == 1 ? char : ' ');
  }
  return top.toString();
}

void main() {
  test('no screen passes its own slider or switch colors', () {
    final RegExp call = RegExp(
      '(?<![A-Za-z_.])(${_controls.map(RegExp.escape).join('|')})\\(',
    );
    final List<String> found = <String>[];
    final Iterable<File> files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .where((File f) => !f.path.startsWith('lib/theme/'));
    for (final File file in files) {
      final String source = file.readAsStringSync();
      for (final RegExpMatch match in call.allMatches(source)) {
        final String arguments = _topLevelArguments(source, match.end - 1);
        for (final RegExpMatch color in _colorArgument.allMatches(arguments)) {
          final int line =
              '\n'.allMatches(source.substring(0, match.end)).length + 1;
          found.add('${file.path}:$line ${match[1]} ${color[1]}');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
