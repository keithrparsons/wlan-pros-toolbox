// AppRefreshAction — the AppBar Refresh that confirms in place (GL-003 §8.16),
// the sibling of AppCopyAction: the glyph swaps for 1500 ms, the label flips,
// one announcement goes out, and a re-tap restarts the window.
//
// The screen owns the read and its loading state; this widget owns only the
// confirmation. While [loading] it shows the spinner the screens already had.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../theme/app_color_scheme.dart';
import '../theme/app_tokens.dart';

/// How a refresh ended. A failed refresh shows no swap: the screen's own error
/// card explains it, and [AppRefreshAction.failedLabel] is spoken.
enum RefreshOutcome { updated, declined, failed }

class AppRefreshAction extends StatefulWidget {
  const AppRefreshAction({
    required this.loading,
    required this.onRefresh,
    required this.idleLabel,
    required this.updatedLabel,
    required this.failedLabel,
    this.declinedLabel,
    super.key,
  });

  final bool loading;
  final Future<RefreshOutcome> Function() onRefresh;
  final String idleLabel;
  final String updatedLabel;

  /// Spoken on every failed refresh: the screens' error cards are not live
  /// regions, so without it a repeated failing tap is silent to a screen
  /// reader.
  final String failedLabel;

  /// Words for a refresh the platform declined (shown as `Icons.history`).
  /// Required only by screens whose refresh can be declined.
  final String? declinedLabel;

  @override
  State<AppRefreshAction> createState() => _AppRefreshActionState();
}

class _AppRefreshActionState extends State<AppRefreshAction> {
  static const Duration _confirmWindow = Duration(milliseconds: 1500);

  // Null when idle; otherwise the outcome being confirmed.
  RefreshOutcome? _confirmed;

  // Bumped on every tap so a stale revert no-ops: that is how a re-tap
  // restarts the window without a Timer to cancel.
  int _generation = 0;

  Future<void> _handleTap() async {
    final int generation = ++_generation;
    setState(() => _confirmed = null);

    final RefreshOutcome outcome = await widget.onRefresh();
    if (!mounted || generation != _generation) return;
    if (outcome == RefreshOutcome.failed) {
      _announce(widget.failedLabel);
      return;
    }

    assert(
      outcome != RefreshOutcome.declined || widget.declinedLabel != null,
      'A declinable refresh needs a declinedLabel.',
    );
    _announce(_label(outcome));
    setState(() => _confirmed = outcome);

    Future<void>.delayed(_confirmWindow, () {
      if (!mounted || generation != _generation) return;
      setState(() => _confirmed = null);
    });
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    TextDirection.ltr,
  );

  String _label(RefreshOutcome? outcome) => switch (outcome) {
    RefreshOutcome.updated => widget.updatedLabel,
    RefreshOutcome.declined => widget.declinedLabel!,
    _ => widget.idleLabel,
  };

  @override
  Widget build(BuildContext context) {
    final AppColorScheme colors = context.colors;

    if (widget.loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.textAccent,
            ),
          ),
        ),
      );
    }

    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final (IconData icon, Color color) = switch (_confirmed) {
      RefreshOutcome.updated => (Icons.check, colors.statusSuccess),
      // A declined refresh is not a verdict, so no status hue.
      RefreshOutcome.declined => (Icons.history, colors.textSecondary),
      _ => (Icons.refresh, colors.textSecondary),
    };
    final String label = _label(_confirmed);

    return Semantics(
      button: true,
      // Always actionable here; without it AT announces a DISABLED button
      // (see 68d9b93).
      enabled: true,
      label: label,
      // ExcludeSemantics drops the IconButton's own tap action, so the node
      // carries it: a TalkBack double-tap is a semantics tap, not a touch.
      onTap: _handleTap,
      child: ExcludeSemantics(
        child: IconButton(
          onPressed: _handleTap,
          iconSize: 24,
          tooltip: label,
          icon: AnimatedSwitcher(
            duration: reduceMotion ? Duration.zero : AppMotion.fast,
            child: Icon(
              icon,
              key: ValueKey<IconData>(icon),
              size: 24,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
