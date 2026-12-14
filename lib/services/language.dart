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
/// Opening the language list.
///
/// It is a screen, not a bottom sheet: on the phone a sheet came up empty and
/// the tap looked like it did nothing. A screen always paints.
Future<void> chooseLanguage(BuildContext context) async {
  await Get.to(() => const LanguageScreen());
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String current = (Get.locale ?? const Locale('ar')).languageCode;
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.arrow_back_rounded, color: inkColor),
        ),
        title: Text(tr('Language'),
            style: Ordbek.title.copyWith(fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: <Widget>[
          for (final String code in kLanguages)
            ListTile(
              onTap: () async {
                if (code == current) {
                  Get.back();
                  return;
                }
                await saveLanguage(code);
                Get.updateLocale(Locale(code));
                if (context.mounted) RestartWidget.restartApp(context);
              },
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
    );
  }
}
