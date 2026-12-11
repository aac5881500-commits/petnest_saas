# 店主資料修改：平台審核（已取消新增驗證器方案）

2026-12-10 使用者決定回復平台審核。這份文件取代當天較早的 TOTP／雙重驗證送件政策；較早實作與啟用記錄保留在專屬 dev_logs。程式已在本機修改，Functions／前端／rules 尚未部署。

| 資料 | 最新流程 |
| --- | --- |
| 店名、特寵字號、統編、電話、縣市區域與地址 | 已登入店主填新資料及原因 → 確認送出申請 → 平台核准後才生效 |
| 銀行名稱、戶名、帳號 | 同上；核准前繼續使用原收款資料 |
| LINE／Instagram／Facebook、顯示統編 | 店主確認儲存後直接更新，同時通知平台 |

不要求安裝手機驗證器，也沒有改用信箱或簡訊驗證碼。基本資料頁已移除設定／確認驗證器、重新驗證、六位代碼及綁定入口。送件／儲存流程不再使用獨立 Firebase Auth instance，不取得或提交 MFA proof。

## 仍保留的權限與審核保護

- 僅目前店主可操作，後端 prepare／confirm 均重新檢查 ownerUid 或 canonical shop_members owner；inspect、staff、其他店家不能送件。既有 accountAccess／裝置 session 仍有效，登入帳號失效、停用或切換身分時拒絕操作。
- prepare 建立 policyVersion=3 的固定表單確認資料（UID／店家／session／類型／原因／欄位／前值），十分鐘內確認；confirm 不再要求 TOTP，使用伺服器記錄 verificationMethod=owner_session_v1，不能假稱已雙重驗證。舊 v2 challenge 需重新開啟表單。
- 同項 pending／supplement 不能再送，包含舊版沒有 lock 的申請；單一交易加 lock 處理並行重送，並建立不可竄改的待審申請、未讀通知與稽核。正式重要資料不在送件時更換。
- 店主可以取消自己的待審／補件單，取消紀錄不刪除；新申請重新確認內容，但不再需要驗證器。不能更動原送件 payload 或自行核准。
- 平台審核使用 review_shop_requests。核准時確認現任店主與原資料未變，避免套用失效申請；原申請若失效可拒絕結案。v3 來源記錄須正確；先前已有效送出的 v2 申請仍可審核。舊非銀行申請回復既有人工審核，銀行舊資料不完整者需重新送件。
- 地址在平台核准變更後才清除舊認證、公開資格、座標及字號綁定。既有 fullVerify 認證流程不直接套用擬議新地址，地址仍另提申請。創店建立流程未改，創店後補填重要欄位亦走審核。
- 原始銀行申請僅現任店主與有審核權限的平台人員讀取，一般員工／其他店家／僅有日誌權限者不可讀；通知中的銀行前後值遮罩。Firestore 禁止前端直接建立或竄改申請、直接更換重要資料，仍透過受權限檢查的 callable。

## Firebase 設定與登入相容性

2026-12-10 本回合兩次唯讀檢查全部 18 個帳號，TOTP 已綁定人數均為 0。因使用者撤回驗證器方案，重新核對設定仍只包含本對話新增的 TOTP、沒有其他驗證因素後，已將專案 mfa.state 與 TOTP provider 設為 DISABLED，並 GET 回讀 verified=true。沒有解除或刪除任何帳號因素、沒有改密碼或其他登入方式。

Identity Platform 是使用者先前已確認的升級，維持其升級後狀態；本回合沒有改計費帳戶或降級服務。普通登入保留原有 MFA resolver 相容程式，以免未來其他有效因素造成無法登入；資料修改不再使用 OwnerMfaDialog 或 enrollment service。沒有自動刪除舊 helper 檔案或歷史 evidence。

## 平台通知與發布

申請送出顯示「等待平台審核」，核准後顯示已核准生效，社群儲存則顯示已修改，不宣稱 v3 申請已通過 MFA。平台首頁即時訂閱，關閉後保留未讀；沒有離線 email／推播。人工審核仍須核對身分、銀行證明與原留聯絡方式。

需要發布更新後的 prepareOwnerProfileChange、confirmOwnerProfileChange、reviewShopChangeRequest、saveShopInitialProfile，以及前批未部署的 markOwnerProfileNoticeRead；更新前端與前批待部署 firestore.rules，並確認既有 shop_change_requests(shopId,requestType,status) 索引。Storage rules 無變更。本回合沒有部署程式／規則、commit／push／reset。

## 驗證狀態

本批 39 項後端／帳號安全、7 項本機 demo Firestore emulator、9 項 Flutter 局部測試通過；指定 7 個 Dart 來源與 2 測試分析無問題，3 個 JS 語法與 diff 檢查通過。模擬器實際以不帶 mfaIdToken 的請求完成送審，並確認核准前銀行不變、只有平台能核准、並行防重送、取消與失效申請處理。正式 Auth 設定已回讀確認停用 TOTP。

未執行正式 callable／瀏覽器雙視窗／真機／完整 release build 與全套測試；未宣稱人工驗收通過。證據：紀錄中心 review-work/owner-review-restore__e21f7bd0/，詳本對話專屬 dev_logs。
