# 任務：讓店家前台「一套模板管到底」（首頁 → 房型 → 預約 → 完成頁）

專案：`C:\flutter_apps\petnest_saas`（Flutter + Firebase）

## 背景與目標

PetNest 分三層：
- **平台**：登入、找店、我的店家、會員中心，使用 PetNest 統一風格
- **店家後台**：店主管理用
- **店家前台**：首頁、房型、整個預約流程，每家店用不同模板

這次只改**店家前台**。目標：店主選一套模板後，首頁、房型、住宿預約、安親預約、預約完成頁的外觀全部一致，按鈕、連結、進度條、選取狀態都跟著該店主題色。**預約流程的步驟、欄位、計價、付款、Firestore 寫入邏輯一律不改**，只改外觀。

## 已確認的問題（請先自行驗證再動手）

1. **店家主題沒有覆蓋 Material 主題**
   - `lib/core/widgets/shop_frontend_theme_scope.dart` 只提供 `ShopFrontendThemeInherited`（InheritedWidget），沒有包 `Theme(...)`。
   - 全域主題是 `lib/core/theme/petnest_app_theme.dart`（`main.dart` 第 210 行 `theme: PetNestAppTheme.build()`）。
   - 因此 `FilledButton`、`TextButton`、`LinearProgressIndicator`、`Checkbox`、`Chip`、輸入框 focus 等元件，都會吃到全域色，不會跟著店家主題變。實際畫面上，前台的「預約」按鈕、「全部房型」、「查看全部評價」、「逛逛商城」連結，以及預約頁的「下一步」和進度條，都是固定藍色。
2. **InheritedWidget 傳不進用 `Navigator.push` 開啟的新頁面**
   - 新 route 掛在 root Navigator 底下，不在 scope 裡面。例如 `shop_booking_entry_page.dart`、`shop_daycare_booking_page.dart`、`booking_success_page.dart` 都有 `Navigator.push`。請確認每個前台頁面推出去之後，是否還拿得到店家主題。
3. **預約流程有自己一套獨立外觀，跟首頁模板沒有連動**
   - `lib/core/models/booking_page_appearance.dart`：style（9 種）× serviceStyle（5 種）× calendarStyle（12 種）× calendarPresentation（3 種）× calendarDensity（2 種）× 顏色模式（template / page / custom）。
   - `lib/core/models/home_appearance_preset.dart` 的快速模板（creamOrange、catDiary、storybookCottage、classic、minimal、booking、brand、warm）套用時，**完全不會設定預約頁外觀**。
   - 環境介紹、關於我們、房型介紹、入住前準備、每日照護、商城也各有獨立的外觀 model：`environment_page_appearance`、`about_page_template`、`room_intro_appearance`、`pre_arrival_appearance`、`daily_care_appearance_preset`、`store_appearance_model`。
4. **預約流程元件寫死顏色**（`Color(0x…)` 次數 / `Colors.blue|indigo|purple|…` 次數）：
   - `booking_member_coupon_ui.dart`：1 / 13
   - `booking_campaign_ui.dart`：10 / 4
   - `booking_quick_template_surface.dart`：12 / 0
   - `addon_item_card.dart`：8 / 0
   - `booking_room_type_options.dart`：8 / 0
   - `booking_addon_section.dart`：2 / 6
   - `booking_editorial_design.dart`：5 / 0
   - `booking_template_pet_grid.dart`：4 / 0
   - `terms_confirmation_card.dart`：4 / 0
   - `daycare_date_card.dart`：0 / 4
   - `shop_booking_page_helpers_workspace.dart`：0 / 4
   - `booking_pet_section.dart`：3 / 0
   - `daily_care_upgrade_card.dart`：3 / 0
   - `daycare_addon_selector.dart`：3 / 2
   - `booking_entry_service_card.dart`、`booking_room_type_section.dart`：各 0 / 2
   - 另外 `booking_date_section.dart`、`booking_calendar_dialog.dart`、`booking_points_redeem_section.dart`、`booking_success_content.dart`、`shop_booking_page_helpers_steps.dart` 也零星有寫死的顏色。
   - 以上檔案都在 `lib/features/shop/widgets/booking/` 或 `lib/features/shop/pages/`。首頁、底部選單、商城頁面也請用同樣方式掃一遍。

