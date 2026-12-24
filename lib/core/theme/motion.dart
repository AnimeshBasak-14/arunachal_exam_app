import 'package:flutter/material.dart';

/// The app's movement speeds. Screens use these, never their own durations.
abstract final class AuraMotion {
  /// Presses, colour changes and small fades.
  static const quick = Duration(milliseconds: 160);

  /// Things that open, close or change size.
  static const normal = Duration(milliseconds: 240);

  /// Moving between pages or along a list.
  static const slow = Duration(milliseconds: 360);

  static const curve = Curves.easeOutCubic;
}

/// Moves [c] to [page], or jumps there when the phone asks for less motion.
Future<void> glideToPage(BuildContext context, PageController c, int page) {
  if (MediaQuery.disableAnimationsOf(context)) {
    c.jumpToPage(page);
    return Future.value();
  }
  return c.animateToPage(page,
      duration: AuraMotion.slow, curve: AuraMotion.curve);
}

/// Scrolls [c] to [offset], or jumps there when the phone asks for less motion.
Future<void> glideTo(BuildContext context, ScrollController c, double offset) {
  if (MediaQuery.disableAnimationsOf(context)) {
    c.jumpTo(
        offset.clamp(c.position.minScrollExtent, c.position.maxScrollExtent));
    return Future.value();
  }
  return c.animateTo(offset,
      duration: AuraMotion.slow, curve: AuraMotion.curve);
}
