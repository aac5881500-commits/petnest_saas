# LINE Pay 店家收款與審核

程式與本機測試已完成；本次未部署。LINE Pay 外部沙盒付款尚未實測，需店家自己的 sandbox Channel ID / Channel Secret。不得將密鑰貼在聊天、issue、Git 或日誌。

## 店主操作

1. 先申請 LINE Pay 網路收款／sandbox 帳號。使用 LINE Pay 的串接資料，不是 LINE 登入或官方帳號 Messaging API 的 Channel。
2. 進入「收款帳戶 / 金流設定 → LINE Pay」，填商店名稱、Channel ID、Channel Secret，選測試或正式環境，送出平台審核。
3. 待審核期間不能使用；資料核准後，店主仍需開啟「啟用 LINE Pay 收款」。
4. 退件可看到原因並重新提交。已核准資料若要換密鑰或切換環境，先點「申請變更串接資料／切換環境」，新交易會停用，重新送審後才能使用。
5. 平台停用後，店主不能自行恢復；已建立的付款仍可完成核對，避免遺漏真實收款。

## 平台操作

平台首頁的「LINE Pay 金流審核」僅供具有 review_payment_applications 權限的人員或最高管理員使用。可核准、填原因退回、平台停用與解除停用；解除停用後由店主再次啟用。列表支援分頁。

PetNest 審核不等於 LINE Pay 核准商店資格，也不代表密鑰已通過真正支付測試。審核頁只顯示商店、環境和狀態，不讀回 Channel ID 或 Secret。

## 會員付款

住宿、安親與商城共用 line_pay 付款方式。後端從訂單重新計算金額，再請求 LINE Pay；會員點「開啟 LINE Pay」前往官方 HTTPS 網頁，PetNest 不提供卡號、安全碼或密碼表單。

LINE Pay 返回時先驗證隨機 state、交易編號與訂單，再由後端呼叫 Confirm API。成功且訂單、交易編號、金額均相符才入帳。逾時不直接視為失敗，也不重複請款；可重新查單。會員離開後再次付款會恢復原交易，付款連結逾期可取消後重建。

## 資料保存

- 公開交易 payments：訂單/店家/會員識別、用途、金額、幣別、金流、狀態、環境、時間、PetNest與第三方交易編號。測試交易會在金流中心標示。
- 公開店家 linePaySetting：商店名稱、審核狀態、環境、是否啟用及憑證版本識別；沒有密鑰。
- 後端限定 line_pay_credentials：每店憑證與不可由前端讀取的版本。審核／切環境不覆寫舊版本，既有交易可用原版本完成確認。
- 後端限定 line_pay_requests / line_pay_order_locks：短期跳轉網址、state雜湊、嘗試狀態及去重鎖。付款或取消完成後清除付款網址；不保存 LINE Pay 原始回應或卡片資料。
- 後端限定 line_pay_review_logs：申請／審核操作與人員時間。

Firestore Rules 拒絕包括店主與平台最高管理員在內的前端讀寫私密集合；審核必須透過驗證權限的 Functions。這是後端隔離，不代表專案服務帳戶或雲端管理員無法存取；仍需妥善管理雲端IAM與備份。

## 部署範圍

新函式：
getLinePaySetting, submitLinePaySetting, listLinePayApplications, reviewLinePaySetting, setLinePayEnabled, createLinePayPayment, resumeLinePayPayment, refreshLinePayPayment, cancelLinePayPayment, requestLinePaySettingChange, linePayReturn

需同步更新的既有函式：
ecpayPaymentCallback, createDaycareBooking, manageDaycareBooking, adjustBookingSettlement, changeBookingPaymentMethod, updatePaymentOperationSettings

Firestore Rules：保護 linePaySetting 不可由前端直接改審核狀態；四個私密集合明確拒絕前端存取。金流中心沿用既有 payments 的 shopId/gateway/paymentMethod/createdAt 複合索引，本次無新增索引。

紀錄中心 output/linepay/deployment-manifest.json 與各 stage-*.firebase.json 是本次隔離部署清單；每支既有函式各保留其目前線上來源，只套入 LINE Pay 方法判斷或綠界金流來源保護。不得直接部署整份含其他對話異動的本機 functions 或 firestore.rules。發布前須再確認線上基準未變。

本次未發布 Hosting、未執行 commit/push；前端驗收建置在 build/linepay-review。

## 測試與限制

針對性測試包含 LINE Pay HMAC、19位交易編號不失真、店家隔離、審核與啟用、變更重審、跨金流通知隔離、取消與逾期、回應金額不一致、confirm結果不明的查單恢復，以及住宿／安親／商城入帳與前端私密集合拒絕存取。

本機外部 LINE Pay API 使用模擬回應；不應當作 LINE Pay 真實沙盒或正式付款通過。尚未提供自動退款 API 或外部退款狀態自動同步，退款另依 LINE Pay 商店後台處理並核對訂單；這些功能不在本次收款接入範圍。

## 官方參考

- [商店與串接憑證](https://developers-pay.line.me/online/prerequisites)
- [Online API v4](https://developers-pay.line.me/online-api-v4)
- [基本付款流程](https://developers-pay.line.me/online/implement-basic-payment)
- [Confirm API](https://developers-pay.line.me/online-api-v4/confirm-payment)
