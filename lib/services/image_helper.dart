import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:emart/consts/backend.dart';
import 'package:storage_client/storage_client.dart' show FileOptions;
import 'package:emart/services/doc.dart';
import 'package:emart/services/store.dart';

/// Product image helpers.
///
/// A product document can be saved without images, or with an image list that
/// holds an empty or broken URL. Every screen reads images through these
/// helpers so a missing photo shows a placeholder instead of throwing.

String? productImageUrl(dynamic data, {int index = 0}) {
  if (data == null) return null;
  final dynamic raw = docData(data)?['p_imgs'];
  if (raw is! List || raw.isEmpty || index >= raw.length) return null;
  final dynamic url = raw[index];
  if (url is! String || url.trim().isEmpty) return null;
  return url;
}

/// Number of usable image entries on a product document.
int productImageCount(dynamic data) {
  if (data == null) return 0;
  final dynamic raw = docData(data)?['p_imgs'];
  return raw is List ? raw.length : 0;
}

Widget imagePlaceholder({double? width, double? height}) {
  return Container(
    width: width,
    height: height,
    color: const Color(0xFFEDEDED),
    alignment: Alignment.center,
    child: const Icon(
      Icons.image_outlined,
      color: Color(0xFF9E9E9E),
      size: 32,
    ),
  );
}

/// Decoded photo bytes, kept by their data URI.
///
/// A base64 photo used to be decoded into a fresh buffer on every build, and
/// the image cache keys a memory image on that buffer, so every screen that
/// showed the photo decoded it again: the shopper watched the picture arrive a
/// second time on a product they had just tapped. One buffer per photo means
/// one decode, and the card and the product screen share it.
final Map<String, Uint8List> _decodedPhotos = <String, Uint8List>{};

Uint8List? _photoBytes(String url) {
  final Uint8List? cached = _decodedPhotos[url];
  if (cached != null) return cached;
  try {
    final String raw = url.contains(',') ? url.split(',').last : url;
    final Uint8List bytes = base64Decode(raw);
    // A shop's worth of photos is bounded; keep the map from growing forever.
    if (_decodedPhotos.length > 80) _decodedPhotos.clear();
    _decodedPhotos[url] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

Widget productImage(
  dynamic data, {
  int index = 0,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  final String? url = productImageUrl(data, index: index);
  if (url == null) return imagePlaceholder(width: width, height: height);
  // Product photos can be a normal URL (seeded demo products) or a base64
  // data URI written straight into the document by the seller app.
  if (url.startsWith('data:image')) {
    final Uint8List? bytes = _photoBytes(url);
    if (bytes == null) return imagePlaceholder(width: width, height: height);
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      // Never blank the frame while a decode settles, and keep the photo on
      // screen when the same widget is rebuilt.
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      errorBuilder: (context, error, stack) =>
          imagePlaceholder(width: width, height: height),
    );
  }
  return Image.network(
    url,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (context, error, stack) =>
        imagePlaceholder(width: width, height: height),
  );
}

/// Colours stored on a product, always a list of ints.
List<int> productColors(dynamic data) {
  if (data == null) return const [];
  final dynamic raw = docData(data)?['p_colors'];
  if (raw is! List) return const [];
  return raw.whereType<int>().toList();
}

/// Renders a profile photo that may be a normal URL or a base64 data URI
/// written by the app itself.
Widget avatarImage(String? url,
    {double? width, double? height, BoxFit fit = BoxFit.cover, Widget? fallback}) {
  if (url == null || url.isEmpty) {
    return fallback ?? imagePlaceholder(width: width, height: height);
  }
  if (url.startsWith('data:image')) {
    try {
      final raw = url.contains(',') ? url.split(',').last : url;
      return Image.memory(base64Decode(raw),
          width: width, height: height, fit: fit);
    } catch (_) {
      return fallback ?? imagePlaceholder(width: width, height: height);
    }
  }
  return Image.network(url,
      width: width, height: height, fit: fit,
      errorBuilder: (c, e, s) =>
          fallback ?? imagePlaceholder(width: width, height: height));
}

/// Uploads a picked profile photo and returns its URL.
///
/// It used to return a base64 data URI, because the old backend had no file
/// storage on this plan. The photo now goes to the profile-images bucket under
/// the owner's own folder, which is the only path the bucket's policy allows,
/// and the row keeps the URL. The readers still accept a data URI, so an older
/// row keeps showing its photo.
Future<String?> encodeProfileImage(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    final Uint8List png = data.buffer.asUint8List();

    final String? me = Store.uid;
    if (me == null) return null;
    final String path = 'profiles/$me/avatar.png';
    await supabase.storage.from('profile-images').uploadBinary(
          path,
          png,
          fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
        );
    return supabase.storage.from('profile-images').getPublicUrl(path);
  } catch (_) {
    return null;
  }
}
