import 'dart:convert';
import 'package:flutter/material.dart';

/// Product image helpers.
///
/// A product document can be saved without images, or with an image list that
/// holds an empty or broken URL. Every screen reads images through these
/// helpers so a missing photo shows a placeholder instead of throwing.

String? productImageUrl(dynamic data, {int index = 0}) {
  if (data == null) return null;
  final dynamic raw = data['p_imgs'];
  if (raw is! List || raw.isEmpty || index >= raw.length) return null;
  final dynamic url = raw[index];
  if (url is! String || url.trim().isEmpty) return null;
  return url;
}

/// Number of usable image entries on a product document.
int productImageCount(dynamic data) {
  if (data == null) return 0;
  final dynamic raw = data['p_imgs'];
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
    try {
      final raw = url.contains(',') ? url.split(',').last : url;
      return Image.memory(
        base64Decode(raw),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stack) =>
            imagePlaceholder(width: width, height: height),
      );
    } catch (_) {
      return imagePlaceholder(width: width, height: height);
    }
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
  final dynamic raw = data['p_colors'];
  if (raw is! List) return const [];
  return raw.whereType<int>().toList();
}
