import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:emart/app_guard.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/splash_screen/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Arabic month and day names for every date on screen.
  await initializeDateFormatting('ar', null);
  installAppGuard();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: appName,
      locale: const Locale('ar'),
      fallbackLocale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: Ordbek.theme(),
      home: const SplashScreen(),
    );
  }
}