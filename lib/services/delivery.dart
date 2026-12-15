import 'package:emart/consts/consts.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/services/store.dart';
import 'package:get/get.dart';

/// One governorate and what it costs to deliver there.
///
/// The prices live in the database, in `delivery_zones`, and the shop changes
/// them from the seller app. Nothing here is hardcoded: this only reads them
/// and says the name in the language the app is running in.
class DeliveryZone {
  const DeliveryZone({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.fee,
    required this.etaDays,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final double fee;
  final int etaDays;

  /// The name in the language in use, with the English one as the fallback.
  String get name {
    final String? code = Get.locale?.languageCode;
    if (code == 'en') return nameEn.isEmpty ? nameAr : nameEn;
    return nameAr.isEmpty ? nameEn : nameAr;
  }

  String get feeLabel => money(fee);

  static DeliveryZone? fromRow(Map<String, dynamic> row) {
    final String code = '${row['code'] ?? ''}';
    if (code.isEmpty) return null;
    return DeliveryZone(
      code: code,
      nameAr: '${row['name_ar'] ?? ''}',
      nameEn: '${row['name_en'] ?? ''}',
      fee: moneyValue(row['fee']).toDouble(),
      etaDays: int.tryParse('${row['eta_days'] ?? 0}') ?? 0,
    );
  }
}

/// Every governorate the shop delivers to, in the order the table holds them.
class Delivery {
  /// Cached for the session: the prices change when the shop changes them, not
  /// between two taps on the same checkout.
  static List<DeliveryZone> zones = <DeliveryZone>[];

  static Future<List<DeliveryZone>> load() async {
    final List<Map<String, dynamic>> rows = await Store.deliveryZones();
    zones = rows
        .map(DeliveryZone.fromRow)
        .whereType<DeliveryZone>()
        .toList(growable: false);
    return zones;
  }

  static DeliveryZone? byCode(String? code) {
    if (code == null || code.isEmpty) return null;
    for (final DeliveryZone z in zones) {
      if (z.code == code) return z;
    }
    return null;
  }
}

/// The 27 governorates, so a code on an order still shows a name before the
/// prices have loaded (an invoice opened offline, for instance).
const Map<String, List<String>> governorates = <String, List<String>>{
  'cairo': <String>['القاهرة', 'Cairo'],
  'giza': <String>['الجيزة', 'Giza'],
  'qalyubia': <String>['القليوبية', 'Qalyubia'],
  'alexandria': <String>['الإسكندرية', 'Alexandria'],
  'dakahlia': <String>['الدقهلية', 'Dakahlia'],
  'gharbia': <String>['الغربية', 'Gharbia'],
  'menofia': <String>['المنوفية', 'Menofia'],
  'sharqia': <String>['الشرقية', 'Sharqia'],
  'beheira': <String>['البحيرة', 'Beheira'],
  'kafr_el_sheikh': <String>['كفر الشيخ', 'Kafr El Sheikh'],
  'damietta': <String>['دمياط', 'Damietta'],
  'port_said': <String>['بورسعيد', 'Port Said'],
  'ismailia': <String>['الإسماعيلية', 'Ismailia'],
  'suez': <String>['السويس', 'Suez'],
  'fayoum': <String>['الفيوم', 'Fayoum'],
  'beni_suef': <String>['بني سويف', 'Beni Suef'],
  'minya': <String>['المنيا', 'Minya'],
  'assiut': <String>['أسيوط', 'Assiut'],
  'sohag': <String>['سوهاج', 'Sohag'],
  'qena': <String>['قنا', 'Qena'],
  'luxor': <String>['الأقصر', 'Luxor'],
  'aswan': <String>['أسوان', 'Aswan'],
  'red_sea': <String>['البحر الأحمر', 'Red Sea'],
  'new_valley': <String>['الوادي الجديد', 'New Valley'],
  'matrouh': <String>['مطروح', 'Matrouh'],
  'north_sinai': <String>['شمال سيناء', 'North Sinai'],
  'south_sinai': <String>['جنوب سيناء', 'South Sinai'],
};

/// The name of a governorate code in the language in use. A code nobody knows
/// comes back as it is rather than as an empty line on an invoice.
String governorateLabel(String? code) {
  final String key = (code ?? '').trim();
  if (key.isEmpty) return '';
  final DeliveryZone? zone = Delivery.byCode(key);
  if (zone != null && zone.name.isNotEmpty) return zone.name;
  final List<String>? names = governorates[key];
  if (names == null) return key;
  return (Get.locale?.languageCode == 'en') ? names[1] : names[0];
}
