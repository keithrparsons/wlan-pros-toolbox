// AppCopyButton — a labeled outlined "Copy ..." button that confirms in place
// (GL-003 §8.16), the body-of-screen sibling of AppCopyAction.
//
// §8.16 rejects a SnackBar for a copy: the confirmation belongs on the control
// the user just tapped. So for 1.5 s the glyph swaps to a check in the success
// hue and the label reads "Copied", a screen-reader announcement carries the
// status (SC 4.1.3), and a re-tap inside the window restarts it.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../theme/app_color_scheme.dart';

class AppCopyButton extends StatefulWidget {
  const AppCopyButton({
    required this.text,
    required this.label,
    required this.icon,
    required this.copiedAnnouncement,
    super.key,
  });

  /// What goes on the clipboard.
  final String text;

  /// The idle label, a verb and its object ("Copy map link").
  final String label;

  /// The idle glyph.
  final IconData icon;

  /// What a screen reader hears on a copy ("Map link copied").
  final String copiedAnnouncement;

  @override
  State<AppCopyButton> createState() => _AppCopyButtonState();
}

class _AppCopyButtonState extends State<AppCopyButton> {
  static const Duration _confirmWindow = Duration(milliseconds: 1500);

  bool _confirmed = false;
  int _confirmGeneration = 0;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      widget.copiedAnnouncement,
      TextDirection.ltr,
    );
    final int generation = ++_confirmGeneration;
    setState(() => _confirmed = true);
    Future<void>.delayed(_confirmWindow, () {
      if (!mounted || generation != _confirmGeneration) return;
      setState(() => _confirmed = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColorScheme colors = context.colors;
    return OutlinedButton.icon(
      onPressed: _copy,
      icon: _confirmed
          ? Icon(Icons.check, size: 18, color: colors.statusSuccess)
          : Icon(widget.icon, size: 18),
      label: Text(_confirmed ? 'Copied' : widget.label),
    );
  }
}
