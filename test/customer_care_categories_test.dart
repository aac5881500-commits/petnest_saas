import 'package:petnest_saas/features/booking/pages/booking_detail_page.dart';
import 'package:petnest_saas/core/widgets/booking_care_activity.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/care_photo_category.dart';
import 'package:petnest_saas/core/models/daily_care_photo_model.dart';
import 'package:petnest_saas/core/models/daily_care_record_model.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/features/booking/pages/customer_daily_care_photo_page.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_care_reports.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_tabs.dart';
import 'package:petnest_saas/features/booking/widgets/booking_detail/booking_detail_view_data.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_staying_daily_care_section.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'booking_care_flow_test.dart' as tasks;

BookingDetailViewData booking({int quota = 3, String status = 'checked_in'}) =>
    BookingDetailViewData.fromBooking(
      docId: 'b',
      data: {
        'shopId': 'shop',
        'status': status,
        'roomName': 'A01',
        'startDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
        'endDate': Timestamp.fromDate(DateTime(2026, 12, 3)),
        'dailyCareEntitlement': {'enabled': true, 'finalReports': quota},
      },
    );
DailyCarePhotoModel photo(String id, String taskKey, {int session = 0}) =>
    DailyCarePhotoModel.fromMap(
      id: id,
      map: {
        'shopId': 'shop',
        'bookingId': 'b',
        'taskKey': taskKey,
        'sessionIndex': session,
        'roomId': taskKey.isEmpty ? 'A01' : 'task',
        'recordDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
        'photoCleanupStatus': 'cleaned',
      },
    );
DailyCareRecordModel record(int index, {bool draft = false}) =>
    DailyCareRecordModel(
      id: 'r$index',
      shopId: 'shop',
      bookingId: 'b',
      roomId: 'A01',
      roomName: 'A01',
      recordDate: DateTime(2026, 12, 1),
      sessionIndex: index,
      sessionName: '第${index + 1}次照護',
      values: {'temperature': 28},
      petNotes: {},
      photoCount: 0,
      createdAt: null,
      updatedAt: null,
      reportStatus: draft ? 'draft' : 'completed',
    );
