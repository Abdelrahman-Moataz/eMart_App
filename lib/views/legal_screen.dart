import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';

/// Terms and privacy, shown in the language the app is running in.
/// Both texts are short on purpose: they say what the app stores, who sees it
/// and how payment works, and nothing they cannot back up.
class LegalScreen extends StatelessWidget {
  const LegalScreen({Key? key, required this.kind}) : super(key: key);

  /// 'terms' or 'privacy'.
  final String kind;

  @override
  Widget build(BuildContext context) {
    final isTerms = kind == 'terms';
    final arabic = isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isTerms
            ? (arabic ? 'الشروط والأحكام' : 'Terms and Conditions')
            : (arabic ? 'سياسة الخصوصية' : 'Privacy Policy')),
        backgroundColor: whiteColor,
        foregroundColor: darkFontGrey,
      ),
      backgroundColor: whiteColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in (isTerms ? _terms : _privacy))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  arabic ? line.ar : line.en,
                  textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                  style: TextStyle(fontSize: 14, color: darkFontGrey, height: 1.6),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              arabic
                  ? 'لأي استفسار: support@ordbek.app'
                  : 'Questions: support@ordbek.app',
              style: TextStyle(fontSize: 13, color: darkFontGrey),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line {
  const _Line(this.ar, this.en);
  final String ar;
  final String en;
}

const List<_Line> _terms = [
  _Line('أوربك منصة تربط البائع بالمشتري. البائع مسؤول عن وصف المنتج وسعره وتوصيله.', 'Ordbek connects a shop with its buyer. The shop is responsible for the product description, its price and its delivery.'),
  _Line('الدفع نقدًا عند الاستلام. التطبيق لا يجمع ولا يخزّن أي بيانات بطاقة.', 'Payment is cash on delivery. The app never collects or stores card details.'),
  _Line('يمكن للمشتري إرجاع الطلب إذا وصل تالفًا أو مختلفًا عن الوصف، ويتم الاتفاق مع البائع على الإرجاع.', 'A buyer can return an order that arrives damaged or different from its description; the return is agreed with the shop.'),
  _Line('الأسعار بالجنيه المصري وتشمل ما يظهر في صفحة المنتج فقط.', 'Prices are in Egyptian pounds and cover only what the product page shows.'),
  _Line('استخدام التطبيق يعني الموافقة على هذه الشروط. أي تغيير فيها يظهر في هذه الشاشة.', 'Using the app means accepting these terms. Any change appears on this screen.'),
];

const List<_Line> _privacy = [
  _Line('نجمع الاسم والبريد الإلكتروني ورقم الهاتف والعنوان اللازم للتوصيل، والطلبات التي تنشئها.', 'We store your name, email, phone number and the delivery address, plus the orders you place.'),
  _Line('البائع يرى اسمك ورقم هاتفك وعنوانك للطلبات الخاصة به فقط، حتى يوصّل الطلب.', 'A shop sees your name, phone and address only for its own orders, so it can deliver them.'),
  _Line('لا نبيع بياناتك ولا نشاركها مع أي طرف آخر.', 'We do not sell your data or share it with anyone else.'),
  _Line('البيانات محفوظة على خدمة قاعدة بيانات سحابية، والمحادثات داخل التطبيق تُخزَّن بينك وبين البائع.', 'Data is kept in a cloud database, and in-app chats are stored between you and the shop.'),
  _Line('يمكنك طلب حذف حسابك وبياناتك بمراسلة support@ordbek.app.', 'You can ask for your account and data to be deleted by writing to support@ordbek.app.'),
];
