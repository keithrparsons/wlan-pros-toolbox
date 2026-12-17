import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

// A screen reader's double-tap (TalkBack ACTION_CLICK) arrives as a semantics
// tap on the node, never as a pointer event, so tests must send it that way.
void semanticsTap(WidgetTester tester, Finder finder) {
  final SemanticsNode node = tester.getSemantics(finder);
  expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
  tester.binding.pipelineOwner.semanticsOwner!.performAction(
    node.id,
    SemanticsAction.tap,
  );
}
