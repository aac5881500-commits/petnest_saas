// 檔案名稱：lib/features/support/contact_case_labels.dart
// 功能說明：聯絡平台案件的狀態文字、摘要與訊息左右判斷。

const List<String> contactCaseCategories = <String>[
  '功能問題',
  '帳號 / 權限',
  '店家資料',
  '訂單 / 預約',
  '付款 / 訂金',
  '建議回饋',
  '其他',
];

// 店主意見分類獨立於會員分類；既有案件保留原分類。
const List<String> shopContactCaseCategories = <String>[
  '功能建議',
  '排版建議',
  'BUG 回報',
  ...contactCaseCategories,
];

// 類型先選、內容後填；其他協助也有自己的獨立入口。
const List<String> contactFeedbackGroups = ['功能建議', '排版建議', 'BUG 回報', '其他'];

String contactGroupTitle(String category) => switch (category) {
  '功能建議' => '功能許願',
  '排版建議' => '介面與排版',
  '其他' => '其他協助',
  _ => category,
};

List<(String, String)> contactSubcategories(String category) =>
    switch (category) {
      'BUG 回報' => const [
        ('預約與訂單', '無法預約、訂單顯示異常'),
        ('付款與訂金', '付款失敗、金額不正確'),
        ('會員與寵物', '資料儲存、查詢異常'),
        ('訊息與通知', '訊息收不到、通知延遲'),
        ('畫面與操作', '按鈕無反應、頁面錯誤'),
        ('其他異常', '以上都不符合的問題'),
      ],
      '功能建議' => const [
        ('預約與營運', '預約、房務、照護與日常管理'),
        ('會員與服務', '會員、寵物、優惠與服務體驗'),
        ('報表與整合', '統計分析、資料匯出與外部串接'),
        ('其他功能想法', '分享你希望增加的新功能'),
      ],
      '排版建議' => const [
        ('手機使用體驗', '文字大小、按鈕與手機版面'),
        ('桌機使用體驗', '資訊排列、表格與工作區'),
        ('操作流程', '選單位置、步驟與資訊層級'),
        ('其他介面建議', '其他希望改善的畫面'),
      ],
      _ => const [
        ('帳號與權限', '登入、員工權限與帳號協助'),
        ('店家資料', '店家資訊與設定問題'),
        ('訂單與付款諮詢', '詢問預約、訂金與款項處理'),
        ('其他事項', '其他需要平台協助的事情'),
      ],
    };

String contactCaseCategoryLabel(Map<String, dynamic> data) {
  final category = (data['category'] ?? '未分類').toString();
  final detail = (data['subcategory'] ?? '').toString().trim();
  return detail.isEmpty ? category : '$category · $detail';
}

const String contactLayoutNotice =
    '平台會綜合各店主的意見評估，提出建議不代表一定採用或承諾完成時間。'
    '若確定調整排版，將供全平台店主共同使用，無法只為單一店家套用或提供個別專用版本。';

String contactCategoryHint(String category) => switch (category) {
  '功能建議' => '你希望增加什麼功能？目前如何處理？這項功能能解決什麼困擾？',
  '排版建議' => '請說明頁面位置、目前不方便的地方，以及希望如何調整，可附截圖。',
  'BUG 回報' => '請提供發生頁面、操作步驟、預期結果與實際情況，以及裝置／瀏覽器，可附截圖。',
  _ => '請說明遇到的問題、頁面位置與需要平台協助的事項。',
};

bool contactCategoryMatches(Map<String, dynamic> data, String category) =>
    category == 'all' || (data['category'] ?? '未分類').toString() == category;

const List<String> contactPlatformQuickReplies = <String>[
  '您好，已收到您的問題，我們會協助確認。',
  '請補充操作步驟及畫面截圖，方便我們確認。',
  '目前已完成處理，請您再試一次。',
];

const int contactMessagePageSize = 30;

String contactCaseStatusLabel(String status) {
  switch (status) {
    case 'open':
      return '待處理';
    case 'processing':
      return '處理中';
    case 'closed':
      return '已結案';
    default:
      return status.trim().isEmpty ? '待處理' : status;
  }
}

String contactCaseSummary(Map<String, dynamic> data) {
  final String last = (data['lastMessage'] ?? '').toString().trim();
  if (last.isNotEmpty) {
    return last;
  }
  final String content = (data['content'] ?? '').toString().trim();
  if (content.isNotEmpty) {
    return content;
  }
  return '尚無內容';
}

String contactOpeningSenderType(String source) {
  if (source == 'member') {
    return 'member';
  }
  if (source == 'platform') {
    return 'platform';
  }
  return 'shop_owner';
}

bool contactBubbleIsMine({
  required bool platformViewer,
  required String senderType,
  bool memberViewer = false,
}) {
  if (platformViewer) {
    return senderType == 'platform';
  }
  return senderType == (memberViewer ? 'member' : 'shop_owner');
}

String contactSenderLabel(String senderType) {
  switch (senderType) {
    case 'platform':
      return '平台客服';
    case 'member':
      return '會員';
    default:
      return '店主';
  }
}

String contactDayLabel(DateTime time) {
  final String month = time.month.toString().padLeft(2, '0');
  final String day = time.day.toString().padLeft(2, '0');
  return '${time.year}/$month/$day';
}

String contactClockLabel(DateTime time) {
  final String hour = time.hour.toString().padLeft(2, '0');
  final String minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
