import 'package:firebase_core/firebase_core.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'preview_data.dart';

/// Renders the shop's home screen with sample data so the layout can be
/// checked (and screenshotted) without a Firebase session.
///
/// flutter build web -t tool/preview_main.dart
void main() async {
  // The screens import Firebase constants, so the plugin has to exist. Nothing
  // in the preview reads from it.
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'preview',
        appId: 'preview',
        messagingSenderId: 'preview',
        projectId: 'preview',
      ),
    );
  } catch (_) {}
  runApp(const PreviewApp());
}

class PreviewApp extends StatelessWidget {
  const PreviewApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Ordbek.theme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeBody(
        featured: previewProducts,
        products: previewProducts,
        greeting: 'نور',
        interactive: false,
      ),
    );
  }
}
