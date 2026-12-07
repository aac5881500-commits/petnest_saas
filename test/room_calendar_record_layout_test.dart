import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/features/room/widgets/room_calendar_record_layout.dart';

void main() {
  for (final width in [390.0, 1440.0, 2320.0]) {
    testWidgets('房間月曆與日期資訊響應式排列 $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RoomCalendarRecordLayout(
              header: SizedBox(height: 100, child: Text('房間 A02')),
              month: SizedBox(
                key: ValueKey('month'),
                height: 500,
                child: Text('月曆'),
              ),
              details: [
                SizedBox(
                  key: ValueKey('detail'),
                  height: 180,
                  child: Text('所選日期與操作'),
                ),
              ],
              legend: Text('狀態圖例'),
            ),
          ),
        ),
      );
      final month = tester.getRect(find.byKey(const ValueKey('month')));
      final detail = tester.getRect(find.byKey(const ValueKey('detail')));
      if (width >= 1000) {
        expect(detail.left, greaterThan(month.right));
        expect(detail.top, month.top);
        expect(month.height, 500);
      } else {
        expect(detail.top, greaterThanOrEqualTo(month.bottom));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
