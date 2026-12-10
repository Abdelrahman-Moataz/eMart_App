import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';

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
    // The catalogue is readable without an account, so the shop opens straight
    // away. Signing in is only needed for cart, wishlist, orders and profile.
    _handover = Timer(const Duration(seconds: 3), () {
      if (mounted) Get.offAll(() => const Home());
    });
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
                      appVersion,
                      textDirection: TextDirection.ltr,
                      style: Ordbek.caption.copyWith(
                        color: whiteColor.withOpacity(0.72),
                      ),
                    ),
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
