@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/core/web/open_shop_map_document.dart';
import 'package:petnest_saas/core/web/open_shop_map_web.dart';

// Replace only the network renderer. The production document's marker, source,
// token, message handling and Flutter platform view remain real browser code.
const renderer = r'''
const handlers={};
class TestMap {
 constructor(){setTimeout(()=>handlers.load?.(),50);
 window.addEventListener('message',e=>{
  if(e.data==='test-click')handlers.click?.({lngLat:{lat:25.033,lng:121.565,wrap(){return this;}}});
  if(e.data==='test-tile-error')handlers.error?.();
 });}
 on(name,handler){handlers[name]=handler;}
 getCanvas(){return document.getElementById('map');}
 addControl(){} jumpTo(){} fitBounds(){} resize(){} remove(){}
}
class TestMarker {
 setLngLat(p){this.p=Array.isArray(p)?{lng:p[0],lat:p[1]}:p;return this;}
 addTo(){return this;} on(){return this;} remove(){} getLngLat(){return this.p;}
}
const maplibregl={Map:TestMap,Marker:TestMarker,NavigationControl:class {},LngLatBounds:class {extend(){}}};
''';
void main() {
  testWidgets(
    'native iframe receives ready and pick, rejects spoof, survives tile error and 20s',
    (tester) async {
      web.Window? frame;
      final listener = ((web.Event event) {
        final message = event as web.MessageEvent;
        if (message.data != null && message.data!.isA<JSString>()) {
          try {
            final data = jsonDecode((message.data as JSString).toDart);
            if (data is Map && data['event'] == 'ready') {
              frame = message.source as web.Window;
            }
          } catch (_) {}
        }
      }).toJS;
      web.window.addEventListener('message', listener);
      addTearDown(() => web.window.removeEventListener('message', listener));
      var ready = 0;
      ShopMapLocation? selected;
      String? token;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpenShopMapCanvas(
              shops: const [],
              onSelect: (_) {},
              onFrameCreated: (value) {
                final element = value as web.HTMLIFrameElement;
                web.document.body!.append(element);
                addTearDown(() => element.remove());
              },
              onReady: () => ready++,
              onPick: (point) => selected = point,
              frameDocument: (value) {
                token = value;
                return openShopMapDocument([], value, picking: true)
                    .replaceFirst(
                      "const maplibregl=await import('https://unpkg.com/maplibre-gl@6.21.0/dist/maplibre-gl.mjs');",
                      renderer,
                    )
                    .replaceFirst(
                      '<link rel="stylesheet" href="https://unpkg.com/maplibre-gl@6.21.0/dist/maplibre-gl.css">',
                      '',
                    );
              },
            ),
          ),
        ),
      );
      for (var i = 0; i < 20 && frame == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      expect(frame, isNotNull);
      expect(ready, 1);
      // A valid token from the wrong window must still be rejected.
      web.window.postMessage(
        jsonEncode({
          'token': token,
          'event': 'pick',
          'id': {'latitude': 1, 'longitude': 1},
        }).toJS,
        '*'.toJS,
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(selected, isNull);
      frame!.postMessage('test-click'.toJS, '*'.toJS);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(selected?.latitude, 25.033);
      expect(selected?.longitude, 121.565);
      frame!.postMessage('test-tile-error'.toJS, '*'.toJS);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(find.byType(HtmlElementView), findsOneWidget);
      expect(find.textContaining('部分圖資'), findsOneWidget);
      await tester.pump(const Duration(seconds: 21));
      expect(find.byType(HtmlElementView), findsOneWidget);
      expect(find.text('地圖暫時無法連線，請重新載入。'), findsNothing);
      selected = null;
      frame!.postMessage('test-click'.toJS, '*'.toJS);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(selected?.latitude, 25.033);
    },
  );
}
