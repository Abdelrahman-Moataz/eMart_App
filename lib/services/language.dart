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
/// The language popup: two choices, an OK button, and the app comes back in the
/// one that was picked.
///
/// It used to be a screen with a tap-to-pick list, and picking changed nothing:
/// the app pinned its language at start-up, so the choice was saved and then
/// ignored. The popup asks, and the restart below rebuilds every screen in the
/// language that was chosen.
Future<void> chooseLanguage(BuildContext context) async {
  final String current = (Get.locale ?? const Locale('ar')).languageCode;
  String picked = current;

  final String? chosen = await showDialog<String>(
    context: context,
    builder: (BuildContext dialog) => StatefulBuilder(
      builder: (BuildContext dialog, void Function(void Function()) setLocal) {
        return AlertDialog(
          title: Text(tr('Language'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              RadioListTile<String>(
                value: 'ar',
                groupValue: picked,
                onChanged: (String? v) => setLocal(() => picked = v ?? picked),
                title: const Text('العربية'),
              ),
              RadioListTile<String>(
                value: 'en',
                groupValue: picked,
                onChanged: (String? v) => setLocal(() => picked = v ?? picked),
                title: const Text('English'),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(tr('Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(picked),
              child: Text(tr('OK')),
            ),
          ],
        );
      },
    ),
  );

  if (chosen == null || chosen == current) return;
  await saveLanguage(chosen);
  Get.updateLocale(Locale(chosen));
  RestartWidget.restartApp(context);
}
