import 'package:cloud_functions/cloud_functions.dart';
import 'package:petnest_saas/core/presentation/shop_location_save_error.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'shop_location_picker_dialog.dart';
import 'package:petnest_saas/core/models/shop_map_location.dart';
import 'package:petnest_saas/core/services/shop_service.dart';

class ShopMapLocationSettings extends StatefulWidget {
  const ShopMapLocationSettings({super.key, required this.shopId});
  final String shopId;
  @override
  State<ShopMapLocationSettings> createState() => _LocationSettingsState();
}

class _LocationSettingsState extends State<ShopMapLocationSettings> {
  final _lat = TextEditingController(), _lng = TextEditingController();
  bool _loading = true, _allowed = false, _saving = false, _confirmed = false;
  String _address = '';
  bool _addressChanged = false, _opening = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final shop = await ShopService.instance.getShop(widget.shopId);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final owner =
          uid != null &&
          (shop?['ownerUid'] == uid ||
              await ShopService.instance.getUserRoleInShop(
                    shopId: widget.shopId,
                    uid: uid,
                  ) ==
                  'owner');
      if (!mounted) return;
      final raw = shop?['mapLocation'];
      final point = ShopMapLocation.fromMap(raw);
      _address =
          '${shop?['city'] ?? ''}${shop?['district'] ?? ''}${shop?['address'] ?? ''}';
      _lat.text = point?.latitude.toString() ?? '';
      _lng.text = point?.longitude.toString() ?? '';
      _confirmed =
          point != null && raw is Map && raw['addressSnapshot'] == _address;
      _addressChanged = point != null && !_confirmed;
      setState(() {
        _allowed = owner;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '位置設定讀取失敗，請重試。';
        });
      }
    }
  }

  Future<void> _save({
    bool remove = false,
    ShopMapLocation? selected,
    bool fromPicker = false,
  }) async {
    final point =
        selected ?? ShopMapLocation.parse(_lat.text.trim(), _lng.text.trim());
    if (!remove && point == null) {
      setState(() => _error = '請填寫有效座標。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await FirebaseFunctions.instanceFor(
        region: 'asia-east1',
      ).httpsCallable('saveShopMapLocation').call({
        'shopId': widget.shopId,
        'expectedAddress': _address,
        'remove': remove,
        if (!remove) ...{
          'latitude': point!.latitude,
          'longitude': point.longitude,
          'confirmed': true,
        },
      });
      if (!mounted) return;
      setState(() {
        _lat.text = remove ? '' : point!.latitude.toStringAsFixed(6);
        _lng.text = remove ? '' : point!.longitude.toStringAsFixed(6);
        _confirmed = !remove;
        _addressChanged = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(remove ? '已移除地圖位置' : '位置已確認並儲存；公開店家可顯示於找店地圖。')),
      );
    } on FirebaseFunctionsException catch (e) {
      final message = shopLocationSaveError(e.code, e.message);
      if (fromPicker) throw StateError(message);
      if (mounted) setState(() => _error = message);
    } catch (e) {
      if (fromPicker) throw StateError('儲存失敗，位置已保留，請重試。');
      if (mounted) setState(() => _error = '位置儲存失敗，請重試。');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openPicker() async {
    if (_opening || _saving) return;
    setState(() => _opening = true);
    try {
      await _load();
      if (!mounted || !_allowed || _error != null || _address.trim().isEmpty) {
        return;
      }
      await showDialog<ShopMapLocation>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ShopLocationPickerDialog(
          address: _address,
          initialLocation: _confirmed
              ? ShopMapLocation.parse(_lat.text, _lng.text)
              : null,
          onSave: (point) => _save(selected: point, fromPicker: true),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LinearProgressIndicator();
    if (_error != null && !_allowed) {
      return ListTile(
        title: Text(_error!),
        trailing: IconButton(
          tooltip: '重試地圖位置設定',
          onPressed: _load,
          icon: const Icon(Icons.refresh),
        ),
      );
    }
    if (!_allowed) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.pin_drop_outlined),
              title: Text('地圖找店位置'),
              subtitle: Text('僅店主可設定；店家公開且位置已確認時，才會標示在平台地圖。'),
            ),
            Text(_address.isEmpty ? '請先設定店家地址' : _address),
            const SizedBox(height: 8),
            const Text(
              '確認店家入口位置，讓客人在 APP 地圖找到您。地址變更後需重新確認。',
              style: TextStyle(fontSize: 12),
            ),
            TextButton.icon(
              onPressed: _saving || _opening || _address.trim().isEmpty
                  ? null
                  : _openPicker,
              icon: const Icon(Icons.map_outlined, size: 17),
              label: Text(_confirmed ? '調整位置' : '設定地圖位置'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _confirmed
                    ? '✓ 位置已確認'
                    : (_addressChanged
                          ? '地址已變更，請重新確認位置'
                          : (_lat.text.isNotEmpty ? '座標變更尚未儲存' : '尚未設定地圖位置')),
              ),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('進階設定：輸入座標'),
              children: [
                const SizedBox(height: 8),
                TextField(
                  controller: _lat,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() => _confirmed = false),
                  decoration: const InputDecoration(
                    labelText: '緯度（-90～90）',
                    hintText: '例如 25.033',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _lng,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() => _confirmed = false),
                  decoration: const InputDecoration(
                    labelText: '經度（-180～180）',
                    hintText: '例如 121.565',
                    border: OutlineInputBorder(),
                  ),
                ),
                FilledButton(
                  onPressed: _saving ? null : () => _save(),
                  child: const Text('確認並儲存座標'),
                ),
              ],
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_lat.text.isNotEmpty)
              TextButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final remove = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('移除地圖位置？'),
                            content: const Text('移除後店家暫不標示在 APP 找店地圖，地址資料會保留。'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('取消'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('移除'),
                              ),
                            ],
                          ),
                        );
                        if (remove == true && mounted) {
                          await _save(remove: true);
                        }
                      },
                child: const Text('移除地圖位置'),
              ),
          ],
        ),
      ),
    );
  }
}
