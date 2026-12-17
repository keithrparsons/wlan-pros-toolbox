// Find: Command-F on the Mac, Control-F on Windows and Linux.
//
// The key goes to the search field on the screen in front, if it has one
// (glossary, a reference list, the Search screen itself); otherwise it opens
// Search. A screen's field joins by building its TextField inside a
// [FindTarget]. Fields on routes underneath the current one are skipped, since
// a pushed route keeps the routes below it mounted, and the key does nothing
// while a dialog or sheet has focus.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FindIntent extends Intent {
  const FindIntent();
}

/// Binds the find key for everything below it. Sits above the Navigator, in
/// `MaterialApp.builder`.
class FindShortcuts extends StatelessWidget {
  const FindShortcuts({
    required this.onOpenSearch,
    required this.child,
    super.key,
  });

  /// Called when the screen in front has no search field.
  final VoidCallback onOpenSearch;

  final Widget child;

  static bool get _usesCommandKey =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        SingleActivator(
          LogicalKeyboardKey.keyF,
          meta: _usesCommandKey,
          control: !_usesCommandKey,
        ): const FindIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          FindIntent: CallbackAction<FindIntent>(
            onInvoke: (_) {
              // A dialog or sheet in front keeps the key; Search would open
              // above it.
              final BuildContext? focused =
                  FocusManager.instance.primaryFocus?.context;
              if (focused != null && ModalRoute.of(focused) is PopupRoute) {
                return null;
              }
              if (!_FindTargetState.focusFront()) onOpenSearch();
              return null;
            },
          ),
        },
        child: child,
      ),
    );
  }
}

/// A search field the find key can focus. [builder] must give its [FocusNode]
/// to the TextField. A screen that already owns the field's node passes it as
/// [focusNode].
class FindTarget extends StatefulWidget {
  const FindTarget({required this.builder, this.focusNode, super.key});

  final Widget Function(BuildContext context, FocusNode focusNode) builder;
  final FocusNode? focusNode;

  @override
  State<FindTarget> createState() => _FindTargetState();
}

class _FindTargetState extends State<FindTarget> {
  static final List<_FindTargetState> _mounted = <_FindTargetState>[];

  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ?? (_ownNode ??= FocusNode(debugLabel: 'FindTarget'));

  /// Focuses the newest field on the current route; false if there is none.
  static bool focusFront() {
    for (final _FindTargetState target in _mounted.reversed) {
      if (_inFront(target.context)) {
        target._node.requestFocus();
        return true;
      }
    }
    return false;
  }

  /// True when the route holding [context] is on top in its navigator and in
  /// every navigator above it (the wide category layout nests one).
  static bool _inFront(BuildContext context) {
    BuildContext current = context;
    while (true) {
      final ModalRoute<Object?>? route = ModalRoute.of(current);
      if (route == null) return true;
      if (!route.isCurrent) return false;
      final NavigatorState? navigator = route.navigator;
      if (navigator == null) return true;
      current = navigator.context;
    }
  }

  @override
  void initState() {
    super.initState();
    _mounted.add(this);
  }

  @override
  void dispose() {
    _mounted.remove(this);
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _node);
}
