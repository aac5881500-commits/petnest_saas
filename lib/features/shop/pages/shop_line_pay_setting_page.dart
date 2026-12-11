import 'package:flutter/material.dart';
import '../../../core/services/line_pay_service.dart';

class ShopLinePaySettingPage extends StatefulWidget {
  const ShopLinePaySettingPage({
    super.key,
    required this.shopId,
    this.invoke = LinePayService.call,
    this.onSettingChanged,
  });
  final String shopId;
  final ValueChanged<Map<String, dynamic>>? onSettingChanged;
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)
  invoke;
  @override
  State<ShopLinePaySettingPage> createState() => _ShopLinePaySettingPageState();
}

class _ShopLinePaySettingPageState extends State<ShopLinePaySettingPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _channel = TextEditingController(),
      _secret = TextEditingController();
  Map<String, dynamic>? _setting;
  String _environment = 'sandbox';
  String? _error;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _channel.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final value = await widget.invoke('getLinePaySetting', {
        'shopId': widget.shopId,
      });
      if (!mounted) return;
      widget.onSettingChanged?.call(Map<String, dynamic>.from(value));
      setState(() {
        _setting = value;
        _environment = (value['environment'] ?? 'sandbox').toString();
        _name.text = (value['merchantName'] ?? '').toString();
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = '無法讀取 LINE Pay 設定，請確認登入身分並重試。');
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await _run(() async {
      await widget.invoke('submitLinePaySetting', {
        'shopId': widget.shopId,
        'merchantName': _name.text.trim(),
        'channelId': _channel.text.trim(),
        'channelSecret': _secret.text.trim(),
        'environment': _environment,
      });
      _channel.clear();
      _secret.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(onPressed: _load, child: const Text('重新載入')),
          ],
        ),
      );
    }
    if (_setting == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final status = (_setting!['reviewStatus'] ?? 'not_configured').toString();
    final locked = ['pending', 'approved'].contains(status);
    final label =
        {
          'not_configured': '尚未設定',
          'draft': '待重新送審',
          'pending': '待平台審核',
          'approved': '已核准',
          'rejected': '已退回',
        }[status] ??
        status;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'LINE Pay',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          '每間店使用自己的 LINE Pay 網路收款帳號。請先向 LINE Pay 取得串接資料，再送 PetNest 平台審核。',
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            title: Text('審核狀態：$label'),
            subtitle: Text(
              _setting!['platformSuspended'] == true
                  ? '平台已暫停使用'
                  : (_setting!['rejectionReason'] ?? '').toString(),
            ),
          ),
        ),
        if (status == 'approved')
          Card(
            child: SwitchListTile(
              title: const Text('啟用 LINE Pay 收款'),
              subtitle: Text(
                _environment == 'sandbox' ? '測試環境，不進行正式收款' : '正式環境',
              ),
              value: _setting!['enabled'] == true,
              onChanged: _busy || _setting!['platformSuspended'] == true
                  ? null
                  : (value) => _run(() async {
                      await widget.invoke('setLinePayEnabled', {
                        'shopId': widget.shopId,
                        'enabled': value,
                      });
                    }),
            ),
          ),
        if (status == 'approved')
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('申請變更 LINE Pay 串接資料'),
                        content: const Text('變更會先關閉新付款，重新送審後才能啟用。既有交易仍可完成確認。'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('取消'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('申請變更'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && mounted) {
                      await _run(() async {
                        await widget.invoke('requestLinePaySettingChange', {
                          'shopId': widget.shopId,
                        });
                      });
                    }
                  },
            child: const Text('申請變更串接資料／切換環境'),
          ),
        if (status == 'approved')
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('關閉收款會停止建立新交易；先前建立的交易仍會完成核對。'),
          ),
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                enabled: !locked && !_busy,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'LINE Pay 商店名稱'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? '請填寫商店名稱' : null,
              ),
              if (!locked) ...[
                TextFormField(
                  controller: _channel,
                  enabled: !_busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Channel ID'),
                  validator: (v) =>
                      RegExp(r'^[0-9]{1,30}$').hasMatch(v?.trim() ?? '')
                      ? null
                      : '請填寫正確的 Channel ID',
                ),
                TextFormField(
                  controller: _secret,
                  enabled: !_busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLength: 256,
                  decoration: const InputDecoration(
                    labelText: 'Channel Secret',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? '請填寫 Channel Secret'
                      : null,
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '串接資料僅送交後端保存，不會讀回 APP。會員卡號、密碼與付款資料由 LINE Pay 官方頁面處理。',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _environment,
                decoration: const InputDecoration(labelText: 'LINE Pay 環境'),
                items: const [
                  DropdownMenuItem(value: 'sandbox', child: Text('測試環境')),
                  DropdownMenuItem(value: 'production', child: Text('正式環境')),
                ],
                onChanged: locked || _busy
                    ? null
                    : (v) => setState(() => _environment = v!),
              ),
              const SizedBox(height: 16),
              if (!locked)
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    _busy
                        ? '送出中…'
                        : status == 'rejected'
                        ? '修正後重新送審'
                        : '送出平台審核',
                  ),
                ),
              if (locked) const Text('申請資料已鎖定；核准後仍需開啟收款開關，會員才可使用。'),
            ],
          ),
        ),
      ],
    );
  }
}
