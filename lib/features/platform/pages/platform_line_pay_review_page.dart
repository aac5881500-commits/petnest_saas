import 'package:flutter/material.dart';
import '../../../core/services/line_pay_service.dart';

class PlatformLinePayReviewPage extends StatefulWidget {
  const PlatformLinePayReviewPage({
    super.key,
    this.invoke = LinePayService.call,
  });
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)
  invoke;
  @override
  State<PlatformLinePayReviewPage> createState() =>
      _PlatformLinePayReviewPageState();
}

class _PlatformLinePayReviewPageState extends State<PlatformLinePayReviewPage> {
  List<Map<String, dynamic>>? _rows;
  String? _error;
  String _nextCursor = '';
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    try {
      final result = await widget.invoke('listLinePayApplications', {
        if (more) 'cursor': _nextCursor,
      });
      if (!mounted) return;
      setState(() {
        _rows = [
          ...(more
              ? _rows ?? <Map<String, dynamic>>[]
              : <Map<String, dynamic>>[]),
          ...(result['applications'] as List).map(
            (v) => Map<String, dynamic>.from(v as Map),
          ),
        ];
        _nextCursor = (result['nextCursor'] ?? '').toString();
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  Future<void> _act(Map<String, dynamic> row, String action) async {
    String reason = '';
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          {
            'approve': '核准 LINE Pay 申請',
            'reject': '退回 LINE Pay 申請',
            'suspend': '停用 LINE Pay',
            'resume': '解除平台停用',
          }[action]!,
        ),
        content: action == 'reject'
            ? TextField(
                onChanged: (value) => reason = value,
                maxLength: 500,
                decoration: const InputDecoration(labelText: '退件原因'),
              )
            : const Text('核對商店與申請環境後再操作。平台審核不代表 LINE Pay 已核准商店資格；實際連線仍須測試。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('確認'),
          ),
        ],
      ),
    );
    final text = reason.trim();
    if (approved != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.invoke('reviewLinePaySetting', {
        'shopId': row['shopId'],
        'revision': row['revision'],
        'action': action,
        'reason': text,
      });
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('LINE Pay 金流審核'),
      actions: [
        IconButton(
          onPressed: _busy ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _error != null
        ? Center(child: Text(_error!))
        : _rows == null
        ? const Center(child: CircularProgressIndicator())
        : _rows!.isEmpty
        ? const Center(child: Text('目前沒有 LINE Pay 申請'))
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('只顯示申請狀態與環境，不提供串接密鑰。'),
              ..._rows!.map((row) {
                final pending = row['reviewStatus'] == 'pending';
                final approved = row['reviewStatus'] == 'approved';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row['merchantName']}（${row['shopId']}）',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '環境：${row['environment'] == 'sandbox' ? '測試' : '正式'} ｜ 狀態：${{'draft': '待重新送審', 'pending': '待審核', 'approved': '已核准', 'rejected': '已退回'}[row['reviewStatus']] ?? row['reviewStatus']}',
                        ),
                        if ((row['rejectionReason'] ?? '')
                            .toString()
                            .isNotEmpty)
                          Text(row['rejectionReason'].toString()),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (pending) ...[
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () => _act(row, 'approve'),
                                child: const Text('核准'),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _act(row, 'reject'),
                                child: const Text('退回'),
                              ),
                            ],
                            if (approved)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _act(
                                        row,
                                        row['platformSuspended'] == true
                                            ? 'resume'
                                            : 'suspend',
                                      ),
                                child: Text(
                                  row['platformSuspended'] == true
                                      ? '解除平台停用'
                                      : '平台停用',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_nextCursor.isNotEmpty)
                TextButton(
                  onPressed: _busy ? null : () => _load(more: true),
                  child: const Text('載入更多申請'),
                ),
            ],
          ),
  );
}
