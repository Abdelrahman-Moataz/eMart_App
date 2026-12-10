import 'package:emart/consts/colors.dart';
import 'package:flutter/material.dart';

/// Ordbek's look in one place: type, colour, corners and shadow.
///
/// Everything the app draws pulls from here so a screen cannot drift away from
/// the brand. Tajawal carries Arabic and Latin, so one family covers both.
class Ordbek {
  const Ordbek._();

  static const String font = 'Tajawal';

  static const Radius radius = Radius.circular(18);
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(18));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(99));

  static List<BoxShadow> get softShadow => const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get liftShadow => const [
        BoxShadow(
          color: Color(0x1F0E7C66),
          blurRadius: 24,
          offset: Offset(0, 12),
        ),
      ];

  static const LinearGradient brandGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [brandColor, brandDark],
  );

  static const LinearGradient imageFade = LinearGradient(
    begin: AlignmentDirectional.topCenter,
    end: AlignmentDirectional.bottomCenter,
    colors: [Color(0x00000000), Color(0xB3000000)],
  );

  static TextStyle get display => const TextStyle(
        fontFamily: font,
        fontSize: 26,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: inkColor,
      );

  static TextStyle get title => const TextStyle(
        fontFamily: font,
        fontSize: 18,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: inkColor,
      );

  static TextStyle get body => const TextStyle(
        fontFamily: font,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: darkFontGrey,
      );

  static TextStyle get caption => const TextStyle(
        fontFamily: font,
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: fontGrey,
      );

  static TextStyle get price => const TextStyle(
        fontFamily: font,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: brandColor,
      );

  static ThemeData theme() {
    final base = ThemeData.light();
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: brandColor,
        secondary: accentColor,
        surface: whiteColor,
      ),
      scaffoldBackgroundColor: surfaceColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: inkColor),
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: inkColor,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandColor,
          foregroundColor: whiteColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const RoundedRectangleBorder(borderRadius: pillRadius),
          textStyle: const TextStyle(
            fontFamily: font,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: whiteColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: const BorderSide(color: brandColor, width: 1.4),
        ),
        hintStyle: const TextStyle(fontFamily: font, color: fontGrey),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: inkColor,
        contentTextStyle: TextStyle(fontFamily: font, color: whiteColor),
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      textTheme: base.textTheme.apply(
        fontFamily: font,
        fontFamilyFallback: const ['sans_regular', 'Roboto'],
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: font,
        fontFamilyFallback: const ['sans_regular', 'Roboto'],
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: whiteColor,
        selectedColor: brandColor,
        labelStyle: const TextStyle(fontFamily: font, fontWeight: FontWeight.w500),
        shape: const RoundedRectangleBorder(borderRadius: pillRadius),
        side: BorderSide.none,
      ),
    );
  }
}
