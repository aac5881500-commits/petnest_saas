import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/shop_address_lookup.dart';
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/core/web/open_shop_map.dart';
import 'package:petnest_saas/features/platform/models/public_map_shop.dart';

/// The map occupies only the body; the close control never overlays an iframe.
class ShopLocationPickerDialog extends StatefulWidget {
  const ShopLocationPickerDialog({
    super.key,
    required this.address,
    this.initialLocation,
    this.addressLookup,
    this.onSave,
    this.mapBuilder,
  });
  final Future<void> Function(ShopMapLocation)? onSave;
  @visibleForTesting
  final Widget Function(ValueChanged<ShopMapLocation>)? mapBuilder;
  final String address;
  final ShopMapLocation? initialLocation;
  final Future<ShopMapLocation?> Function(String)? addressLookup;
  @override
  State<ShopLocationPickerDialog> createState() => _PickerState();
}

class _PickerState extends State<ShopLocationPickerDialog> {
  late final TextEditingController _search;
  ShopMapLocation? _point;
  ShopMapLocation? _mapLocation;
  bool _locating = false,
      _saving = false,
      _mapReady = false,
      _userPicked = false;
  int _referenceRevision = 0;
  String? _saveError;
  String? _lookupMessage;
  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.address);
    _point = widget.initialLocation;
    _mapLocation = widget.initialLocation;
    if (_point == null && widget.address.trim().isNotEmpty) _locate();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _locate({bool newSearch = false}) async {
    if (_locating || _saving || (_userPicked && !newSearch)) return;
    final query = _search.text.trim();
    if (query.isEmpty) {
      setState(() => _lookupMessage = '請輸入地址或附近地標。');
      return;
    }
    final hadSelection = _userPicked;
    setState(() {
      _locating = true;
      if (newSearch) _userPicked = false;
      _lookupMessage = null;
    });
    try {
      final point = await (widget.addressLookup ?? lookupShopAddress)(query);
      if (!mounted || _userPicked) return;
      setState(() {
        if (point != null) {
          _point = null;
          _mapLocation = point;
          _referenceRevision++;
          _saveError = null;
        } else {
          _userPicked = hadSelection;
        }
        _lookupMessage = point == null
            ? '找不到符合位置，請改用街道名稱或附近地標搜尋。'
            : '已找到地址附近的參考位置（可能僅到街道），請點選實際店址後確認。';
      });
    } catch (_) {
      if (mounted && !_userPicked) {
        setState(() {
          _userPicked = hadSelection;
          _lookupMessage = '地址查詢服務暫時無法連線，請稍後重新搜尋。';
        });
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _pick(ShopMapLocation point) {
    if (_saving) return;
    setState(() {
      _point = point;
      _mapLocation = point;
      _userPicked = true;
      _saveError = null;
    });
  }

  Future<void> _save() async {
    final point = _point;
    if (_saving || point == null) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.onSave?.call(point);
      if (mounted) Navigator.of(context).pop(point);
    } catch (error) {
      if (mounted) {
        setState(
          () => _saveError = error is StateError
              ? error.message.toString()
              : '儲存失敗，位置已保留，請重試。',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog.fullscreen(
        child: SafeArea(
          child: Column(
            children: [
              Material(
                color: Theme.of(context).colorScheme.surface,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        '確認店家位置',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('close-location-picker'),
                      tooltip: '關閉確認位置',
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${widget.address.isEmpty ? '尚未設定店家地址' : widget.address}\n請點選或拖曳標記到店家入口，確認後儲存。',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        enabled: !_saving && !_locating,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _locate(newSearch: true),
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: '搜尋地址或附近地標',
                          hintText: '例如：新埔鎮育賢街',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _saving || _locating
                          ? null
                          : () => _locate(newSearch: true),
                      child: Text(_locating ? '搜尋中…' : '搜尋'),
                    ),
                  ],
                ),
              ),
              const Text(
                '搜尋不會變更店家地址；找到後請將標記移到入口。',
                style: TextStyle(fontSize: 11),
              ),
              if (_locating) const LinearProgressIndicator(),
              if (_lookupMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(_lookupMessage!),
                ),
              if (!_locating &&
                  !_userPicked &&
                  _point == null &&
                  widget.address.trim().isNotEmpty)
                TextButton.icon(
                  onPressed: _saving ? null : () => _locate(newSearch: true),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('重新依地址定位'),
                ),
              Expanded(
                child:
                    widget.mapBuilder?.call(_pick) ??
                    (openShopMapAvailable
                        ? OpenShopMapCanvas(
                            shops: [
                              if (_mapLocation != null)
                                PublicMapShop(
                                  id: 'location-preview-$_referenceRevision',
                                  name: '目前位置',
                                  address: '',
                                  area: '',
                                  imageUrl: '',
                                  services: const [],
                                  isOpen: false,
                                  isPublic: true,
                                  location: _mapLocation,
                                ),
                            ],
                            selected: 'location-preview-$_referenceRevision',
                            onSelect: (_) {},
                            onPick: _pick,
                            onReady: () {
                              if (mounted) setState(() => _mapReady = true);
                            },
                          )
                        : const Center(
                            child: Text(
                              '此版本尚未支援內建地圖選點，請返回使用進階座標設定。',
                              textAlign: TextAlign.center,
                            ),
                          )),
              ),
              const Divider(height: 1),
              const Text(
                '地址查詢：Photon／© OpenStreetMap contributors',
                style: TextStyle(fontSize: 11),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _point == null
                          ? (_locating ? '正在依地址定位…' : '尚未選取位置')
                          : '${_point!.latitude.toStringAsFixed(6)}, ${_point!.longitude.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 8),
                    if (_saveError != null)
                      Text(
                        _saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed:
                          _saving ||
                              (_locating && !_userPicked) ||
                              _point == null ||
                              (!_mapReady && widget.mapBuilder == null)
                          ? null
                          : _save,
                      child: Text(_saving ? '儲存中…' : '確認並儲存'),
                    ),
                    const Text(
                      '儲存後供 APP 找店地圖使用；店家公開設定不會改變。',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
