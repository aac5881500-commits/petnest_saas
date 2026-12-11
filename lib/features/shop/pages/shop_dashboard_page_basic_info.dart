part of 'shop_dashboard_page.dart';

/// ===== 貓咪旅店分頁 =====
const _orderManagementId = 'AdminBookingListPage';

const _orderSubpages = {
  'order-today-care': (OrderManagementView.today, '今日照護', Icons.today_outlined),
  'order-rooms': (OrderManagementView.rooms, '房況', Icons.meeting_room_outlined),
  'order-reports': (
    OrderManagementView.reports,
    '回報',
    Icons.assignment_outlined,
  ),
};
