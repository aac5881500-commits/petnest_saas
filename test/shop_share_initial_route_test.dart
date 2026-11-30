import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/web/shop_share_initial_route.dart';

void main() {
  test('public share path opens its route instead of account home', () {
    expect(
      shopShareInitialRoute(Uri.parse('https://petnest-saas.web.app/s/abc123')),
      '/s/abc123',
    );
    expect(
      shopShareInitialRoute(
        Uri.parse('http://localhost:51244/s/abc123?source=qr'),
      ),
      '/s/abc123',
    );
  });
  test('store tab fragment preserves its public shop route on reload', () {
    expect(
      shopShareInitialRoute(
        Uri.parse('https://host/s/abc123#shop-main-tab/booking'),
      ),
      '/s/abc123',
    );
  });
  test('explicit hash and ordinary app routes are preserved', () {
    for (final url in [
      'https://host/s/abc123#/home',
      'https://host/',
      'https://host/admin',
      'https://host/s/',
      'https://host/s/a%2Fb',
    ]) {
      expect(shopShareInitialRoute(Uri.parse(url)), isNull);
    }
  });
}
