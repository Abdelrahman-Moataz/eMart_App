import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emart/consts/consts.dart';
import 'package:emart/views/chat_screen/components/sender_buble.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  for (final String p in paths) {
    final Uint8List bytes = File(p).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  testWidgets('the two sides of a chat look different and say who wrote them',
      (tester) async {
    // Inside runAsync: the loader reads real files, and the engine answers with
    // a system-fonts relayout that must not outlive the widget tree.
    await tester.runAsync(() async {
      await loadFont('Tajawal', <String>[
        'assets/fonts/Tajawal-Regular.ttf',
        'assets/fonts/Tajawal-Bold.ttf',
        'assets/fonts/Tajawal-Medium.ttf',
      ]);
    });

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: whiteColor,
        body: RepaintBoundary(
          key: key,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15),
            child: Container(
            color: whiteColor,
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: senderBubble(<String, dynamic>{
                    'msg': 'Is the SSD still available?',
                    'created_on': '2026-12-14T18:30:00Z',
                  }, senderName: 'Ordbek Demo Shop', isMine: false),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: senderBubble(<String, dynamic>{
                    'msg': 'Yes, five left. Shall I hold one for you?',
                    'created_on': '2026-12-14T18:32:00Z',
                  }, senderName: 'You', isMine: true),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Ordbek Demo Shop'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // The screenshot is for this machine only; a build runner has no
    // /downloads, and a missing folder must not fail the build.
    if (!Directory('/downloads').existsSync()) return;
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/chat-bubbles.png').writeAsBytesSync(
          png!.buffer.asUint8List(), flush: true);
    });
  });
}
