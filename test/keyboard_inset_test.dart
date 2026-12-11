// The keyboard must never cover the field being typed into.
//
// Every form is pumped with a 300 px bottom inset standing in for the phone
// keyboard, its last field takes focus, and that field has to end up above the
// inset, inside a scroll view that really moves. A screen that sets
// resizeToAvoidBottomInset: false, or keeps its fields in a fixed Column,
// fails here.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/controllers/profile_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:emart/views/auth_screen/signup_screen.dart';
import 'package:emart/views/cart_screen/shipping_screen.dart';
import 'package:emart/views/chat_screen/chat_screen.dart';
import 'package:emart/views/profile_screen/edite_profile_name.dart';
import 'package:emart/views/profile_screen/edited_profile_password.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Stands in for the phone keyboard: 300 logical pixels off the bottom.
const double keyboardHeight = 300;
const Size phone = Size(412, 900);

/// Every screen a shopper types into.
final Map<String, Widget Function()> forms = <String, Widget Function()>{
  'sign in': () => const LoginScreen(),
  'sign up': () => const SignupScreen(),
  'change name': () => const EditProfileName(data: <String, dynamic>{}),
  'change password': () => const EditProfilePassword(data: <String, dynamic>{}),
  'shipping': () => const ShippingDetails(),
};

Widget _app(Widget child, Locale locale) => GetMaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (BuildContext context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            viewInsets: const EdgeInsets.only(bottom: keyboardHeight),
          ),
          child: child,
        ),
      ),
    );

/// A message document without a Firebase project behind it.
class _FakeDoc implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeDoc(this._fields);

  final Map<String, dynamic> _fields;

  @override
  String get id => 'doc';

  @override
  Map<String, dynamic> data() => _fields;

  @override
  dynamic operator [](Object key) => _fields[key];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.put(CartController());
    Get.put(ProfileController());
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
    ShopApi.featured = () async => <Map<String, dynamic>>[];
  });

  for (final String locale in <String>['ar', 'en']) {
    for (final MapEntry<String, Widget Function()> form in forms.entries) {
      testWidgets(
          '${form.key}: the field being typed into stays above the keyboard '
          '($locale)', (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(phone);
        await tester.pumpWidget(_app(form.value(), Locale(locale)));
        await tester.pump(const Duration(milliseconds: 300));

        final Finder fields = find.byType(TextFormField);
        expect(fields, findsWidgets,
            reason: '${form.key} has no field to type into');

        // The field has to live in something that can scroll, otherwise the
        // keyboard simply covers it.
        final Finder scrollable = find.ancestor(
            of: fields.last, matching: find.byType(Scrollable));
        expect(scrollable, findsWidgets,
            reason: '${form.key} keeps its fields in a fixed column, so the '
                'keyboard covers the field being typed into');

        final ScrollPosition position =
            tester.state<ScrollableState>(scrollable.first).position;
        if (position.maxScrollExtent > 0) {
          final double before = position.pixels;
          await tester.drag(scrollable.first, const Offset(0, -80));
          await tester.pump(const Duration(milliseconds: 300));
          expect(position.pixels, greaterThan(before),
              reason: '${form.key} has a scroll view that does not move');
        }

        await tester.showKeyboard(fields.last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final double keyboardTop = phone.height - keyboardHeight;
        expect(
            tester.getBottomLeft(fields.last).dy, lessThanOrEqualTo(keyboardTop),
            reason: '${form.key} leaves the field being typed into under the '
                'keyboard in $locale');

        // A button pinned to the bottom of the screen sits where the keyboard
        // is; it has to be lifted with it.
        if (form.key == 'shipping') {
          final Finder button = find.text(tr('Continue'));
          expect(button, findsOneWidget);
          expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(keyboardTop),
              reason: 'the Continue button is behind the keyboard');
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the chat composer stays above the keyboard',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(phone);
    final TextEditingController msg = TextEditingController();
    await tester.pumpWidget(_app(
      Scaffold(
        body: Column(
          children: <Widget>[
            const Expanded(child: SizedBox()),
            ChatComposer(msgController: msg, onSend: () {}),
          ],
        ),
      ),
      const Locale('ar'),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    final Finder composer = find.byType(TextFormField);
    expect(composer, findsOneWidget);
    expect(tester.getBottomLeft(composer).dy,
        lessThanOrEqualTo(phone.height - keyboardHeight),
        reason: 'the composer is behind the keyboard');
  });

  testWidgets('the conversation opens at the newest message, at the bottom',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(phone);
    final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
        <QueryDocumentSnapshot<Map<String, dynamic>>>[
      _FakeDoc(<String, dynamic>{
        'uid': 'shop',
        'msg': 'first message',
        'created_on': null,
      }),
      _FakeDoc(<String, dynamic>{
        'uid': 'shop',
        'msg': 'latest message',
        'created_on': null,
      }),
    ];
    await tester.pumpWidget(_app(
      ChatMessageList(docs: docs, senderName: 'Ordbek'),
      const Locale('ar'),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.widget<ListView>(find.byType(ListView)).reverse, isTrue,
        reason: 'the list must open at the newest message and stay there when '
            'the keyboard opens');
    final double newest = tester.getCenter(find.text('latest message')).dy;
    final double oldest = tester.getCenter(find.text('first message')).dy;
    expect(newest, greaterThan(oldest),
        reason: 'the newest message must sit at the bottom, nearest the '
            'composer');
  });
}
