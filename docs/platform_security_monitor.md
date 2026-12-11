# 平台首頁登入安全監測

入口為 `PlatformAdminPage` 的「登入安全監測」，不是公開逛店首頁。僅永久根管理員、已啟用的 super_admin，或具有 `view_platform_logs` 的已啟用平台人員可見；後端會再次驗證權限與現有帳號工作階段。店家、一般客人與巡檢預覽身分不得查詢。

## 已實作的資料來源

- `accountSession` 在真正建立／取代工作階段、裝置衝突、拒絕建立時，透過伺服器觀察器寫入事件；一般 active 檢查不重複記錄。這些事件不是「密碼輸入失敗」，兩者分開顯示。監測儲存失敗不改變原登入結果，等待上限兩秒。
- Identity Platform 的登入活動日誌由後端透過 Cloud Logging 查詢，涵蓋 SignInWithPassword／Idp／EmailLink／PhoneNumber／CustomToken 的可辨識紀錄。未知結果保留為「登入結果未確認」，不推定為成功或失敗。認證失敗不能靠前端自行回報當作可信證據。
- 七個帶 auth context 的 Firestore triggers 記錄銀行／訂金設定、店家成員權限、平台人員權限、付款文件、訂單付款欄位、會員點數與帳號鎖定／復原。事件只保存白名單欄位，銀行資料僅保留遮罩後末四碼；不儲存密碼、驗證碼、票券、custom token、ID／refresh token 或任意原始請求。
- 事件存在 `platform_security_events`，依事件 ID 去重，後端 Admin SDK 寫入。既有 rules 的預設拒絕已阻止所有客戶端直接讀寫此集合，包括平台根管理員；首頁一律透過受保護 callable 查詢。無新增 client rules 或複合索引需求。

## 畫面與警示

- 最近 1 小時／24 小時／7 天，帳號／UID／IP／店家搜尋，登入與敏感異動分類，詳情與修改前後值。
- 同一 IP 在五分鐘內出現至少十次認證登入失敗；同一帳號十分鐘內至少五次失敗後成功；工作階段被取代；收款／人員權限變更，顯示需留意警示。這些是調查線索，不等於證實入侵。
- 首頁先顯示五筆事件，可展開最多二十筆。後端最多回傳最近二百筆明細；統計最多讀取一千筆自有事件及一千筆認證來源，超限明確標示樣本截斷。統計不宣稱為全平台精確總量。
- 停留可見頁面且 APP 位於前景時每六十秒更新；離線通知、寄信、推播、自動封鎖與自動鎖帳號未啟用。無效來源、讀取權限不足或來源停用會明確提示，不能視為零攻擊。
- Web／Android／iOS 若具有已驗證 App Check appId 才標為已驗證；用戶端回報平台僅作未驗證提示，不作權限依據。來源 IP 使用後端請求物件，不直接採信客戶提供的 X-Forwarded-For。IP 地區、新裝置指紋及異地旅行判定未實作，沒有偽造國家或裝置辨識結果。
- Firestore 後端寫入的 auth context 常是服務帳號，畫面會保留該身分，不把目標會員 UID 冒充為實際操作人。需要個別操作人的交易追蹤時，仍須對照既有後端操作流水。

## 啟用與部署

本次只有本機程式實作，未修改正式認證設定、未部署。

1. 發布新增 `getPlatformSecurityOverview`、`auditShopBankSecurity`、`auditShopMemberSecurity`、`auditPlatformMemberSecurity`、`auditPaymentSecurity`、`auditBookingPaymentSecurity`、`auditMemberPointsSecurity`、`auditAccountLockSecurity`，並更新 `accountSession`。既有 `endAccountSession`、`lockAccount`、`recoverAccount` 沒有行為改動。
2. 重新建置並發布包含首頁與用戶端來源提示的 Flutter Web／APP。若後端尚未發布，首頁顯示「安全監測尚未啟用」，不提供假紀錄。
3. 先檢查 Firebase／Identity Platform 的方案與可用功能。在支援 activity logging 的專案啟用 User activity logging，並核對日誌費用與保留期限。2026-12-08 唯讀檢查 petnest-saas 的 `monitoring.requestLogging.enabled` 為 false；此檢查未更改設定。未啟用前的失敗登入通常不能補回。
4. 查詢函式的服務帳號須能讀取 Identity Platform 設定及該專案的登入日誌，核心權限為 `firebaseauth.configs.get`、`logging.logEntries.list`；優先以最小 IAM 權限授予，不能授予前端使用者。依實際 log bucket/view 設定補足必要讀取範圍。未授權時畫面回報來源權限不足，不會自行提升權限。
5. 自有事件含九十天後的 `expiresAt`，但必須另外設定 Firestore TTL policy 才會自動清理；本次未啟用 TTL，不宣稱已自動刪除。事件儲存、triggers、Cloud Logging 及讀取會產生用量。

## 驗證與限制

局部測試涵蓋後端授權、資料遮罩、事件去重、密集失敗時間窗、失敗後成功、無來源／無權限提示、資料上限、正常登入不被紀錄失敗中斷，以及手機／桌機版排版與現有首頁、帳號安全迴歸。Emulator 驗證一般客戶端不能讀取或偽造原始事件，平台紀錄人員只能由後端取得結果。

尚未實測正式啟用後的 Identity Platform 實際日誌欄位、正式 IAM、完整 Functions HTTP／App Check 流程、離線告警或歷史入侵還原。頁面不能替代 MFA、登入限流、原本的權限修補或事件調查。

參考：[Identity Platform activity logging](https://docs.cloud.google.com/identity-platform/docs/activity-logging)、[Firestore auth context triggers](https://firebase.google.com/docs/functions/firestore-events)。
