import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language the app runs in.
///
/// The button used to flip between Arabic and English on every tap, and it
/// forgot the choice when the app closed. Now it opens a list, the choice is
/// saved on the device, and the app restarts in it, so every screen is built in
/// the language that was picked instead of half of them staying in the old one.

const String kLanguageKey = 'ordbek.language';

const List<String> kLanguages = <String>['ar', 'en'];

String languageLabel(String code) => code == 'en' ? 'English' : 'العربية';

Future<String> loadLanguage() async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(kLanguageKey);
    if (saved != null && kLanguages.contains(saved)) return saved;
  } catch (_) {
    // No storage here: the app still opens, in Arabic.
  }
  return 'ar';
}

Future<void> saveLanguage(String code) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kLanguageKey, code);
  } catch (_) {
    // The choice still applies for this run.
  }
}

/// Rebuilds everything below it with a new key.
///
/// A language change has to rebuild every screen: the ones already built hold
/// the words of the language they were built in.
class RestartWidget extends StatefulWidget {
  const RestartWidget({super.key, required this.child});

  final Widget child;

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_RestartWidgetState>()?.restart();
  }

  @override
  State<RestartWidget> createState() => _RestartWidgetState();
}

class _RestartWidgetState extends State<RestartWidget> {
  Key _key = UniqueKey();

  void restart() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}

/// Opens the list of languages and restarts the app in the one chosen.
Future<void> chooseLanguage(BuildContext context) async {
  final String current = (Get.locale ?? const Locale('ar')).languageCode;
  final String? picked = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheet) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: whiteColor,
            borderRadius: Ordbek.cardRadius,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.language, color: inkColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      tr('Language'),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: inkColor),
                    ),
                  ],
                ),
              ),
              for (final String code in kLanguages)
                ListTile(
                  onTap: () => Navigator.of(sheet).pop(code),
                  leading: Icon(
                    code == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: code == current ? brandColor : fontGrey,
                  ),
                  title: Text(
                    languageLabel(code),
                    style: TextStyle(
                      fontSize: 15,
                      color: inkColor,
                      fontWeight:
                          code == current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  if (picked == null || picked == current) return;
  await saveLanguage(picked);
  Get.updateLocale(Locale(picked));
  RestartWidget.restartApp(context);
}
