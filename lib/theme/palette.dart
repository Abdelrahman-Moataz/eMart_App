import 'package:emart/consts/colors.dart';
import 'package:flutter/material.dart';

/// The colours a screen draws with, in one object the theme carries.
///
/// The screens used to read compile-time constants (white for cards, ink for
/// text), which cannot change when the phone is in dark mode. A screen that
/// wants to follow the theme asks for the palette instead:
///
///   final Palette p = context.palette;
///   color: p.card,
///
/// The light values are exactly the old constants, so nothing moves in light
/// mode while screens are moved over one by one.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.surface,
    required this.card,
    required this.ink,
    required this.muted,
    required this.divider,
    required this.brand,
    required this.accent,
    required this.danger,
    required this.onBrand,
  });

  /// The page behind everything.
  final Color surface;

  /// Cards, sheets and bars that sit on the page.
  final Color card;

  /// Text and icons that must be read.
  final Color ink;

  /// Secondary text, hints, and icons that only suggest.
  final Color muted;

  /// Hairlines between rows.
  final Color divider;

  final Color brand;
  final Color accent;
  final Color danger;

  /// What sits on a brand-coloured button.
  final Color onBrand;

  static const Palette light = Palette(
    surface: Color(0xFFF5F7F7),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF0F1B1A),
    muted: Color.fromRGBO(107, 115, 119, 1),
    divider: Color(0xFFE7EAEC),
    brand: brandColor,
    accent: accentColor,
    danger: redColor,
    onBrand: Color(0xFFFFFFFF),
  );

  /// Dark is not the light palette inverted: the brand teal is lifted so it
  /// still reads on a dark page, and the cards are a step lighter than the page
  /// so a card still looks raised.
  static const Palette dark = Palette(
    surface: Color(0xFF0E1413),
    card: Color(0xFF18201F),
    ink: Color(0xFFE8EFED),
    muted: Color(0xFF9AA6A3),
    divider: Color(0xFF2A3433),
    brand: Color(0xFF35B99B),
    accent: Color(0xFFF2B33D),
    danger: Color(0xFFFF6B6B),
    onBrand: Color(0xFF06201B),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>() ?? light;

  @override
  Palette copyWith({
    Color? surface,
    Color? card,
    Color? ink,
    Color? muted,
    Color? divider,
    Color? brand,
    Color? accent,
    Color? danger,
    Color? onBrand,
  }) {
    return Palette(
      surface: surface ?? this.surface,
      card: card ?? this.card,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      divider: divider ?? this.divider,
      brand: brand ?? this.brand,
      accent: accent ?? this.accent,
      danger: danger ?? this.danger,
      onBrand: onBrand ?? this.onBrand,
    );
  }

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    return Palette(
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      card: Color.lerp(card, other.card, t) ?? card,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
      divider: Color.lerp(divider, other.divider, t) ?? divider,
      brand: Color.lerp(brand, other.brand, t) ?? brand,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onBrand: Color.lerp(onBrand, other.onBrand, t) ?? onBrand,
    );
  }
}

extension PaletteX on BuildContext {
  Palette get palette => Palette.of(this);
}
