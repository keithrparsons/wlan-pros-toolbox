@Tags(['capture'])
library;

// Before-and-after pictures for the "professional, not vibe-coded" pass
// (16 DEC 2026): the stock Material controls the theme did not yet style
// (Slider, Switch, SwitchListTile, Tooltip, SnackBar), drawn under the app's
// real AppTheme in dark and light, plus two real tool screens that use them.
//
// Renders and asserts always; writes PNGs only with WRITE_FIGURES=1, into
// PRO_LOOK_OUT (default build/pro_look). Run the same file before and after
// a theme change and compare the two folders.
//
//   WRITE_FIGURES=1 PRO_LOOK_OUT=/abs/dir flutter test --tags capture \
//     test/pro_look/capture_pro_look_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wlan_pros_toolbox/screens/tools/calculators/fourier_fft_screen.dart';
import 'package:wlan_pros_toolbox/theme/app_tokens.dart';
import 'package:wlan_pros_toolbox/widgets/app_copy_button.dart';
import 'package:wlan_pros_toolbox/screens/tools/calculators/room_propagation_screen.dart';
import 'package:wlan_pros_toolbox/theme/app_theme.dart';

import '../support/figure_write_gate.dart';

const double kWidth = 360;
const double kHeight = 640;
const double kRatio = 3.0;

/// Tool screens are tall, so their sliders and switches are in the frame.
const double kToolHeight = 2000;

String get kOutDir => Platform.environment['PRO_LOOK_OUT'] ?? 'build/pro_look';

final GlobalKey _captureKey = GlobalKey();
final GlobalKey<TooltipState> _tooltipKey = GlobalKey<TooltipState>();
final GlobalKey<ScaffoldMessengerState> _messengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() {
  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('dark', AppTheme.dark()),
    ('light', AppTheme.light()),
  ]) {
    testWidgets('controls sheet, $name', (WidgetTester tester) async {
      await _capture(tester, 'controls-$name', theme, const _ControlsSheet());
    });

    testWidgets('snackbar, $name', (WidgetTester tester) async {
      await _capture(tester, 'snackbar-$name', theme, const _ControlsSheet(),
          drive: (WidgetTester tester) async {
        _messengerKey.currentState!
            .showSnackBar(
                const SnackBar(content: Text('Could not open a maps app.')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      });
    });

    testWidgets('copy button confirm, $name', (WidgetTester tester) async {
      await _capture(
        tester,
        'copy-button-$name',
        theme,
        Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Wrap(spacing: AppSpacing.xs, children: const <Widget>[
                AppCopyButton(
                    text: '40.7608,-111.8910',
                    label: 'Copy lat,long',
                    icon: Icons.copy,
                    copiedAnnouncement: 'Coordinates copied'),
                AppCopyButton(
                    text: 'https://maps.example/?q=40.7608,-111.8910',
                    label: 'Copy map link',
                    icon: Icons.link,
                    copiedAnnouncement: 'Map link copied'),
              ]),
            ),
          ),
        ),
        height: 160,
        drive: (WidgetTester tester) async {
          // No platform under test: answer the clipboard and announcement calls.
          final TestDefaultBinaryMessenger messenger =
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
          messenger.setMockMethodCallHandler(
              SystemChannels.platform, (MethodCall call) async => null);
          messenger.setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility, (Object? message) async => null);
          addTearDown(() {
            messenger.setMockMethodCallHandler(SystemChannels.platform, null);
            messenger.setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility, null);
          });
          await tester.tap(find.text('Copy map link'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        },
      );
    });

    testWidgets('fourier tool, $name', (WidgetTester tester) async {
      await _capture(tester, 'fourier-$name', theme, const FourierFftScreen(),
          height: kToolHeight);
    });

    testWidgets('room propagation tool, $name', (WidgetTester tester) async {
      await _capture(
          tester, 'room-propagation-$name', theme, const RoomPropagationScreen(),
          height: kToolHeight);
    });
  }
}

class _ControlsSheet extends StatefulWidget {
  const _ControlsSheet();

  @override
  State<_ControlsSheet> createState() => _ControlsSheetState();
}

class _ControlsSheetState extends State<_ControlsSheet> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controls')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Text('Slider'),
          Slider(value: 0.4, onChanged: (_) {}),
          Slider(value: 6, min: 0, max: 10, divisions: 10, onChanged: (_) {}),
          const Slider(value: 0.6, onChanged: null),
          const SizedBox(height: 16),
          const Text('Switch'),
          Row(children: <Widget>[
            Switch(value: true, onChanged: (_) {}),
            Switch(value: false, onChanged: (_) {}),
            const Switch(value: true, onChanged: null),
          ]),
          SwitchListTile(
            title: const Text('Show hidden networks'),
            value: true,
            onChanged: (_) {},
          ),
          const SizedBox(height: 16),
          Tooltip(
            key: _tooltipKey,
            message: 'Effective isotropic radiated power',
            triggerMode: TooltipTriggerMode.manual,
            child: const Text('Tooltip anchor'),
          ),
        ],
      ),
    );
  }
}

Future<void> _capture(
  WidgetTester tester,
  String id,
  ThemeData theme,
  Widget home, {
  double height = kHeight,
  Future<void> Function(WidgetTester tester)? drive,
}) async {
  // Tests draw shadows as solid black bands by default; the pictures show the
  // soft shadow the app draws.
  debugDisableShadows = false;
  await tester.binding.setSurfaceSize(Size(kWidth, height));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.view.physicalSize = Size(kWidth * kRatio, height * kRatio);
  tester.view.devicePixelRatio = kRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MediaQuery(
    data: MediaQueryData(
      size: Size(kWidth, height),
      devicePixelRatio: kRatio,
      textScaler: TextScaler.linear(1.0),
    ),
    child: RepaintBoundary(
      key: _captureKey,
      child: SizedBox(
        width: kWidth,
        height: height,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: theme,
          home: home,
        ),
      ),
    ),
  ));
  // Some tools animate without end, so pump a fixed second, not settle.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  _tooltipKey.currentState?.ensureTooltipVisible();
  await tester.pump(const Duration(milliseconds: 300));
  if (drive != null) await drive(tester);

  final RenderRepaintBoundary boundary =
      _captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: kRatio);
    final ByteData? bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (kWriteFigures) {
      Directory(kOutDir).createSync(recursive: true);
      File('$kOutDir/$id.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }
    image.dispose();
  });
  // Lets a copy button's confirm window close, so no timer outlives the test.
  await tester.pump(const Duration(seconds: 2));
  // Restored before the test ends: the binding checks debug flags then.
  debugDisableShadows = true;
}
