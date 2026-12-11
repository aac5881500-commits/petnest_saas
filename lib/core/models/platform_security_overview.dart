class PlatformSecurityEvent {
  const PlatformSecurityEvent({
    required this.kind,
    required this.at,
    this.uid = '',
    this.accountLabel = '',
    this.ip = '',
    this.platform = 'unknown',
    this.sourceVerified = false,
    this.actor = '',
    this.actorType = '',
    this.target = '',
    this.shopId = '',
    this.reasonCode = '',
    this.userAgent = '',
    this.changes = const [],
  });
  final String kind,
      uid,
      accountLabel,
      ip,
      platform,
      actor,
      actorType,
      target,
      shopId,
      reasonCode,
      userAgent;
  final DateTime at;
  final bool sourceVerified;
  final List<Map<String, String>> changes;
  factory PlatformSecurityEvent.fromMap(Map<String, dynamic> data) =>
      PlatformSecurityEvent(
        kind: data['kind'] as String? ?? '',
        at: DateTime.fromMillisecondsSinceEpoch(
          (data['at'] as num?)?.toInt() ?? 0,
          isUtc: true,
        ),
        uid: data['uid'] as String? ?? '',
        accountLabel: data['accountLabel'] as String? ?? '',
        ip: data['ip'] as String? ?? '',
        platform: data['platform'] as String? ?? 'unknown',
        sourceVerified: data['sourceVerified'] == true,
        actor: data['actor'] as String? ?? '',
        actorType: data['actorType'] as String? ?? '',
        target: data['target'] as String? ?? '',
        shopId: data['shopId'] as String? ?? '',
        reasonCode: data['reasonCode'] as String? ?? '',
        userAgent: data['userAgent'] as String? ?? '',
        changes: (data['changes'] as List? ?? [])
            .whereType<Map>()
            .map(
              (v) => v.map(
                (key, value) => MapEntry(key.toString(), value.toString()),
              ),
            )
            .toList(),
      );
  bool get isSensitive => kind.endsWith('_changed');
  String get label => labels[kind] ?? '安全事件';
  String get account => accountLabel.isNotEmpty
      ? accountLabel
      : uid.isNotEmpty
      ? uid
      : '未提供帳號';
  String get sourceLabel {
    final label = switch (platform) {
      'web' => '網站',
      'android' => 'Android APP',
      'ios' => 'iOS APP',
      'windows' => 'Windows',
      'macos' => 'macOS',
      'linux' => 'Linux',
      _ => '來源未識別',
    };
    return platform == 'unknown'
        ? label
        : '$label（${sourceVerified ? '已驗證' : '未驗證'}）';
  }

  static const labels = <String, String>{
    'sign_in_success': '認證登入成功',
    'sign_in_failure': '認證登入失敗',
    'sign_in_unknown': '登入結果未確認',
    'session_established': '工作階段建立',
    'session_replaced': '工作階段被取代',
    'session_conflict': '登入裝置衝突',
    'session_denied': '工作階段遭拒',
    'account_locked': '帳號已鎖定',
    'account_recovered': '帳號已復原',
    'bank_settings_changed': '收款設定變更',
    'shop_permissions_changed': '店家成員權限變更',
    'platform_permissions_changed': '平台人員權限變更',
    'payment_changed': '付款紀錄變更',
    'points_changed': '會員點數變更',
    'repeated_failures': '同一 IP 密集登入失敗',
    'success_after_failures': '多次失敗後登入成功',
  };
}

class PlatformSecurityOverview {
  const PlatformSecurityOverview({
    required this.at,
    required this.identityStatus,
    this.signInFailures = 0,
    this.signInSuccesses = 0,
    this.sessions = 0,
    this.sensitiveChanges = 0,
    this.alertCount = 0,
    this.sampled = 0,
    this.truncated = false,
    this.alerts = const [],
    this.events = const [],
  });
  final DateTime at;
  final String identityStatus;
  final int signInFailures,
      signInSuccesses,
      sessions,
      sensitiveChanges,
      alertCount,
      sampled;
  final bool truncated;
  final List<PlatformSecurityEvent> alerts, events;
  bool get identityConnected => identityStatus == 'connected';
  factory PlatformSecurityOverview.fromMap(Map<String, dynamic> data) {
    final counts = data['counts'] as Map? ?? {};
    final sources = data['sources'] as Map? ?? {};
    List<PlatformSecurityEvent> events(String key) => (data[key] as List? ?? [])
        .whereType<Map>()
        .map((v) => PlatformSecurityEvent.fromMap(Map<String, dynamic>.from(v)))
        .toList();
    return PlatformSecurityOverview(
      at: DateTime.fromMillisecondsSinceEpoch(
        (data['at'] as num?)?.toInt() ?? 0,
        isUtc: true,
      ),
      identityStatus:
          (sources['identity'] as Map?)?['status'] as String? ?? 'unavailable',
      signInFailures: (counts['signInFailures'] as num?)?.toInt() ?? 0,
      signInSuccesses: (counts['signInSuccesses'] as num?)?.toInt() ?? 0,
      sessions: (counts['sessions'] as num?)?.toInt() ?? 0,
      sensitiveChanges: (counts['sensitiveChanges'] as num?)?.toInt() ?? 0,
      alertCount: (counts['alerts'] as num?)?.toInt() ?? 0,
      sampled: (data['sampled'] as num?)?.toInt() ?? 0,
      truncated: data['truncated'] == true,
      alerts: events('alerts'),
      events: events('events'),
    );
  }
}
