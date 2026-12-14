import 'dart:ui' show PlatformDispatcher;

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/theme/palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark, or whatever the phone is set to.
///
/// Saved the same way the language is, so the app opens on the choice that was
/// made. A theme change applies at once, unlike a language change, which has to
/// rebuild every screen's words.

const String kAppearanceKey = 'ordbek.appearance';

const List<String> kAppearances = <String>['system', 'light', 'dark'];

String appearanceLabel(String value) {
  switch (value) {
    case 'light':
      return tr('Light');
    case 'dark':
      return tr('Dark');
    default:
      return tr('System');
  }
}

ThemeMode themeModeOf(String value) {
  switch (value) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

String appearanceOf(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'light';
    case ThemeMode.dark:
      return 'dark';
    default:
      return 'system';
  }
}

/// The brightness a mode resolves to right now. "System" asks the phone.
Brightness brightnessOf(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.dark:
      return Brightness.dark;
    case ThemeMode.light:
      return Brightness.light;
    default:
      return PlatformDispatcher.instance.platformBrightness;
  }
}

/// The saved choice. Nothing saved means light: the shop is built light, and
/// following the phone's setting before that was finished is what gave the
/// black pages with white cards.
Future<ThemeMode> loadAppearance() async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(kAppearanceKey);
    if (saved != null && kAppearances.contains(saved)) return themeModeOf(saved);
  } catch (_) {
    // No storage here: stay light.
  }
  return ThemeMode.light;
}

Future<void> saveAppearance(ThemeMode mode) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kAppearanceKey, appearanceOf(mode));
  } catch (_) {
    // The choice still applies for this run.
  }
}

/// Opens the three choices and applies the one picked.
Future<void> chooseAppearance(BuildContext context) async {
  // What the app is showing now, so the list opens on the current choice.
  final ThemeMode showing = Theme.of(context).brightness == Brightness.dark
      ? ThemeMode.dark
      : ThemeMode.light;
  final String current = appearanceOf(showing);
  final String? picked = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheet) {
      final Palette p = sheet.palette;
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: Ordbek.cardRadius,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.brightness_6_outlined, color: p.ink, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      tr('Appearance'),
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.ink),
                    ),
                  ],
                ),
              ),
              for (final String value in kAppearances)
                ListTile(
                  onTap: () => Navigator.of(sheet).pop(value),
                  leading: Icon(
                    value == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: value == current ? p.brand : p.muted,
                  ),
                  title: Text(
                    appearanceLabel(value),
                    style: TextStyle(
                      fontSize: 15,
                      color: p.ink,
                      fontWeight:
                          value == current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  if (picked == null) return;
  final ThemeMode mode = themeModeOf(picked);
  await saveAppearance(mode);
  // The screens read their neutrals from this, so it moves before the theme
  // does: otherwise the half of the app that uses the constants would stay on
  // the old brightness for a frame.
  ordbekBrightness = brightnessOf(mode);
  Get.changeThemeMode(mode);
}
