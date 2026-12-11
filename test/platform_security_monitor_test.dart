import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/platform_security_overview.dart';
import 'package:petnest_saas/core/services/platform_security_service.dart';
import 'package:petnest_saas/features/platform/widgets/platform_security_monitor_card.dart';

PlatformSecurityOverview fixture({
  String status = 'connected',
  bool truncated = false,
}) => PlatformSecurityOverview(
  at: DateTime.utc(2026, 12, 8, 8),
  identityStatus: status,
  signInFailures: 10,
  sessions: 2,
  sensitiveChanges: 1,
  alertCount: 1,
  sampled: 12,
  truncated: truncated,
  alerts: [
    PlatformSecurityEvent(
      kind: 'repeated_failures',
      at: DateTime.utc(2026, 12, 8, 8),
      ip: '192.0.2.10',
    ),
  ],
  events: [
    PlatformSecurityEvent(
      kind: 'sign_in_failure',
      at: DateTime.utc(2026, 12, 8, 8),
      accountLabel: 'a***@example.com',
      ip: '192.0.2.10',
      platform: 'web',
    ),
    PlatformSecurityEvent(
      kind: 'bank_settings_changed',
      at: DateTime.utc(2026, 12, 8, 7),
      uid: 'example-member',
      actor: 'service@example.com',
      actorType: 'system',
      shopId: 'A',
      changes: const [
        {'field': 'accountNumber', 'before': '****1234', 'after': '****5678'},
      ],
    ),
  ],
);
Widget host(Widget child, {double scale = 1}) => MaterialApp(
  theme: ThemeData(
    fontFamily: Platform.environment.containsKey('SECURITY_MONITOR_PREVIEW')
        ? 'SecurityPreview'
        : null,
  ),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: SingleChildScrollView(child: child),
    ),
  ),
);
void main() {
  setUpAll(() async {
    if (!Platform.environment.containsKey('SECURITY_MONITOR_PREVIEW')) return;
    for (final spec in [
      ('SecurityPreview', 'C:/Windows/Fonts/msjh.ttc'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ),
    ]) {
      final bytes = await File(spec.$2).readAsBytes();
      final loader = FontLoader(spec.$1)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });
  test('model keeps unverified platform and unavailable source distinct', () {
    final model = PlatformSecurityOverview.fromMap({
      'sources': {
        'identity': {'status': 'disabled'},
      },
      'events': [
        {
          'kind': 'sign_in_failure',
          'at': 1000,
          'platform': 'web',
          'sourceVerified': false,
        },
      ],
    });
    expect(model.identityConnected, false);
    expect(model.events.single.sourceLabel, '網站（未驗證）');
  });
  testWidgets(
    'unavailable auth source shows not obtained instead of zero attacks',
    (tester) async {
      await tester.pumpWidget(
        host(
          PlatformSecurityMonitorCard(
            autoRefresh: false,
            loader: (_) async => fixture(status: 'disabled'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('登入安全監測'), findsOneWidget);
      expect(find.text('未取得'), findsOneWidget);
      expect(find.textContaining('不代表沒有攻擊'), findsOneWidget);
      expect(find.textContaining('2026-12-08 16:00:00'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('event filters and search only show matching private events', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        PlatformSecurityMonitorCard(
          autoRefresh: false,
          loader: (_) async => fixture(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('敏感異動'));
    await tester.tap(find.text('敏感異動'));
    await tester.pumpAndSettle();
    expect(
      find.text('認證登入失敗'),
      findsOneWidget,
    ); // metric label remains, login event row is filtered
    expect(find.text('收款設定變更'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'does-not-exist');
    await tester.pump();
    expect(find.text('沒有符合篩選條件的紀錄。'), findsOneWidget);
  });
  testWidgets(
    'details show masked changes and do not mistake service account for operator',
    (tester) async {
      await tester.pumpWidget(
        host(
          PlatformSecurityMonitorCard(
            autoRefresh: false,
            loader: (_) async => fixture(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final detail = find.byTooltip('查看安全事件詳情').last;
      await tester.ensureVisible(detail);
      await tester.tap(detail);
      await tester.pumpAndSettle();
      expect(find.textContaining('****1234 → ****5678'), findsOneWidget);
      expect(find.textContaining('服務身分不能直接視為實際操作人'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('loading, failed refresh and retry preserve honest state', (
    tester,
  ) async {
    var calls = 0;
    final initial = Completer<PlatformSecurityOverview>();
    await tester.pumpWidget(
      host(
        PlatformSecurityMonitorCard(
          autoRefresh: false,
          loader: (_) {
            calls++;
            if (calls == 1) return initial.future;
            if (calls == 2) throw const SecurityMonitorException('測試連線失敗');
            return Future.value(fixture());
          },
        ),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    initial.complete(fixture());
    await tester.pumpAndSettle();
    await tester.tap(find.text('更新紀錄'));
    await tester.pumpAndSettle();
    expect(find.text('測試連線失敗'), findsOneWidget);
    expect(find.textContaining('更新時間：'), findsOneWidget);
    await tester.tap(find.text('更新紀錄'));
    await tester.pumpAndSettle();
    expect(find.text('測試連線失敗'), findsNothing);
    expect(calls, 3);
  });
  testWidgets(
    'period selector requests bounded range and truncated results are labelled',
    (tester) async {
      final hours = <int>[];
      await tester.pumpWidget(
        host(
          PlatformSecurityMonitorCard(
            autoRefresh: false,
            loader: (h) async {
              hours.add(h);
              return fixture(truncated: true);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('僅涵蓋已取得'), findsOneWidget);
      await tester.tap(find.text('最近 24 小時'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最近 1 小時').last);
      await tester.pumpAndSettle();
      expect(hours, [24, 1]);
    },
  );
  for (final width in [320.0, 1200.0]) {
    testWidgets('responsive card at $width with large text has no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          RepaintBoundary(
            key: key,
            child: PlatformSecurityMonitorCard(
              autoRefresh: false,
              loader: (_) async => fixture(),
            ),
          ),
          scale: 1.4,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final folder = Platform.environment['SECURITY_MONITOR_PREVIEW'];
      if (folder != null) {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(folder).create(recursive: true);
          await File(
            '$folder/security-monitor-${width.toInt()}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  }
}
