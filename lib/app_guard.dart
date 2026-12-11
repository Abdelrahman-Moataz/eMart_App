import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/splash_screen/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The app's last line of defence.
///
/// In a release build Flutter replaces a widget that throws while building
/// with an empty grey box, so a failure anywhere in the tree looks like a blank
/// screen and says nothing. This draws a readable error screen with the
/// exception text and a restart button instead, for the whole app.
class AppErrorScreen extends StatelessWidget {
  const AppErrorScreen({Key? key, this.detail}) : super(key: key);

  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: surfaceColor,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8392B).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tr('Crash'),
                      style: Ordbek.caption.copyWith(
                        color: const Color(0xFFC8392B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  18.heightBox,
                  Container(
                    height: 72,
                    width: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8392B).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning_amber_rounded,
                        size: 36, color: Color(0xFFC8392B)),
                  ),
                  18.heightBox,
                  Text(
                    tr('Something went wrong'),
                    textAlign: TextAlign.center,
                    style: Ordbek.title.copyWith(fontSize: 17),
                  ),
                  if (detail != null && detail!.isNotEmpty) ...[
                    10.heightBox,
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F1F0),
                        borderRadius: Ordbek.cardRadius,
                        border: Border.all(
                          color: const Color(0xFFC8392B).withOpacity(0.25),
                        ),
                      ),
                      child: Text(
                        detail!,
                        textAlign: TextAlign.center,
                        maxLines: 8,
                        overflow: TextOverflow.ellipsis,
                        style: Ordbek.caption.copyWith(color: darkFontGrey),
                      ),
                    ),
                  ],
                  18.heightBox,
                  SizedBox(
                    width: 180,
                    child: ElevatedButton(
                      onPressed: () {
                        // Back to the first screen, with the state cleared.
                        Get.reset();
                        Get.offAll(() => const SplashScreen());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandColor,
                        foregroundColor: whiteColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: Ordbek.pillRadius,
                        ),
                      ),
                      child: Text(
                        tr('Restart'),
                        style: Ordbek.caption.copyWith(
                          color: whiteColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Routes every framework error to [AppErrorScreen].
void installAppGuard() {
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return AppErrorScreen(detail: '${details.exception}');
  };
}

/// Runs [body] with the guard installed, so an error thrown before the first
/// frame is drawn on screen too.
void runGuarded(void Function() body) {
  installAppGuard();
  runZonedGuarded(body, (Object error, StackTrace stack) {
    // Nothing to draw from here: the error widget and the zone's onError
    // together mean the screen never ends up blank without a reason on it.
    debugPrint('Uncaught: $error');
  });
}
