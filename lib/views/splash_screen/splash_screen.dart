import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';

import '../auth_screen/login_screen.dart';
import '../home_screen/home.dart';

/// First screen on a cold start: the brand mark, then the shop.
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _handover;

  @override
  void initState() {
    super.initState();
    // Sign in first, then the shop. The catalogue is read as a signed-in
    // shopper, which is also the only path that has been proven to work on a
    // real device.
    _handover = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Get.offAll(() => _signedIn() ? const Home() : const LoginScreen());
    });
  }

  /// Firebase can be absent (widget tests, a broken install); treat that as
  /// signed out rather than crashing on the way to the shop.
  bool _signedIn() {
    try {
      return currentUser != null;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _handover?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: brandColor,
      body: SafeArea(
        child: Stack(
          children: [
            // The mark and the name, centred.
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: whiteColor,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: Ordbek.liftShadow,
                    ),
                    child: Image.asset(icAppLogo, width: 84, height: 84),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    appName,
                    textDirection: TextDirection.ltr,
                    style: Ordbek.title.copyWith(
                      color: whiteColor,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Everything you need, delivered'),
                    textAlign: TextAlign.center,
                    style: Ordbek.body.copyWith(
                      color: whiteColor.withOpacity(0.82),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            // Version, pinned to the bottom. A quiet amber rule stands in for
            // a spinner, so nothing on this screen animates.
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 4,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'الإصدار $appVersion',
                      textDirection: TextDirection.ltr,
                      style: Ordbek.caption.copyWith(
                        color: whiteColor.withOpacity(0.72),
                      ),
                    ),
                    // The preview build says so on the first screen, so the two
                    // builds on his phone are never mistaken for each other.
                    if (isPreviewBuild) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accentColor, width: 1),
                        ),
                        child: Text(
                          'Supabase preview',
                          textDirection: TextDirection.ltr,
                          style: Ordbek.caption.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      credits,
                      textDirection: TextDirection.ltr,
                      style: Ordbek.caption.copyWith(
                        color: whiteColor.withOpacity(0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