void main() {
  setUpAll(() async {
    await (FontLoader(
      'jfOpenHuninn',
    )..addFont(rootBundle.load('assets/fonts/jf-openhuninn-2.1.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'capture report tab with production widgets on phone and desktop',
    (tester) async {
      final directory = Platform.environment['PETNEST_CUSTOMER_CARE_CAPTURES'];
      if (directory == null) return;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final width in [390.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 1000);
        final controller = TabController(
          length: 5,
          vsync: tester,
          initialIndex: BookingDetailTab.care.index,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'jfOpenHuninn'),
            home: Scaffold(
              appBar: AppBar(title: const Text('住宿詳細')),
              body: RepaintBoundary(
                key: const ValueKey('capture'),
                child: BookingDetailTabs(
                  controller: controller,
                  view: booking(),
                  overview: const Text('overview'),
                  guests: const Text('guests'),
                  services: const Text('services'),
                  payment: const Text('payment'),
                  care: BookingDetailCareReports(
                    view: booking(),
                    setting: const DailyCareSettingModel(enabled: true),
                    bookingId: 'b',
                    recordsOverride: Stream.value([record(0), record(1)]),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final image = await tester
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('capture')),
              )
              .toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$directory/reports-${width.toInt()}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      }
    },
  );

  test('care tab requires shop enabled, eligible order and positive quota', () {
    expect(
      BookingDetailCareReports.isAvailable(
        booking(),
        const DailyCareSettingModel(enabled: true),
      ),
      isTrue,
    );
    expect(
      BookingDetailCareReports.isAvailable(
        booking(),
        const DailyCareSettingModel(enabled: false),
      ),
      isFalse,
    );
    expect(
      BookingDetailCareReports.isAvailable(
        booking(quota: 0),
        const DailyCareSettingModel(enabled: true),
      ),
      isFalse,
    );
    expect(
      BookingDetailCareReports.isAvailable(
        booking(status: 'cancelled'),
        const DailyCareSettingModel(enabled: true),
      ),
      isFalse,
    );
    expect(
      BookingDetailCareReports.isAvailable(
        booking(status: 'completed'),
        const DailyCareSettingModel(enabled: true),
      ),
      isTrue,
    );
  });
  test('photo category uses task metadata and round trips it', () {
    final medication = photo('m', 'medication:m0', session: -1);
    expect(CarePhotoCategory.of(medication), CarePhotoCategory.medication);
    expect(
      CarePhotoCategory.of(photo('s', 'service:s0', session: -1)),
      CarePhotoCategory.addons,
    );
    expect(CarePhotoCategory.of(photo('r', '')), CarePhotoCategory.reports);
    expect(
      DailyCarePhotoModel.fromMap(id: 'm', map: medication.toMap()).taskKey,
      'medication:m0',
    );
  });
  for (final width in [320.0, 1440.0]) {
    testWidgets(
      'dedicated care tab is reachable and hidden when unavailable at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = TabController(length: 5, vsync: tester);
        addTearDown(controller.dispose);
        Widget app(bool enabled) => MaterialApp(
          home: Scaffold(
            body: BookingDetailTabs(
              controller: controller,
              overview: const Text('overview'),
              guests: const Text('guests'),
              services: const Text('services'),
              payment: const Text('payment'),
              care: enabled ? const Text('report-summary') : null,
            ),
          ),
        );
        await tester.pumpWidget(app(true));
        await tester.tap(find.text('照護回報').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('report-summary').hitTestable(), findsOneWidget);
        expect(find.text('services').hitTestable(), findsNothing);
        await tester.pumpWidget(app(false));
        await tester.pumpAndSettle();
        expect(find.text('照護回報'), findsNothing);
        expect(find.text('overview').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'report overview counts expected slots and excludes drafts at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingDetailCareReports(
                  view: booking(),
                  bookingId: 'b',
                  setting: const DailyCareSettingModel(enabled: true),
                  recordsOverride: Stream.value([
                    record(0),
                    record(1),
                    record(2, draft: true),
                  ]),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('6'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('已回報'), findsNWidgets(3));
        expect(find.text('待回報'), findsNWidgets(5));
        final cards = find.byWidgetPredicate(
          (widget) =>
              widget is Material &&
              widget.key is ValueKey<String> &&
              (widget.key as ValueKey<String>).value.startsWith(
                'care-session-',
              ),
        );
        expect(cards, findsNWidgets(6));
        expect(
          tester
              .widgetList<InkWell>(
                find.descendant(of: cards, matching: find.byType(InkWell)),
              )
              .where((tile) => tile.onTap != null)
              .length,
          2,
        );
        expect(
          tester.getTopLeft(cards.at(0)).dy,
          tester.getTopLeft(cards.at(1)).dy,
        );
        if (width >= 600)
          expect(
            tester.getTopLeft(cards.at(0)).dy,
            tester.getTopLeft(cards.at(2)).dy,
          );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'original three service categories keep the combined activity and correct home offsets',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CustomerCareSections(
                reports: BookingCareActivity(
                  bookingId: 'b',
                  booking: tasks.booking(),
                  recordedOnly: false,
                ),
                medication: const Text('medication-content'),
                addons: const Text('addons-content'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('照護回報'), findsOneWidget);
      expect(find.text('每日照護動態'), findsOneWidget);
      expect(find.textContaining('依日期查看用藥與專屬服務'), findsOneWidget);
      await tester.tap(find.text('用藥安排'));
      await tester.pumpAndSettle();
      expect(find.text('medication-content'), findsOneWidget);
      expect(find.text('每日照護動態'), findsNothing);
      await tester.tap(find.text('加購內容'));
      await tester.pumpAndSettle();
      expect(find.text('addons-content'), findsOneWidget);
      for (final section in [1, 2]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomerCareSections(
                initialSection: section,
                reports: const Text('combined-content'),
                medication: const Text('medication-content'),
                addons: const Text('addons-content'),
              ),
            ),
          ),
        );
        expect(
          find.text(section == 1 ? 'medication-content' : 'addons-content'),
          findsOneWidget,
        );
        expect(find.text('combined-content'), findsNothing);
      }
    },
  );
  testWidgets('photos filter by source and retain empty category controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerDailyCarePhotoPage(
          bookingId: 'b',
          roomName: 'A01',
          photosOverride: Stream.value([
            photo('r', ''),
            photo('m', 'medication:m', session: -1),
            photo('s', 'service:s', session: -1),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<GridView>(find.byType(GridView))
          .childrenDelegate
          .estimatedChildCount,
      3,
    );
    await tester.tap(find.text('用藥 1'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<GridView>(find.byType(GridView))
          .childrenDelegate
          .estimatedChildCount,
      1,
    );
    await tester.tap(find.text('加值服務 1'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<GridView>(find.byType(GridView))
          .childrenDelegate
          .estimatedChildCount,
      1,
    );
    await tester.tap(find.text('照護回報 1'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<GridView>(find.byType(GridView))
          .childrenDelegate
          .estimatedChildCount,
      1,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('home medication and addon entries use separate destinations', (
    tester,
  ) async {
    var medication = 0;
    var addons = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StayingServiceUpdates(
            booking: tasks.booking(),
            theme: HomeThemeModel.modernDefault,
            onOpen: () => medication++,
            onOpenAddons: () => addons++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('餵藥與用藥'));
    await tester.tap(find.text('專屬加購'));
    expect(medication, 1);
    expect(addons, 1);
  });
}
