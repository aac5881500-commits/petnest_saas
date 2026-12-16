# 交接：claude.ai 對話紀錄重點（2026-11-30 ～ 2026-12-11）

這份是使用者在 claude.ai 跟 Claude 討論的結論，交給本機 Claude Code 繼續做。內容是當時的狀態，**動手前請先用 git 和實際檔案確認是否已改變**。

---

## 1. 專案整體評估（2026-11-30）

- 規模：`lib/` 約 1,160 個 Dart 檔、15MB；Functions 依功能分模組；Flutter 測試 380+ 個、Functions 測試約 50 個。
- 優點：功能完整、金流和點數等關鍵邏輯有測試、有功能文件（`docs/`）。
- 待改進：
  1. 頁面檔案過大，例如 `shop_dashboard_page.dart` 約 4,100 行、`shop_booking_page.dart` 數千行，大量 `setState` 和頁面內直接呼叫 Firestore。建議改到哪拆到哪，資料存取搬到 `core/services`。
  2. `firestore.rules` 8,000 行左右，建議補 Emulator 規則測試，至少測「A 店讀不到 B 店資料」。
  3. `.gitignore` 有 `*.lock`，導致 `pubspec.lock`、`functions/package-lock.json` 的變動不會被追蹤，建議移除這行。
  4. 根目錄雜檔多：`flutter_*.log`、129MB 的 `upload_for_chatgpt.zip`、部署 log。

## 2. 資安／權限審查

Claude 與 Codex 各自審查後合併，2026-12-08 複查時的狀態如下。

**已修好（12/08 確認過檔案）**
1. 🔴 店主偽造 `shop_members` 文件取得他店權限 → 建立時綁定 `memberId == shopId_uid`，`isShopMember` 也會核對文件內容（Firestore 與 Storage 都改了）
2. 🟠 任何員工都能改店家銀行帳號 → 銀行和訂金欄位只限店主修改
3. 🟠 點數兌換可以不扣點 → `point_redemptions`、`member_points`、`member_point_logs` 前端都不能寫，改走 `exchangePointReward`、`adjustMemberPoints`
4. 🟠 客人可以直接寫入訂單、夾帶價格和付款欄位 → `bookings` 的 create 改成 false，前端走 `createStayBooking`
5. 🟠 員工可以覆寫他店客人的寵物 → 更新時檢查原本的 shopId
6. 🟡 店員可以在前端直接確認付款 → 改走 `confirmManualBookingPayment`

**當時還沒修（次要）**
- #6 約 56 條寫入規則只檢查「是這家店的員工」，APP 裡的權限開關在 API 層沒有生效（優惠券、房型、價格等）
- #7 會員文件白名單用 `changedKeys()`，應改用 `affectedKeys()`；建立會員時也沒有限制欄位
- #8 `storage.rules` 的 `booking_images`：客人可以覆寫或刪除匯款證明
- #10 `storage.rules` 的 root admin 多了一個 UID `LTk2AdDOAIVGhlkt97fnbD5TXIf1`，Firestore 和 Functions 只認 `7FNrECQeqAca9Vu8lBBzTSdcJcg1`。**要請使用者確認這個帳號是誰的**

⚠️ `firestore.rules` 在 12/08 之後又被修改過，請重新確認以上狀態。也不確定以上修正是否已部署到線上。

**做得好的部分**：`payments`、商城訂單前端完全不能寫；綠界回呼有驗證 CheckMacValue（timing-safe 比對）、比對金額、用交易防止重複入帳；店家只能由後端建立；兩份規則最後都有一律拒絕的保底。

## 3. 排版問題清單（2026-12-11 實際瀏覽 localhost）

**平台層**
- 登入頁、我的店家、會員中心配色各不相同（藍紫、奶油磚紅、紫色漸層），應統一成 PetNest 品牌色
- 我的店家：大塊空白的店家照片佔位區；店名斷成「（請勿／預約）」；同時顯示「公開中」和「休息中」容易混淆
- 會員中心：最上面放「幫助與支援」等最少用的功能，常用功能被擠到下面

