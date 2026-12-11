import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/models/platform_security_overview.dart';
import '../../../core/services/platform_security_service.dart';

typedef SecurityOverviewLoader =
    Future<PlatformSecurityOverview> Function(int hours);

class PlatformSecurityMonitorCard extends StatefulWidget {
  const PlatformSecurityMonitorCard({
    super.key,
    this.loader,
    this.autoRefresh = true,
  });
  final SecurityOverviewLoader? loader;
  final bool autoRefresh;
  @override
  State<PlatformSecurityMonitorCard> createState() => _SecurityMonitorState();
}

class _SecurityMonitorState extends State<PlatformSecurityMonitorCard> {
  PlatformSecurityOverview? _data;
  String? _error;
  bool _loading = false;
  int _hours = 24;
  int _generation = 0;
  String _filter = 'all';
  String _query = '';
  bool _expanded = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    unawaited(_reload());
    if (widget.autoRefresh) {
      _timer = Timer.periodic(const Duration(seconds: 60), (_) {
        if (mounted &&
            !_loading &&
            TickerMode.of(context) &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          unawaited(_reload());
        }
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          await (widget.loader ?? PlatformSecurityService.instance.load)(
            _hours,
          );
      if (mounted && generation == _generation) setState(() => _data = data);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = error is SecurityMonitorException
              ? error.message
              : '暫時無法取得安全紀錄，請稍後重試。',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE0E7EF)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_outlined, color: Color(0xFF1565C0)),
                    SizedBox(width: 8),
                    Text(
                      '登入安全監測',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                DropdownButton<int>(
                  value: _hours,
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value == null || value == _hours) return;
                          setState(() {
                            _hours = value;
                            _data = null;
                          });
                          unawaited(_reload());
                        },
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('最近 1 小時')),
                    DropdownMenuItem(value: 24, child: Text('最近 24 小時')),
                    DropdownMenuItem(value: 168, child: Text('最近 7 天')),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _reload,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('更新紀錄'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '查看可疑登入與重要資料異動；警示代表需要確認，不等於已遭入侵。',
              style: TextStyle(color: Color(0xFF5F6B7A)),
            ),
            const SizedBox(height: 14),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            if (_error != null)
              _notice(_error!, Icons.error_outline, Colors.red.shade700),
            if (data == null && !_loading && _error == null)
              const Text('尚無可顯示的安全紀錄。'),
            if (data != null) ...[
              _identityNotice(data),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 720
                      ? 4
                      : constraints.maxWidth >= 340
                      ? 2
                      : 1;
                  final width =
                      (constraints.maxWidth - 10 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _metric(
                        '需留意警示',
                        '${data.alertCount}',
                        width,
                        Icons.warning_amber,
                        data.alertCount > 0
                            ? Colors.orange.shade800
                            : const Color(0xFF1565C0),
                      ),
                      _metric(
                        '認證登入失敗',
                        data.identityConnected
                            ? '${data.signInFailures}'
                            : '未取得',
                        width,
                        Icons.login,
                        const Color(0xFF5B6778),
                      ),
                      _metric(
                        '工作階段建立',
                        '${data.sessions}',
                        width,
                        Icons.devices,
                        const Color(0xFF1565C0),
                      ),
                      _metric(
                        '敏感資料異動',
                        '${data.sensitiveChanges}',
                        width,
                        Icons.manage_accounts_outlined,
                        const Color(0xFF5B6778),
                      ),
                    ],
                  );
                },
              ),
              if (data.truncated)
                _notice(
                  '紀錄量較多，以下統計僅涵蓋已取得的最近紀錄。請縮短查詢期間，不能據此判斷全部事件。',
                  Icons.info_outline,
                  Colors.orange.shade800,
                ),
              if (data.alerts.isNotEmpty) ...[
                const SizedBox(height: 14),
                for (final alert in data.alerts.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '⚠ ${alert.label} · ${_taipei(alert.at)}${alert.ip.isNotEmpty ? ' · ${alert.ip}' : ''}',
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final item in const [
                    ('all', '全部事件'),
                    ('login', '登入／工作階段'),
                    ('sensitive', '敏感異動'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: _filter == item.$1,
                      onSelected: (_) => setState(() => _filter = item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: '搜尋帳號、UID、IP 或店家',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              _events(data),
              const SizedBox(height: 12),
              Text(
                '更新時間：${_taipei(data.at)}（台灣時間） · 已取得 ${data.sampled} 筆紀錄',
                style: const TextStyle(fontSize: 12, color: Color(0xFF687385)),
              ),
              if (widget.autoRefresh)
                const Text(
                  '停留此頁時每 60 秒更新；目前警示顯示於此頁，尚未設定離線通知。',
                  style: TextStyle(fontSize: 12, color: Color(0xFF687385)),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _identityNotice(PlatformSecurityOverview data) {
    if (data.identityConnected) {
      return _notice(
        '認證登入日誌已連接；未確認結果不計入登入失敗。啟用前或未保留的歷史事件無法補回。',
        Icons.fact_check_outlined,
        const Color(0xFF1565C0),
      );
    }
    final message = switch (data.identityStatus) {
      'disabled' => '登入成功／失敗原始日誌尚未啟用。目前只顯示工作階段與資料異動；「未取得」不代表沒有攻擊。',
      'permission_required' => '登入日誌尚未取得讀取授權；目前無法判斷密碼登入失敗次數。',
      'not_available' => '認證日誌來源尚未設定；目前無法判斷密碼登入失敗次數。',
      _ => '認證日誌暫時無法連線；目前無法判斷密碼登入失敗次數。',
    };
    return _notice(message, Icons.info_outline, Colors.orange.shade800);
  }

  Widget _events(PlatformSecurityOverview data) {
    final filtered = data.events.where((event) {
      if (_filter == 'sensitive' && !event.isSensitive) return false;
      if (_filter == 'login' && event.isSensitive) return false;
      return _query.isEmpty ||
          [
            event.uid,
            event.accountLabel,
            event.ip,
            event.shopId,
            event.actor,
          ].any((value) => value.toLowerCase().contains(_query));
    }).toList();
    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Text(
          data.events.isEmpty ? '此期間尚無可顯示紀錄。未啟用的來源不會計入。' : '沒有符合篩選條件的紀錄。',
        ),
      );
    }
    final shown = filtered.take(_expanded ? 20 : 5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final event in shown)
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEDF0F4))),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              isThreeLine: true,
              leading: Icon(
                event.isSensitive ? Icons.edit_document : Icons.login,
                color: const Color(0xFF53657C),
              ),
              title: Text(
                event.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${event.account}${event.shopId.isNotEmpty ? ' · 店家 ${event.shopId}' : ''}\n'
                '${_taipei(event.at)} · ${event.ip.isEmpty ? 'IP 未提供' : event.ip}\n${event.sourceLabel}',
              ),
              trailing: IconButton(
                tooltip: '查看安全事件詳情',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _details(event),
              ),
            ),
          ),
        if (filtered.length > 5)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? '收合事件' : '查看更多事件'),
          ),
        Text(
          '顯示 ${shown.length} / ${filtered.length} 筆，事件清單最多載入最近 200 筆。',
          style: const TextStyle(fontSize: 12, color: Color(0xFF687385)),
        ),
      ],
    );
  }

  Future<void> _details(PlatformSecurityEvent event) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(event.label),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('時間：${_taipei(event.at)}（台灣）'),
                Text('帳號：${event.account}'),
                if (event.uid.isNotEmpty) Text('UID：${event.uid}'),
                Text('IP：${event.ip.isEmpty ? '未提供' : event.ip}'),
                Text('來源：${event.sourceLabel}'),
                if (!event.sourceVerified)
                  const Text('來源未經驗證，不能用來判斷一定來自網站或 APP。'),
                if (event.userAgent.isNotEmpty) Text('裝置描述：${event.userAgent}'),
                if (event.actor.isNotEmpty)
                  Text('寫入身分：${event.actor}（${event.actorType}）'),
                if (event.actorType == 'system' ||
                    event.actorType == 'service_account')
                  const Text('此筆由後端寫入；服務身分不能直接視為實際操作人。'),
                if (event.target.isNotEmpty) Text('異動目標：${event.target}'),
                if (event.reasonCode.isNotEmpty)
                  Text('結果代碼：${event.reasonCode}'),
                for (final change in event.changes)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${change['field']}：${change['before']} → ${change['after']}',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('關閉'),
        ),
      ],
    ),
  );
  Widget _metric(
    String label,
    String value,
    double width,
    IconData icon,
    Color color,
  ) => SizedBox(
    width: width,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    ),
  );
  Widget _notice(String text, IconData icon, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    ),
  );
  static String _taipei(DateTime time) {
    final d = time.toUtc().add(const Duration(hours: 8));
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${pad(d.month)}-${pad(d.day)} ${pad(d.hour)}:${pad(d.minute)}:${pad(d.second)}';
  }
}