## 開始前

- 目前工作區有未提交的變更，而且 `petnest_app_theme.dart`、`booking_service_options.dart`、`shop_booking_entry_page.dart` 今天剛被修改過。請先把現有變更整理好並 commit，再從新分支 `feature/storefront-unified-template` 開始。
- 每個階段完成都要 `flutter analyze` 零新增錯誤，並 commit 一次，不要一次改全部。
- 每階段結束回報：改了哪些檔案、還剩哪些沒改、截圖（至少：首頁、預約第 1 步、預約完成頁）。

---

## 第 1 階段：店家主題接管 Material 主題（最優先）

1. 在 `ShopFrontendTheme` 新增 `ThemeData toMaterialTheme(ThemeData base)`，把店家色對應到：
   - `colorScheme`：`primary` = buttonColor，`onPrimary` = onPrimaryColor，`secondary` = secondaryColor，`surface` = cardColor，`onSurface` = titleColor，`onSurfaceVariant` = subtitleColor，`outline` / `outlineVariant` = borderColor，`primaryContainer` = primarySoft，`error` = errorColor
   - `scaffoldBackgroundColor` = pageBackgroundColor
   - `textTheme` 的 body / display 顏色
   - Filled / Elevated / Outlined / Text 按鈕、`progressIndicatorTheme`、`checkboxTheme`、`radioTheme`、`switchTheme`、`chipTheme`（選取狀態）、`inputDecorationTheme` focus 邊框、`datePickerTheme`、`bottomSheetTheme`、`dialogTheme`、`navigationBarTheme`、`floatingActionButtonTheme`
   - 保留 `PetNestAppTheme` 原本的形狀、尺寸、間距，只換顏色。
2. `ShopFrontendThemeScope` 在 `ShopFrontendThemeInherited` 外層包 `Theme(data: theme.toMaterialTheme(Theme.of(context)))`。
3. 解決 route 傳不下去的問題：做一個共用的推頁函式，例如 `pushStorefrontPage(context, page)`。它要讀取目前的 `ShopFrontendTheme` 和店家 id，並把新頁面包進同一個 scope。**把前台所有 `Navigator.push` / `pushReplacement` / `pushAndRemoveUntil` 都改用它**，包含住宿預約、安親預約、確認頁、完成頁、房型詳細、商城、入住前準備。
   - 前台推到平台頁面時（例如會員中心、登入）**不要**包店家主題。
4. 驗收：換兩種差異很大的主題色，例如橘色和深綠，首頁的「預約」按鈕、所有「查看全部」連結、預約頁的「下一步」、進度條、日期選取、勾選框、完成頁按鈕，都要跟著變色。

## 第 2 階段：清掉前台寫死的顏色

1. 上面列出的檔案，以及首頁、底部選單、商城的前台元件，所有 `Color(0x…)` 和 `Colors.xxx` 都改用：
   - `Theme.of(context).colorScheme.*`，或
   - `ShopFrontendTheme.of(context)` 的 token
2. 例外：成功、警告、錯誤這類語意色，統一用 `ShopFrontendTheme.successColor`、`warningColor`、`errorColor`（以及對應的 soft 色），不要各檔案自己定義。透明度、陰影可以保留黑色，加 alpha。
3. 新增檢查用的測試，例如 `test/storefront_no_hardcoded_colors_test.dart`：掃描前台相關資料夾，出現 `Colors.blue|indigo|purple|deepPurple|lightBlue|teal` 或未列入白名單的 `Color(0x` 就失敗。之後新寫的程式也不會再寫死顏色。
4. 驗收：測試通過；換主題色後，預約流程裡沒有任何藍色或紫色殘留。

