import 'package:emart/services/push.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:emart/app_guard.dart';
import 'package:emart/services/appearance.dart';
import 'package:emart/services/language.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/splash_screen/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Do not call intl's initializeDateFormatting here. flutter_localizations
  // installs intl's date data for the app's locale itself, and initialising it
  // first leaves intl holding a const patterns map that the delegate then
  // writes into - which crashes the whole app with "Cannot modify unmodifiable
  // map" the moment the first screen builds.
  installAppGuard();

  // The shop reads and writes through Supabase.
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);

  // Firebase is started for one reason: the notification pipe (FCM). No data
  // and no sign-in goes through it any more. A build with no Firebase config
  // must still open.
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // No Firebase config on this build: notifications are off, the shop is not.
  }

  // A notification that arrives while the app is not running is handled in its
  // own isolate, so the handler is registered before anything else starts.
  FirebaseMessaging.onBackgroundMessage(pushBackgroundHandler);

  // The language chosen last time, so the app opens in it.
  final String language = await loadLanguage();
  // The appearance chosen last time. Light unless the shop picked otherwise.
  final ThemeMode appearance = await loadAppearance();

  runApp(RestartWidget(
      child: MyApp(languageCode: language, appearance: appearance)));

  // After the first screen exists: the permission dialog needs something to sit
  // on, and a build without Firebase config must still open.
  Future<void>.delayed(const Duration(milliseconds: 400), Push.start);
}

class MyApp extends StatefulWidget {
  const MyApp(
      {super.key, this.languageCode = 'ar', this.appearance = ThemeMode.light});

  /// The language the shop opens in, from the choice saved on the device.
  final String languageCode;

  /// Light, dark, or the phone's own setting.
  final ThemeMode appearance;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with WidgetsBindingObserver {
  late ThemeMode _mode = widget.appearance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Every screen reads its colours from this, so it is set before the first
    // screen builds, and again whenever the phone's own setting changes.
    ordbekBrightness = brightnessOf(_mode);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_mode != ThemeMode.system) return;
    setState(() => ordbekBrightness = brightnessOf(_mode));
  }

  @override
  Widget build(BuildContext context) {
    // The mode can be changed from the appearance row while the app runs.
    final ThemeMode mode = Get.isRegistered<ThemeMode>() ? _mode : _mode;
    ordbekBrightness = brightnessOf(mode);
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      // One motion language: pages slide in from the reading edge, which also
      // gives the card's photo room to grow into the product screen.
      defaultTransition: Transition.cupertino,
      title: appName,
      // The language in use, which changes when one is picked; the saved choice
      // is only the starting point.
      locale: Get.locale ?? Locale(widget.languageCode),
      fallbackLocale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: Ordbek.theme(Brightness.light),
      darkTheme: Ordbek.theme(Brightness.dark),
      themeMode: mode,
      home: const SplashScreen(),
    );
  }
}
