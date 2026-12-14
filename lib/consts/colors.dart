import 'package:flutter/material.dart';

// ---- Ordbek brand ---------------------------------------------------------
// Deep teal for trust, warm amber for the things we want people to tap.
const Color brandColor = Color(0xFF0E7C66);

/// Text and icons that sit on a brand-coloured surface. This stays white in
/// both appearances: the surface under it is teal either way, so it must not
/// follow the page.
const Color onBrand = Color(0xFFFFFFFF);
const Color brandDark = Color(0xFF0A5C4C);
const Color brandSoft = Color(0xFFE3F3EE);
const Color accentColor = Color(0xFFFFB020);
const Color accentSoft = Color(0xFFFFF3DC);

// The old primary colour. It now carries the brand teal so every screen that
// already uses it follows the palette without being rewritten.
const Color redColor = brandColor;
const Color golden = Color.fromRGBO(255, 168, 0, 1);
const Color lightGolden = Color(0xffFEEAD1);

// ---- Light and dark ------------------------------------------------------
// A screen used to read these as compile-time constants, which cannot change
// when the phone is in dark mode: that is why half of the app went black and
// half stayed white. The neutrals are getters now, read through the brightness
// the app is running in, so every screen that already says `whiteColor` or
// `inkColor` follows the theme without being rewritten.
//
// The brand colours do not change between the two: a teal is a teal in the
// dark, and keeping them const keeps every const gradient and const box
// decoration in the app compiling.

Brightness _brightness = Brightness.light;

/// The brightness every screen reads its neutrals from. Set by the app when it
/// builds, from the appearance setting and the phone's own setting.
Brightness get ordbekBrightness => _brightness;

set ordbekBrightness(Brightness value) => _brightness = value;

bool get isDark => _brightness == Brightness.dark;

// The neutrals, light first.
const Color _whiteLight = Color.fromRGBO(255, 255, 255, 1);
const Color _whiteDark = Color(0xFF14201E);
const Color _surfaceLight = Color(0xFFF5F7F7);
const Color _surfaceDark = Color(0xFF0C1514);
const Color _inkLight = Color(0xFF0F1B1A);
const Color _inkDark = Color(0xFFEAF2F0);
const Color _fontGreyLight = Color.fromRGBO(107, 115, 119, 1);
const Color _fontGreyDark = Color(0xFF9DB0AC);
const Color _darkFontGreyLight = Color.fromRGBO(62, 68, 71, 1);
const Color _darkFontGreyDark = Color(0xFFC7D6D2);
const Color _lightGreyLight = Color.fromRGBO(239, 239, 239, 1);
const Color _lightGreyDark = Color(0xFF1C2A28);
const Color _textfieldGreyLight = Color.fromRGBO(209, 209, 209, 1);
const Color _textfieldGreyDark = Color(0xFF2A3A37);

Color get whiteColor => isDark ? _whiteDark : _whiteLight;
Color get surfaceColor => isDark ? _surfaceDark : _surfaceLight;
Color get inkColor => isDark ? _inkDark : _inkLight;
Color get fontGrey => isDark ? _fontGreyDark : _fontGreyLight;
Color get darkFontGrey => isDark ? _darkFontGreyDark : _darkFontGreyLight;
Color get lightGrey => isDark ? _lightGreyDark : _lightGreyLight;
Color get textfieldGrey => isDark ? _textfieldGreyDark : _textfieldGreyLight;