## 第 3 階段：模板套用要涵蓋預約流程與其他前台頁面

1. 新增「前台模板組合」的概念。每個 `HomeAppearancePreset` 除了首頁設定，還要定義一組：
   - `BookingPageAppearance`（style、serviceStyle、calendarStyle、calendarPresentation、calendarDensity）
   - 環境介紹、關於我們、房型介紹、入住前準備、每日照護、商城的外觀
2. 店主在「快速套用前台風格」選一個模板，就**一次寫入所有頁面的外觀設定**。
3. 預約頁的 `suiteColorMode` 預設 `'frontend'`、`calendarColorMode` 預設 `'page'`，讓顏色預設跟著前台主題。
4. 原本的細項設定保留，但收進「進階設定」。店主改了細項後，顯示「已調整，與模板不同」，並提供「恢復模板設定」按鈕。
5. **資料相容**：已經存檔的店家不自動改動，只有店主重新套用模板時才寫入新設定。不要改 Firestore 結構以外的東西，也不要動 `firestore.rules`。
6. 驗收：套用 catDiary 和 creamOrange 兩個模板，分別走一次首頁 → 房型 → 住宿預約 3 步 → 完成頁、首頁 → 安親預約 → 確認頁，每一頁的風格都要一致。

## 第 4 階段：模板精簡與防呆

1. 模板數量收斂成 **3～5 套完整模板**，每套都要在所有前台頁面測過。其餘先隱藏，不要刪程式碼。日曆樣式只開放該模板適合的 2～3 種。
2. **空內容自動隱藏**：沒有評價、商城沒有商品、沒有消息、沒有常見問題時，首頁不要顯示該區塊，也不要顯示「尚未有公開評價」這種空狀態給客人看。店主在後台預覽時，可以顯示淡色提示「此區塊目前不會顯示給客人」。
3. **標題不要重複**：區塊標題和卡片標題一樣時只留一個，例如「常見問題」區塊裡又有一張「常見問題」卡片，以及「旅客好評」底下又寫「顧客評價」。
4. **浮動按鈕**：前台同時只保留一顆浮動按鈕，並確保內容底部留出足夠空間，不被浮動按鈕或底部選單遮住。
5. **主視覺圖片裡的文字會被裁掉**：測試店家 SHOP0017 首頁右側的貓咪主視覺，圖片本身內建「入住，像家一樣」的字，在手機上被裁成「入住，／家一樣」，也跟左側標題重複。這張圖不在 `assets/`，應該是店家上傳的。請做到：
   - 模板內建素材一律不放文字，文字交給程式排版
   - 主視覺的圖片預設 `BoxFit.cover` 時，優先保留中央區域
   - 店家上傳主視覺的地方加一行提示：「建議使用沒有文字的照片，文字可在下方欄位輸入」
6. **預約頁第一屏**：進入住宿預約頁，第一眼就要看到選貓和選日期。主視覺大圖和「本店點數規則」卡片縮小，或移到下方。
7. 首頁頂部 logo 旁的標語不要斷行，放不下就隱藏。

## 第 5 階段：前台到會員中心的過場

會員中心屬於平台，不套店家主題。從店家前台點底部「會員」進入時：
- 頂部要明確顯示 PetNest 標誌或「PetNest 會員中心」
- 返回鍵文字寫「回到 {店名}」，按了要回到原本那家店的前台

## 不要做的事

- 不改預約、安親、付款、點數、優惠券的邏輯，也不改 Cloud Functions 和安全規則。
- 不改店家後台和平台頁面的配色，那是下一個任務。
- 不刪除既有的外觀選項程式碼，只是收進進階設定或隱藏。
- 不要一次大改，照階段做，每階段 commit。

## 最後回報

1. 每個階段改了哪些檔案
2. 「換兩種主題色」的前後對照截圖：首頁、預約第 1 步、預約第 3 步、完成頁、安親確認頁
3. 還有哪些前台檔案寫死顏色、沒來得及改
4. `flutter analyze` 和 `flutter test` 結果
