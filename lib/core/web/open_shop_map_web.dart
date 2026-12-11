import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'dart:ui_web' as ui;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/features/platform/models/public_map_shop.dart';
import 'open_shop_map_document.dart';

bool get openShopMapAvailable => true;

class OpenShopMapCanvas extends StatefulWidget {
  const OpenShopMapCanvas({
    super.key,
    required this.shops,
    required this.onSelect,
    this.selected,
    this.onPick,
    this.onReady,
    this.frameDocument,
    this.onFrameCreated,
  });
  final List<PublicMapShop> shops;
  final ValueChanged<String> onSelect;
  final String? selected;
  final ValueChanged<ShopMapLocation>? onPick;
  final VoidCallback? onReady;
  @visibleForTesting
  final String Function(String token)? frameDocument;
  @visibleForTesting
  final ValueChanged<Object>? onFrameCreated;
  @override
  State<OpenShopMapCanvas> createState() => _OpenMapState();
}

class _OpenMapState extends State<OpenShopMapCanvas> {
  static int _counter = 0;
  late final String _view = 'petnest-public-map-${_counter++}';
  late final String _token = List.generate(
    4,
    (_) => Random.secure().nextInt(0x7fffffff).toRadixString(16),
  ).join();
  late final web.HTMLIFrameElement _frame;
  late final JSFunction _listener;
  Timer? _timer;
  bool _failed = false, _ready = false;
  String? _warning;
  List<Map<String, Object?>> get _points => [
    for (final shop in widget.shops)
      if (shop.isPublic && shop.location != null)
        {
          'id': shop.id,
          'name': shop.name,
          'lat': shop.location!.latitude,
          'lng': shop.location!.longitude,
        },
  ];
  void _reload() {
    _timer?.cancel();
    _ready = false;
    _failed = false;
    _warning = null;
    _frame.srcdoc =
        (widget.frameDocument?.call(_token) ??
                openShopMapDocument(
                  _points,
                  _token,
                  selected: widget.selected,
                  picking: widget.onPick != null,
                ))
            .toJS;
    _timer = Timer(const Duration(seconds: 20), () {
      if (mounted && !_ready) setState(() => _failed = true);
    });
  }

  void _send() => _frame.contentWindow?.postMessage(
    jsonEncode({
      'token': _token,
      'points': _points,
      'selected': widget.selected,
    }).toJS,
    '*'.toJS,
  );

  void _receive(web.MessageEvent event) {
    // Compare native WindowProxy objects, not Dart cross-frame wrappers.
    final source = event.source;
    final target = _frame.contentWindow;
    if (!mounted ||
        source == null ||
        target == null ||
        !source.strictEquals(target).toDart ||
        event.data == null ||
        !event.data!.isA<JSString>()) {
      return;
    }
    try {
      final data = jsonDecode((event.data as JSString).toDart);
      if (data is! Map || data['token'] != _token) return;
      switch (data['event']) {
        case 'ready':
          _timer?.cancel();
          setState(() {
            _ready = true;
            _failed = false;
            _warning = null;
          });
          _send();
          widget.onReady?.call();
        case 'tile-error':
          // A failed tile must never destroy an already interactive map.
          setState(() => _warning = '部分圖資載入較慢，可繼續操作或重新載入。');
        case 'fatal':
          _timer?.cancel();
          setState(() => _failed = true);
        case 'pick':
          _timer?.cancel();
          final raw = data['id'];
          if (raw is Map) {
            final point = ShopMapLocation.parse(
              raw['latitude'],
              raw['longitude'],
            );
            if (point != null) widget.onPick?.call(point);
          }
        case 'select':
          if (data['id'] is String &&
              widget.shops.any((s) => s.isPublic && s.id == data['id'])) {
            widget.onSelect(data['id'] as String);
          }
      }
    } catch (_) {
      /* Ignore malformed or unsolicited messages. */
    }
  }

  @override
  void initState() {
    super.initState();
    _frame = web.HTMLIFrameElement()
      ..title = 'PetNest 店家地圖'
      ..setAttribute(
        'sandbox',
        'allow-scripts allow-popups allow-popups-to-escape-sandbox',
      )
      ..referrerPolicy = 'strict-origin-when-cross-origin'
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%';
    ui.platformViewRegistry.registerViewFactory(_view, (_) => _frame);
    _listener = ((web.Event event) => _receive(event as web.MessageEvent)).toJS;
    web.window.addEventListener('message', _listener);
    widget.onFrameCreated?.call(_frame);
    _reload();
  }

  @override
  void didUpdateWidget(covariant OpenShopMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready) _send();
  }

  @override
  void dispose() {
    _timer?.cancel();
    web.window.removeEventListener('message', _listener);
    _frame.srcdoc = ''.toJS;
    _frame.src = 'about:blank';
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (_failed || _warning != null)
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(child: Text(_failed ? '地圖暫時無法連線，請重新載入。' : _warning!)),
                TextButton(
                  onPressed: () => setState(_reload),
                  child: const Text('重新載入地圖'),
                ),
              ],
            ),
          ),
        ),
      // Keep the iframe mounted through failures and late ready events.
      Expanded(child: HtmlElementView(viewType: _view)),
    ],
  );
}
