// Mac-window renders of two slider-heavy tools, for the slider and switch
// before/after. Headless: the real screens at a desktop
// window size with the macOS platform and real shadows, not a screenshot of a
// running app (the app has no launch-to-screen option).
//
// WRITE_FIGURES=1 PRO_LOOK_OUT=<dir> flutter test --tags capture \
//   test/pro_look/capture_desktop_test.dart
@Tags(<String>['capture'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wlan_pros_toolbox/screens/tools/calculators/db_rules_screen.dart';
import 'package:wlan_pros_toolbox/screens/tools/calculators/fspl_simulator_screen.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';

import '../support/figure_write_gate.dart';

const Size kWindow = Size(1280, 860);
const double kRatio = 2;
final String kOutDir =
    Platform.environment['PRO_LOOK_OUT'] ?? 'build/pro_look_desktop';
final GlobalKey _captureKey = GlobalKey();

void main() {
  final Map<String, Widget> screens = <String, Widget>{
    'fspl-simulator': const FsplSimulatorScreen(),
    'db-rules': const DbRulesScreen(),
  };
  for (final (String mode, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    for (final MapEntry<String, Widget> screen in screens.entries) {
      testWidgets('${screen.key}, $mode', (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        debugDisableShadows = false;
        await tester.binding.setSurfaceSize(kWindow);
        tester.view.physicalSize = kWindow * kRatio;
        tester.view.devicePixelRatio = kRatio;
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(RepaintBoundary(
          key: _captureKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: screen.value,
          ),
        ));
        // Some tools animate without end, so pump a fixed second, not settle.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final RenderRepaintBoundary boundary = _captureKey.currentContext!
            .findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final ui.Image image = await boundary.toImage(pixelRatio: kRatio);
          final ByteData? bytes =
              await image.toByteData(format: ui.ImageByteFormat.png);
          if (kWriteFigures) {
            Directory(kOutDir).createSync(recursive: true);
            File('$kOutDir/${screen.key}-$mode.png')
                .writeAsBytesSync(bytes!.buffer.asUint8List());
          }
          image.dispose();
        });
        // Restored before the test ends: the binding checks debug flags then.
        debugDisableShadows = true;
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
