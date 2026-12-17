// Captures SemanticsService.sendAnnouncement text so a test can assert what a
// screen reader would hear, without a platform channel.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Starts recording announcements; the returned list fills as they arrive and
/// recording stops when the test ends.
List<String> recordAnnouncements() {
  final List<String> heard = <String>[];
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
    Object? message,
  ) async {
    final Map<Object?, Object?> m = message! as Map<Object?, Object?>;
    if (m['type'] == 'announce') {
      heard.add((m['data']! as Map<Object?, Object?>)['message']! as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      null,
    ),
  );
  return heard;
}
