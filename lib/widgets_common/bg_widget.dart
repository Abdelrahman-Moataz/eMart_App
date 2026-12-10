import 'package:emart/theme/ordbek.dart';
import 'package:flutter/material.dart';

/// The brand backdrop for the account and auth screens.
///
/// It used to paint a template image whose lower half was white, and the
/// screens wrapped an opaque Scaffold inside it, so the image never showed at
/// all: white text landed on a white background. A brand gradient plus a
/// transparent Scaffold makes those screens readable and on-palette.
Widget bgWidget(Widget? child) {
  return Container(
    decoration: const BoxDecoration(gradient: Ordbek.brandGradient),
    child: child,
  );
}