**店家後台**
- 進後台先看到方案和設定入口，缺少「今日總覽」（今天入住、退房、待確認、要吃藥的貓）
- 「今日營運」只是一排連結，沒有把數字直接顯示在上面
- 房況是「選一間房 → 看月曆」，建議改成「房間 × 日期」的橫向表格
- 訂單詳細：「入住與訂單操作」標題重複兩層，「取消訂單」出現兩次
- 訂單頁：計數框、9 個篩選標籤、今日入住那一行，同樣的狀態資訊重複三次；今日照護頁也有 9 個都是 0 的標籤
- 1280px 寬度下，側欄＋列表＋詳細三欄太擠
- 後台主色是藍紫，但「入住」按鈕是另一種亮藍

**店家前台（以 SHOP0017 的「C 貓咪日常誌」模板為例）**
- 預約按鈕和「全部房型」等連結是固定藍色，沒有跟著店家主題
- 首頁區塊 11 個以上，標題重複（「常見問題」裡又有「常見問題」卡、「旅客好評」底下又寫「顧客評價」）
- 空區塊照樣顯示（「尚未有公開評價」、空的商城）
- 主視覺圖片內建文字被裁掉（店家上傳的圖）
- logo 旁標語斷行，愛心單獨掉到下一行
- 兩顆浮動按鈕壓到內容
- 預約頁第一屏是大圖和點數規則，選貓和選日期要往下滑才找得到
- 進會員中心時畫面風格突然改變，沒有「回到 ○○ 旅宿」的過場
- 開發環境出現 `Unable to load asset: AssetManifest.bin.json`，圖片載不出來，疑似熱重載後資源沒同步，重新 `flutter run` 應該就好

## 4. 前台模板統一改造（下一個主要任務）

**結論**：一套模板要管到底，首頁 → 房型 → 預約 → 完成頁風格一致；模板只換外觀，流程所有店共用；模板收斂成 3～5 套。

**程式碼的三個根本原因**
1. `ShopFrontendThemeScope` 只提供 InheritedWidget，**沒有包 `Theme(...)`**，所以 Material 元件吃到全域的 `PetNestAppTheme`。用 `Navigator.push` 開的新頁也不在 scope 裡面。
2. 預約頁有獨立的 `BookingPageAppearance`（9 × 5 × 12 × 3 × 2 × 色彩模式），首頁模板（`home_appearance_preset.dart`）套用時**不會設定預約頁**。環境、關於、房型介紹、入住前準備、每日照護、商城也各有獨立的外觀 model。
3. 預約元件寫死的色碼約 70 處，`Colors.blue` 這類內建顏色約 30 處。

**完整的 5 階段指令**：見 `docs/claude_storefront_template_plan.md`。

## 5. 設計稿

Claude 做了客人端首頁的手機設計稿：https://claude.ai/artifact/9geDty5dRr7E1fwD4v5tqU
- 奶油底 `#FBF6EE`、可可棕文字 `#3A2A20`、柿子橘重點色 `#B8521F`、鼠尾草綠 `#46613F`
- 標題用 Noto Serif TC，內文用 Noto Sans TC
- 結構：頂部 logo 和通知 → 大圖主視覺加浮動訂房查詢卡（入住、退房、貓咪數）→ 4 格快速入口 → 「住宿中」照護日誌狀態卡 → 房型橫滑卡片 → 環境兩欄圖文 → 旅店消息 → 關於我們 → 底部選單（中間是浮起的預約圓鈕）

## 6. 其他提醒

- 使用者同時用 Codex 開發，**不要同時改同一個專案**。
- 使用者偏好白話繁體中文、條列清楚。
- 測試帳號資訊請直接問使用者，不要寫進檔案。
