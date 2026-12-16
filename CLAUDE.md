# PetNest SaaS（貓咪旅店）— Claude Code 專案說明

開始工作前，先讀 `docs/claude_handoff.md`，裡面有之前在 claude.ai 對話的完整交接：資安檢查結果、前台模板分析、排版問題清單、進行中的改造計畫。

## 專案是什麼

多店家的寵物（貓咪）旅宿 SaaS。Flutter（web / iOS / Android）+ Firebase（Firestore、Storage、Cloud Functions、Hosting）。

## 三層架構（很重要）

| 層 | 誰在用 | 頁面 | 風格 |
|---|---|---|---|
| 平台 | 所有人 | 登入、找店、我的店家、**會員中心** | PetNest 統一品牌風格 |
| 店家後台 | 店主、員工 | 訂單管理、房況、今日照護、設定 | 平台提供的管理工具 |
| 店家前台 | 各店的客人 | 首頁、房型、**整個預約流程**、商城 | 每家店套自己的模板，各不相同 |

- 會員中心屬於**平台**，不套店家主題。
- 店家前台（含預約流程）的外觀由店家模板決定；預約流程的**步驟、欄位、計價、付款邏輯所有店共用**，模板只改外觀。

## 主要位置

- 前台主題：`lib/core/models/shop_frontend_theme.dart`、`lib/core/widgets/shop_frontend_theme_scope.dart`
- 全域主題：`lib/core/theme/petnest_app_theme.dart`
- 首頁模板：`lib/core/models/home_appearance_preset.dart`
- 預約頁外觀：`lib/core/models/booking_page_appearance.dart`、`lib/features/shop/widgets/booking/`
- 安全規則：`firestore.rules`、`storage.rules`
- 後端：`functions/`（金流在 `functions/payments/`，點數在 `functions/points/`）

## 規則

- **不要動**預約、付款、點數、優惠券的邏輯，除非使用者明確要求。
- 改 `firestore.rules` / `storage.rules` 時，如果規則依賴新的 Cloud Function，**先部署 functions，再部署 rules**：
  `firebase deploy --only functions` → `firebase deploy --only firestore:rules,storage`
- **不要跟 Codex 同時改這個專案**，開始前先看 `git status`；有別人未提交的變更，先問使用者。
- 大改動開新分支、分階段 commit，每階段跑 `flutter analyze`（不能新增錯誤）和相關測試。
- 不要提交 `.env`、金鑰、`upload_for_chatgpt.zip`、各種 `*.log`。
- 回覆使用者用**繁體中文**，講白話，使用者不是工程背景出身也要看得懂。

## 常用指令

```
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
cd functions && npm test
```
