import 'package:petnest_saas/core/web/open_shop_map_document.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/services/favorite_shops_service.dart';
import 'package:petnest_saas/core/services/initial_event_timeout.dart';

void main() {
  test('favorite IDs ignore malformed legacy fields', () {
    expect(parseFavoriteShopIds(['a', 'a', 7, '', 'bad/path', 'b']), {
      'a',
      'b',
    });
    expect(parseFavoriteShopIds(null), isEmpty);
  });
  test(
    'favorites persist, ignore duplicate taps, and never leak across accounts',
    () async {
      final accounts = StreamController<String?>();
      final changes = <String, StreamController<Set<String>>>{
        'a': StreamController.broadcast(),
        'b': StreamController.broadcast(),
      };
      final writes = <String>[];
      final gate = Completer<void>();
      final service = FavoriteShopsService(
        accounts: accounts.stream,
        watch: (uid) => changes[uid]!.stream,
        write: (uid, id, selected) async {
          writes.add('$uid:$id:$selected');
          await gate.future;
        },
      );
      addTearDown(() async {
        service.dispose();
        await accounts.close();
        for (final s in changes.values) {
          await s.close();
        }
      });
      accounts.add('a');
      await Future<void>.delayed(Duration.zero);
      changes['a']!.add({'old'});
      await Future<void>.delayed(Duration.zero);
      final first = service.toggle('s1');
      await service.toggle('s1');
      expect(writes, ['a:s1:true']);
      expect(service.busy('s1'), isTrue);
      accounts.add('b');
      await Future<void>.delayed(Duration.zero);
      expect(service.ids, isEmpty);
      expect(service.loading, isTrue);
      changes['b']!.add({'b-only'});
      await Future<void>.delayed(Duration.zero);
      gate.complete();
      await first;
      expect(service.ids, {'b-only'});
      await service.toggle('b-only');
      expect(writes.last, 'b:b-only:false');
      expect(service.ids, isEmpty);
      accounts.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(service.ids, isEmpty);
      await expectLater(service.toggle('x'), throwsStateError);
    },
  );
  test('failed favorite writes never show a fake successful heart', () async {
    final accounts = StreamController<String?>();
    final data = StreamController<Set<String>>();
    final service = FavoriteShopsService(
      accounts: accounts.stream,
      watch: (_) => data.stream,
      write: (_, _, _) async => throw StateError('offline'),
    );
    accounts.add('a');
    await Future<void>.delayed(Duration.zero);
    data.add({});
    await Future<void>.delayed(Duration.zero);
    await expectLater(service.toggle('s1'), throwsStateError);
    expect(service.ids, isEmpty);
    expect(service.busy('s1'), isFalse);
    service.dispose();
    await accounts.close();
    await data.close();
  });
  test(
    'initial timeout recovers from a stalled stream, never times out an idle loaded map',
    () async {
      final source = StreamController<int>();
      final values = <int>[], errors = <Object>[];
      final subscription = withInitialEventTimeout(
        source.stream,
        const Duration(milliseconds: 20),
      ).listen(values.add, onError: errors.add);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(errors, hasLength(1));
      source.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(values, [1]);
      expect(errors, hasLength(1));
      await subscription.cancel();
      await source.close();
    },
  );
  test('map document cannot execute shop names or message tokens as HTML', () {
    final html = openShopMapDocument([
      {
        'id': 'safe',
        'name': '</script><script>alert(1)</script>',
        'lat': 25,
        'lng': 121,
      },
    ], '</script>');
    expect(html, isNot(contains('<script>alert(1)')));
    expect(RegExp('</script>').allMatches(html), hasLength(1));
    expect(html, contains(r'\u003c/script'));
  });
}
