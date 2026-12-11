/// Owner-facing messages for the location callable. Never expose SDK codes.
String shopLocationSaveError(String code, String? message) {
  switch (code) {
    case 'internal':
    case 'not-found':
    case 'unimplemented':
      return '位置儲存服務尚未就緒，請聯絡平台確認服務已部署。選取的位置已保留，可稍後重試。';
    case 'unauthenticated':
      return '登入已失效，請重新登入後再儲存位置。';
    case 'permission-denied':
      return message != null && message.contains(RegExp(r'[\u4e00-\u9fff]'))
          ? message
          : '目前帳號無法儲存位置，請確認使用店主帳號登入。';
    case 'failed-precondition':
      return '店家地址或設定已變更，請關閉視窗後重新開啟確認位置。';
    case 'unavailable':
    case 'deadline-exceeded':
      return '儲存服務暫時無法連線，選取的位置已保留，請稍後重試。';
    default:
      return '位置儲存失敗，選取的位置已保留，請稍後重試。';
  }
}
