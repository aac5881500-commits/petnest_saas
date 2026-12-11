import 'dart:convert';
import 'package:universal_html/html.dart' as html;
import 'package:petnest_saas/core/models/shop_map_location.dart';

// Only requested when the owner opens address confirmation. Cache repeated opens.
final _addressCache = <String, Future<ShopMapLocation?>>{};
const _addressEndpoint = String.fromEnvironment(
  'SHOP_ADDRESS_LOOKUP_URL',
  defaultValue: 'https://photon.komoot.io/api/',
);
Future<ShopMapLocation?> lookupShopAddress(String address) {
  final query = normalizeShopAddress(address);
  if (query.isEmpty) return Future.value(null);
  if (_addressCache.length >= 100) _addressCache.clear();
  return _addressCache.putIfAbsent(query, () async {
    try {
      return await lookupShopAddressCandidates(query, _request);
    } catch (_) {
      _addressCache.remove(query);
      rethrow;
    }
  });
}

/// A failed full-address request must not skip the street fallback.
Future<ShopMapLocation?> lookupShopAddressCandidates(
  String address,
  Future<ShopMapLocation?> Function(String) request,
) async {
  final query = normalizeShopAddress(address);
  final street = shopStreetQuery(query);
  Object? failure;
  for (final candidate in [
    query,
    if (street != null && street != query) street,
  ]) {
    try {
      final point = await request(candidate);
      if (point != null) return point;
    } catch (error) {
      failure = error;
    }
  }
  // Failed requests cannot establish that the address has no results.
  if (failure != null) throw failure;
  return null;
}

Future<ShopMapLocation?> _request(String query) async {
  final uri = Uri.parse(_addressEndpoint).replace(
    queryParameters: {'q': query, 'limit': '3', 'bbox': '119,21,123,26'},
  );
  final raw = await html.HttpRequest.getString(
    uri.toString(),
  ).timeout(const Duration(seconds: 10));
  return parseShopAddressResult(jsonDecode(raw));
}

String? shopStreetQuery(String address) {
  final match = RegExp(
    r'^(?:.*?[縣市])?(.+?[鄉鎮市區])(.+?(?:路|街|大道))',
  ).firstMatch(normalizeShopAddress(address));
  return match == null ? null : '${match[1]} ${match[2]}';
}

String normalizeShopAddress(String address) {
  return address
      .trim()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAllMapped(RegExp(r'([^縣市]+[鄉鎮市區])\1'), (match) => match[1]!);
}

ShopMapLocation? parseShopAddressResult(Object? value) {
  if (value is! Map || value['features'] is! List) return null;
  for (final feature in value['features'] as List) {
    if (feature is! Map) continue;
    final geometry = feature['geometry'];
    if (geometry is! Map || geometry['coordinates'] is! List) continue;
    final coordinates = geometry['coordinates'] as List;
    if (coordinates.length < 2) continue;
    final point = ShopMapLocation.parse(coordinates[1], coordinates[0]);
    if (point != null && point.within(21, 119, 26, 123)) return point;
  }
  return null;
}
