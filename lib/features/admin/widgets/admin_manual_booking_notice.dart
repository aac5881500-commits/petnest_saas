// 手動訂單入口提醒；略過狀態僅儲存在目前裝置，依帳號、店家與台灣日期區分。
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminManualBookingNotice {
  AdminManualBookingNotice._();

  static String preferenceKey(String shopId, String userId) =>
      'admin_manual_booking_notice_${Uri.encodeComponent(userId)}_${Uri.encodeComponent(shopId)}';

  static String taipeiDay(DateTime now) {
    final day = now.toUtc().add(const Duration(hours: 8));
    return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String shopId,
    required String userId,
    DateTime? now,
  }) async {
    final key = preferenceKey(shopId, userId);
    final today = taipeiDay(now ?? DateTime.now());
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      if (prefs.getString(key) == today) return true;
    } catch (error) {
      debugPrint('手動訂單提醒偏好讀取失敗：$error');
    }
    if (!context.mounted) return false;
    bool hideToday = false;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('手動訂單使用提醒'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('由店員代客建立住宿或安親訂單，請先確認客人身分與收款安排。'),
                  const SizedBox(height: 16),
                  const Text(
                    '已註冊 APP 的會員',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    '請搜尋並選用原會員資料，避免重複建立。點數依會員資格與店家設定使用；目前手動建單不提供選用優惠券。',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '尚未註冊 APP 的客人',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    '可快速填寫會員與寵物資料。無法使用或累積 APP 會員點數，請由店員與客人確認現場收款或轉帳安排。',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '付款與訂單確認',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    '付款方式依店家已啟用的設定提供。綠界信用卡、ATM 虛擬帳號、超商代碼等線上付款，須由 APP 會員在客戶端操作付款。建立訂單或選擇付款方式、訂金或全額，不代表已收款；請以實際付款結果或人工確認入帳為準。送出前請核對日期、房型、加購、應收金額、必填表單與條款簽署方式。',
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('今天不再顯示'),
                    subtitle: const Text('僅限目前帳號、店家與裝置；隔天自動恢復提醒。'),
                    value: hideToday,
                    onChanged: (value) =>
                        setState(() => hideToday = value ?? false),
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('了解，開始手動訂單'),
            ),
          ],
        ),
      ),
    );
    if (proceed != true) return false;
    if (hideToday) {
      try {
        await prefs?.setString(key, taipeiDay(now ?? DateTime.now()));
      } catch (error) {
        debugPrint('手動訂單提醒偏好儲存失敗：$error');
      }
    }
    return true;
  }
}
