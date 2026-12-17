// Makes every url_launcher launch report failure, as on a device with no app
// to handle the link. Without a handler the test host answers "launched".

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void failUrlLaunches() {
  const MethodChannel channel = MethodChannel('plugins.flutter.io/url_launcher');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (MethodCall call) async => false);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}
