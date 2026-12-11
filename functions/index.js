// 檔案名稱：functions/index.js
// 功能說明：Cloud Functions 入口：監聽訂單狀態、發送 FCM 推播並清除失效 Token
// 🔔 PetNest Cloud Functions

const {setGlobalOptions} = require("firebase-functions");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

admin.initializeApp();

Object.assign(exports, require("./security/callables"));

setGlobalOptions({
  maxInstances: 10,
});

const CUSTOMER_TRANSACTIONAL_TYPES = {
  booking_status: true,
  booking_message: true,
  check_in: true,
  review: true,
  shop_chat: true,
};

/**
 * 客戶通知分類。舊的訂單、聊天、入住、評價維持必要通知。
 * shop_notifications 不在這條路徑，那是平台發給店家的文件。
 * @param {Object} data 通知附加資料
 * @return {{source: string, category: string, isMandatory: boolean}}
 */
function classifyCustomerNotification(data) {
  const payload = data || {};
  const type = (payload.type || "").toString();
  const source = (payload.source || "").toString();
  let category = (payload.category || "").toString();
  const explicitFalse = payload.isMandatory === false ||
    payload.isMandatory === "false";
  const explicitTrue = payload.isMandatory === true ||
    payload.isMandatory === "true";

  if (CUSTOMER_TRANSACTIONAL_TYPES[type]) {
    return {
      source: source || "system",
      category: "transactional",
      isMandatory: true,
    };
  }

  if (
    source === "shop" ||
    category === "shop_marketing" ||
    category === "shop_notice"
  ) {
    if (category !== "shop_notice") {
      category = "shop_marketing";
    }
    return {
      source: "shop",
      category,
      isMandatory: false,
    };
  }

  if (
    source === "platform" ||
    category === "platform_important" ||
    category === "platform_marketing"
  ) {
    const marketing = category === "platform_marketing";
    return {
      source: "platform",
      category: marketing ? "platform_marketing" : "platform_important",
      isMandatory: marketing ? explicitTrue : !explicitFalse,
    };
  }

  return {
    source: source || "system",
    category: category || "transactional",
    isMandatory: explicitFalse ? false : true,
  };
}

const {customerPushAllowed} = require("./notifications/customer_push_policy");

/**
 * 🗂️ 儲存通知中心資料
 *
 * 使用固定 notificationId 作為文件 ID，
 * 避免 Cloud Function 重試時重複建立通知。
 *
 * @param {Object} params 通知資料
 * @param {string} params.notificationId 固定通知文件 ID
 * @param {string} params.userId 接收通知的使用者 UID
 * @param {string} params.title 通知標題
 * @param {string} params.body 通知內容
 * @param {Object<string, string>} params.data 通知附加資料
 * @return {Promise<FirebaseFirestore.DocumentReference>}
 */
async function saveNotification({
  notificationId,
  userId,
  title,
  body,
  data,
}) {
  if (!notificationId || !userId) {
    throw new Error(
        "儲存通知失敗：notificationId 與 userId 不可為空",
    );
  }

  const firestore = admin.firestore();
  const notificationRef = firestore
      .collection("notifications")
      .doc(notificationId);

  await firestore.runTransaction(async (transaction) => {
    const notificationSnapshot =
      await transaction.get(notificationRef);

    if (notificationSnapshot.exists) {
      console.log(`通知 ${notificationId} 已存在，略過重複建立`);
      return;
    }

    const notificationData = data || {};
    const classified = classifyCustomerNotification(notificationData);

    transaction.create(notificationRef, {
      userId,
      title,
      body,
      type: (notificationData.type || "").toString(),
      bookingId: (notificationData.bookingId || "").toString(),
      shopId: (notificationData.shopId || "").toString(),
      shopName: (notificationData.shopName || "").toString(),
      messageId: (notificationData.messageId || "").toString(),
      source: classified.source,
      category: classified.category,
      isMandatory: classified.isMandatory,
      status: "active",
      data: notificationData,
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      readAt: null,
    });
  });

  return notificationRef;
}

/**
 * 🔔 發送推播給指定使用者
 *
 * 功能：
 * 1. 儲存通知中心資料
 * 2. 讀取使用者所有啟用中的 FCM Token
 * 3. 發送通知與自訂資料
 * 4. 自動刪除 Firebase 判定已失效的 Token
 *
 * @param {Object} params 推播參數
 * @param {string} params.notificationId 固定通知文件 ID
 * @param {string} params.userId Firebase Auth UID
 * @param {string} params.title 通知標題
 * @param {string} params.body 通知內容
 * @param {Object<string, string>} params.data 通知附加資料
 * @return {Promise<void>}
 */
async function sendNotificationToUser({
  notificationId,
  userId,
  title,
  body,
  data,
}) {
  if (!userId) {
    return;
  }

  const classified = classifyCustomerNotification(data);
  const storedData = Object.assign({}, data || {}, {
    source: classified.source,
    category: classified.category,
    isMandatory: classified.isMandatory ? "true" : "false",
  });

  if (notificationId) {
    await saveNotification({
      notificationId,
      userId,
      title,
      body,
      data: storedData,
    });
  } else {
    console.warn(
        `使用者 ${userId} 的通知缺少 notificationId，僅發送 FCM`,
    );
  }
  const settingSnapshot = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .collection("notification_settings")
      .doc("global")
      .get();

  const notificationSetting = settingSnapshot.data() || {};

  if (!customerPushAllowed(classified, notificationSetting, String(storedData.shopId || ""))) {
    console.log(
        `使用者 ${userId} 的 ${classified.category} 推播已關閉，略過 FCM 發送`,
    );
    return;
  }

  const tokensSnapshot = await admin
      .firestore()
      .collection("users")
      .doc(userId)
      .collection("fcm_tokens")
      .get();

  if (tokensSnapshot.empty) {
    console.log(`使用者 ${userId} 沒有可用的 FCM Token`);
    return;
  }

  const tokenDocuments = tokensSnapshot.docs.filter((document) => {
    const tokenData = document.data();
    const token = document.id;

    return token &&
      token.length > 0 &&
      tokenData.enabled !== false;
  });

  if (tokenDocuments.length === 0) {
    console.log(`使用者 ${userId} 沒有啟用中的 FCM Token`);
    return;
  }

  const tokens = tokenDocuments.map((document) => document.id);
  const fcmData = {};
  Object.keys(storedData).forEach((key) => {
    const value = storedData[key];
    if (value === undefined || value === null) {
      return;
    }
    fcmData[key] = typeof value === "string" ? value : String(value);
  });

  const response = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: {
      title,
      body,
    },
    data: fcmData,
    android: {
      priority: "high",
      notification: {
        sound: "default",
      },
    },
    apns: {
      payload: {
        aps: {
          sound: "default",
        },
      },
    },
  });

  console.log(
      `推播完成：成功 ${response.successCount}，失敗 ${response.failureCount}`,
  );

  const invalidTokenDeleteTasks = [];

  response.responses.forEach((sendResponse, index) => {
    if (sendResponse.success) {
      return;
    }

    const errorCode = sendResponse.error ?
      sendResponse.error.code :
      "";

    const tokenInvalid =
      errorCode === "messaging/registration-token-not-registered" ||
      errorCode === "messaging/invalid-registration-token";

    if (!tokenInvalid) {
      console.error(
          `FCM 推播失敗：${errorCode}`,
          sendResponse.error,
      );
      return;
    }

    invalidTokenDeleteTasks.push(
        tokenDocuments[index].ref.delete(),
    );
  });

  if (invalidTokenDeleteTasks.length > 0) {
    await Promise.all(invalidTokenDeleteTasks);

    console.log(
        `已刪除 ${invalidTokenDeleteTasks.length} 個失效 FCM Token`,
    );
  }
}

/**
 * 📦 訂單狀態變更通知
 *
 * 監聽 bookings/{bookingId}
 * 當 status 改變時，通知該訂單所屬會員。
 */
exports.sendBookingStatusNotification = onDocumentUpdated(
    "bookings/{bookingId}",
    async (event) => {
      if (!event.data) {
        return;
      }

      const before = event.data.before.data();
      const after = event.data.after.data();

      const oldStatus = before.status;
      const newStatus = after.status;

      if (oldStatus === newStatus) {
        return;
      }

      const userId = (after.userId || "").toString();
      const afterKind = (after.bookingKind || "").toString();
      const resolveKind = afterKind === "daycare" ||
        (after.serviceType || "").toString() === "daycare" ?
        "daycare" : "accommodation";

      if (!userId) {
        console.log(
            `訂單 ${event.params.bookingId} 沒有 userId，略過推播`,
        );
        return;
      }

      const statusTextMap = {
        pending: "預約已送出",
        confirmed: "預約已確認",
        checked_in: resolveKind === "daycare" ? "臨托已開始" : "已辦理入住",
        completed: resolveKind === "daycare" ? "臨托已完成" : "已完成退房",
        cancelled: "預約已取消",
      };

      const needReviewReminder = newStatus === "completed";

      const title = statusTextMap[newStatus] || "預約狀態已更新";
      const shopName = (after.shopName || "店家").toString();
      const shopId = (after.shopId || "").toString();

      await sendNotificationToUser({
        notificationId:
          `booking_status_${event.id}_${userId}`,
        userId,
        title,
        body: `${shopName} 的預約狀態已更新`,
        data: {
          type: "booking_status",
          bookingId: event.params.bookingId,
          shopId,
          status: (newStatus || "").toString(),
        },
      });

      if (needReviewReminder) {
        await sendNotificationToUser({
          notificationId:
            `review_${event.id}_${userId}`,
          userId,
          title: "住宿完成，歡迎留下評價",
          body: `歡迎分享這次在 ${shopName} 的住宿體驗`,
          data: {
            type: "review",
            bookingId: event.params.bookingId,
            shopId,
          },
        });
      }
    },
);

/**
 * 💬 訂單聊天室通知
 *
 * 監聽：
 * bookings/{bookingId}/messages/{messageId}
 *
 * 店家傳訊息：
 * 通知訂單會員。
 *
 * 會員傳訊息：
 * 通知店主、管理員與主管。
 */
exports.sendBookingMessageNotification = onDocumentCreated(
    "bookings/{bookingId}/messages/{messageId}",
    async (event) => {
      if (!event.data) {
        return;
      }

      const message = event.data.data();
      const senderType = (message.senderType || "").toString();
      const senderId = (message.senderId || "").toString();
      const bookingId = event.params.bookingId;

      if (senderType !== "shop" && senderType !== "customer") {
        console.log(
            `訊息 ${event.params.messageId} 的 senderType 無法識別`,
        );
        return;
      }

      const bookingSnapshot = await admin
          .firestore()
          .collection("bookings")
          .doc(bookingId)
          .get();

      if (!bookingSnapshot.exists) {
        console.log(`找不到訂單 ${bookingId}，略過聊天推播`);
        return;
      }

      const booking = bookingSnapshot.data();
      const shopId = (booking.shopId || "").toString();
      const userId = (booking.userId || "").toString();
      const shopName = (booking.shopName || "店家").toString();

      const messageText =
        (message.text || "您有一則新訊息").toString();

      const body = messageText.length > 80 ?
        `${messageText.substring(0, 80)}...` :
        messageText;

      // =========================
      // 店家 → 會員
      // =========================
      if (senderType === "shop") {
        if (!userId) {
          console.log(
              `訂單 ${bookingId} 沒有 userId，略過會員聊天推播`,
          );
          return;
        }

        await sendNotificationToUser({
          notificationId:
            `booking_message_${event.params.messageId}_${userId}`,
          userId,
          title: `${shopName} 傳來新訊息`,
          body,
          data: {
            type: "booking_message",
            section: ["care_service", "medication"].includes(message.source) ? "care" : "",
            bookingId,
            messageId: event.params.messageId,
            shopId,
            senderType,
          },
        });

        return;
      }

      // =========================
      // 會員 → 店家
      // =========================
      if (!shopId) {
        console.log(
            `訂單 ${bookingId} 沒有 shopId，略過店家聊天推播`,
        );
        return;
      }

      const shopMembersSnapshot = await admin
          .firestore()
          .collection("shop_members")
          .where("shopId", "==", shopId)
          .where("role", "in", ["owner", "admin", "manager"])
          .get();

      if (shopMembersSnapshot.empty) {
        console.log(
            `店家 ${shopId} 沒有可接收聊天推播的成員`,
        );
        return;
      }

      const receiverIds = shopMembersSnapshot.docs
          .map((document) => {
            const member = document.data();
            return (member.uid || "").toString();
          })
          .filter((memberUid) => {
            return memberUid &&
              memberUid.length > 0 &&
              memberUid !== senderId;
          });

      const uniqueReceiverIds = [...new Set(receiverIds)];

      if (uniqueReceiverIds.length === 0) {
        console.log(
            `店家 ${shopId} 沒有其他可接收聊天推播的成員`,
        );
        return;
      }

      const notificationTasks = uniqueReceiverIds.map((receiverId) => {
        return sendNotificationToUser({
          notificationId:
            `booking_message_${event.params.messageId}_${receiverId}`,
          userId: receiverId,
          title: "會員傳來新訊息",
          body,
          data: {
            type: "booking_message",
            bookingId,
            messageId: event.params.messageId,
            shopId,
            senderType,
          },
        });
      });

      await Promise.all(notificationTasks);
    },
);

/**
 * 💬 店家聊天通知
 *
 * 監聽：
 * shops/{shopId}/chat_threads/{threadId}/messages/{messageId}
 *
 * 會員傳訊息：
 * 通知店主，以及未關閉 manage_chat 的店家成員。
 *
 * 店家傳訊息：
 * 通知該聊天室會員。
 */
exports.sendShopChatNotification = onDocumentCreated(
    "shops/{shopId}/chat_threads/{threadId}/messages/{messageId}",
    async (event) => {
      if (!event.data) {
        return;
      }

      const message = event.data.data();
      const senderType = (message.senderType || "").toString();
      const senderUid = (message.senderUid || "").toString();
      const shopId = event.params.shopId;
      const threadId = event.params.threadId;
      const messageId = event.params.messageId;
      const messageType = (message.type || "text").toString();
      const rawText = (message.text || "").toString();
      const body = messageType === "image" ?
        "傳了一張圖片" :
        (rawText.length > 80 ? `${rawText.substring(0, 80)}...` : rawText);

      if (senderType !== "shop" && senderType !== "customer") {
        console.log(`店家聊天訊息 ${messageId} 的 senderType 無法識別`);
        return;
      }

      const firestore = admin.firestore();
      const shopSnapshot = await firestore
          .collection("shops")
          .doc(shopId)
          .get();
      const shopName = ((shopSnapshot.data() || {}).name || "店家").toString();

      const threadSnapshot = await firestore
          .collection("shops")
          .doc(shopId)
          .collection("chat_threads")
          .doc(threadId)
          .get();
      const thread = threadSnapshot.data() || {};
      const customerName = (thread.customerName || "會員").toString();
      const customerUid = (thread.customerUid || threadId).toString();

      const commonData = {
        type: "shop_chat",
        shopId,
        threadId,
        messageId,
        senderType,
      };

      if (senderType === "shop") {
        if (!customerUid) {
          console.log(`聊天室 ${threadId} 沒有 customerUid，略過會員推播`);
          return;
        }

        await sendNotificationToUser({
          notificationId: `shop_chat_${messageId}_${customerUid}`,
          userId: customerUid,
          title: `${shopName} 回覆了你的訊息`,
          body: body || "您有一則新訊息",
          data: commonData,
        });
        return;
      }

      const shopMembersSnapshot = await firestore
          .collection("shop_members")
          .where("shopId", "==", shopId)
          .get();

      if (shopMembersSnapshot.empty) {
        console.log(`店家 ${shopId} 沒有可接收聊天推播的成員`);
        return;
      }

      const receiverIds = shopMembersSnapshot.docs
          .map((document) => {
            const member = document.data() || {};
            const role = (member.role || "").toString();
            const permissions = member.permissions || {};
            const canReceive = role === "owner" ||
              permissions.manage_chat !== false;
            if (!canReceive) {
              return "";
            }
            return (member.uid || "").toString();
          })
          .filter((memberUid) => {
            return memberUid &&
              memberUid.length > 0 &&
              memberUid !== senderUid;
          });

      const uniqueReceiverIds = [...new Set(receiverIds)];

      if (uniqueReceiverIds.length === 0) {
        console.log(`店家 ${shopId} 沒有其他可接收聊天推播的成員`);
        return;
      }

      const notificationTasks = uniqueReceiverIds.map((receiverId) => {
        return sendNotificationToUser({
          notificationId: `shop_chat_${messageId}_${receiverId}`,
          userId: receiverId,
          title: `${customerName}傳來新訊息`,
          body: body || "您有一則新訊息",
          data: commonData,
        });
      });

      await Promise.all(notificationTasks);
    },
);

exports.sendMedicationTaskReminders = onSchedule({
  schedule: "* * * * *",
  timeZone: "Asia/Taipei",
  region: "asia-east1",
  maxInstances: 1,
}, async () => {
  const {sendMedicationReminders} = require("./medication/medication_reminders");
  const {sendServiceReminders} = require("./care/service_task_reminders");
  await Promise.all([
    sendMedicationReminders(admin.firestore(), sendNotificationToUser),
    sendServiceReminders(admin.firestore(), sendNotificationToUser),
  ]);
});

/**
 * 🏨 入住前一天提醒
 *
 * 每天台灣時間上午 10 點執行。
 * 搜尋明天入住、已確認且尚未發送提醒的訂單。
 */
exports.sendCheckInReminder = onSchedule(
    {
      schedule: "0 10 * * *",
      timeZone: "Asia/Taipei",
    },
    async () => {
      const firestore = admin.firestore();

      const {checkInReminderWindow} =
        require("./bookings/check_in_reminder_window");
      const {start: tomorrowStart, end: tomorrowEnd} = checkInReminderWindow();

      const tomorrowStartTimestamp =
        admin.firestore.Timestamp.fromDate(tomorrowStart);

      const tomorrowEndTimestamp =
        admin.firestore.Timestamp.fromDate(tomorrowEnd);

      const bookingsSnapshot = await firestore
          .collection("bookings")
          .where("status", "==", "confirmed")
          .where("startDate", ">=", tomorrowStartTimestamp)
          .where("startDate", "<", tomorrowEndTimestamp)
          .get();

      if (bookingsSnapshot.empty) {
        console.log("入住提醒：明天沒有符合條件的訂單");
        return;
      }

      const reminderTasks = bookingsSnapshot.docs.map(async (document) => {
        const booking = document.data();

        if (booking.checkInReminderSentAt) {
          return;
        }

        const userId = (booking.userId || "").toString();

        if (!userId) {
          console.log(`訂單 ${document.id} 沒有 userId，略過入住提醒`);
          return;
        }

        const shopName = (booking.shopName || "店家").toString();
        const shopId = (booking.shopId || "").toString();

        await sendNotificationToUser({
          notificationId:
            `check_in_${document.id}_${userId}`,
          userId,
          title: "明天就是入住日",
          body: `提醒您，明天將入住 ${shopName}`,
          data: {
            type: "check_in",
            bookingId: document.id,
            shopId,
          },
        });

        await document.ref.update({
          checkInReminderSentAt:
            admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      await Promise.all(reminderTasks);

      console.log(
          `入住提醒完成，共檢查 ${bookingsSnapshot.docs.length} 筆訂單`,
      );
    },
);
/**
 * 💳 建立綠界付款
 *
 * 實際邏輯放在：
 * functions/payments/create_payment.js
 */
exports.createEcpayPayment =
  require("./payments/create_payment").createEcpayPayment;

/**
 * 🔔 接收綠界付款結果通知
 *
 * 實際邏輯放在：
 * functions/payments/payment_callback.js
 */
exports.ecpayPaymentCallback =
  require("./payments/payment_callback")
      .ecpayPaymentCallback;

/**
 * 📝 店家送出綠界金流設定審核
 *
 * 實際邏輯放在：
 * functions/payments/submit_payment_setting.js
 */
exports.submitEcpayPaymentSetting =
  require("./payments/submit_payment_setting")
      .submitEcpayPaymentSetting;
/**
 * ✅ 平台核准店家綠界金流申請
 *
 * 實際邏輯放在：
 * functions/payments/review_payment_setting.js
 */
exports.approveEcpayPaymentSetting =
  require("./payments/review_payment_setting")
      .approveEcpayPaymentSetting;

/**
 * ❌ 平台退回店家綠界金流申請
 *
 * 實際邏輯放在：
 * functions/payments/review_payment_setting.js
 */
exports.rejectEcpayPaymentSetting =
  require("./payments/review_payment_setting")
      .rejectEcpayPaymentSetting;

/**
 * ⛔ 平台停用 / 重新啟用店家綠界金流
 *
 * 實際邏輯放在：
 * functions/payments/review_payment_setting.js
 */
exports.setEcpayPaymentPlatformSuspended =
  require("./payments/review_payment_setting")
      .setEcpayPaymentPlatformSuspended;
/**
 * ➕ 使用 Email 新增平台人員
 *
 * 實際邏輯放在：
 * functions/platform/create_platform_user.js
 */
exports.createPlatformUserByEmail =
  require("./platform/create_platform_user")
      .createPlatformUserByEmail;
/**
 * 一次更新平台人員角色、權限與啟用狀態。
 *
 * 實際邏輯放在：
 * functions/platform/update_platform_user.js
 */
exports.updatePlatformUser =
  require("./platform/update_platform_user")
      .updatePlatformUser;

/**
 * 最高管理員店家完整刪除：預覽、建立工作、分批執行、查詢及驗證。
 * 正式永久刪除目前由後端保護為不可執行。
 */
const shopDeletion = require("./platform/shop_deletion");
exports.previewShopDeletion = shopDeletion.previewShopDeletion;
exports.requestShopDeletionEmailCode =
  shopDeletion.requestShopDeletionEmailCode;
exports.createShopDeletionJob = shopDeletion.createShopDeletionJob;
exports.runShopDeletionBatch = shopDeletion.runShopDeletionBatch;
exports.getShopDeletionJob = shopDeletion.getShopDeletionJob;
exports.verifyShopDeletion = shopDeletion.verifyShopDeletion;
/**
 * ⚙️ 更新店家收款方式營運設定
 *
 * 實際邏輯放在：
 * functions/payments/update_operation_settings.js
 */
exports.updatePaymentOperationSettings =
  require("./payments/update_operation_settings")
      .updatePaymentOperationSettings;

/**
 * 🛒 建立商城訂單並保留庫存
 */
exports.createStoreOrder =
  require("./store/create_store_order").createStoreOrder;

/**
 * 🛒 更新商城訂單狀態
 */
exports.updateStoreOrderStatus =
  require("./store/update_store_order_status").updateStoreOrderStatus;

exports.reconcileStoreOrderPoints =
  require("./store/reconcile_store_order_points").reconcileStoreOrderPoints;

/**
 * 🛒 庫存主檔異動後同步商城商品公開庫存
 */
exports.syncStoreProductPublicStock =
  require("./store/sync_store_product_public_stock")
      .syncStoreProductPublicStock;

/**
 * 🎁 中央庫存點數商品兌換
 */
exports.exchangePointReward =
  require("./points/exchange_point_reward").exchangePointReward;

/**
 * 🎁 取消中央庫存點數實體商品兌換
 */
exports.cancelPointRedemption =
  require("./points/cancel_point_redemption").cancelPointRedemption;

/**
 * 🏨 住宿加購庫存後端扣除
 */
exports.finalizeBookingAddonInventory =
  require("./bookings/finalize_booking_addon_inventory")
      .finalizeBookingAddonInventory;

/**
 * 🏨 取消住宿訂單返還庫存
 */
exports.returnBookingInventory =
  require("./bookings/return_booking_inventory").returnBookingInventory;

exports.createStayBooking =
  require("./bookings/create_stay_booking").createStayBooking;
exports.getStayAvailability =
  require("./bookings/get_stay_availability").getStayAvailability;
exports.getCampaignUsage =
  require("./bookings/campaign_usage").getCampaignUsage;
exports.releaseCampaignUsageOnBooking =
  require("./bookings/campaign_usage").releaseCampaignUsageOnBooking;
exports.manageStayInventory =
  require("./bookings/create_stay_booking").manageStayInventory;
exports.reconcileStayRoomCalendar =
  require("./bookings/reconcile_stay_calendar").reconcileStayRoomCalendar;

/**
 * 🐾 建立臨托訂單
 */
exports.createDaycareBooking =
  require("./daycare/create_daycare_booking").createDaycareBooking;
exports.getDaycareAvailability =
  require("./daycare/get_daycare_availability").getDaycareAvailability;
exports.releaseDaycareCapacityOnBooking =
  require("./daycare/daycare_capacity").releaseDaycareCapacityOnBooking;

/**
 * 🐾 臨托訂單狀態與價格操作
 */
exports.manageDaycareBooking =
  require("./daycare/manage_daycare_booking").manageDaycareBooking;

/**
 * 🐾 臨托分房／換房
 */
exports.assignDaycareRoom =
  require("./daycare/assign_daycare_room").assignDaycareRoom;

/**
 * 🐾 臨托轉住宿
 */
exports.convertDaycareToAccommodation =
  require("./daycare/convert_daycare_to_accommodation")
      .convertDaycareToAccommodation;

/**
 * 住宿／安親結算調整、店內收退款、App 補款標記
 */
exports.adjustBookingSettlement =
  require("./bookings/adjust_booking_settlement").adjustBookingSettlement;

exports.changeBookingPaymentMethod =
  require("./bookings/change_booking_payment_method")
      .changeBookingPaymentMethod;

exports.appendBookingPaymentProof =
  require("./bookings/append_booking_payment_proof").appendBookingPaymentProof;
exports.confirmManualBookingPayment =
  require("./bookings/manual_initial_payment").confirmManualBookingPayment;

exports.quoteDailyCareAddon =
  require("./daily_care/quote_daily_care").quoteDailyCareAddon;
exports.reserveDailyCarePhoto =
  require("./daily_care/daily_care_photo_ops").reserveDailyCarePhoto;
exports.completeDailyCarePhotoUpload =
  require("./daily_care/daily_care_photo_ops").completeDailyCarePhotoUpload;
exports.releaseDailyCarePhotoReservation =
  require("./daily_care/daily_care_photo_ops")
      .releaseDailyCarePhotoReservation;
exports.deleteDailyCarePhoto =
  require("./daily_care/daily_care_photo_ops").deleteDailyCarePhoto;
exports.lockDailyCareSessionPhotos =
  require("./daily_care/daily_care_photo_ops").lockDailyCareSessionPhotos;
exports.completeDailyCareReport =
  require("./daily_care/complete_daily_care_report").completeDailyCareReport;
exports.manageDailyCarePetReport =
  require("./daily_care/complete_daily_care_report").manageDailyCarePetReport;
exports.repairDailyCareRecordDates =
  require("./daily_care/repair_daily_care_record_dates")
      .repairDailyCareRecordDates;
exports.uploadBookingCareTaskPhoto =
    require("./daily_care/upload_booking_care_task_photo").uploadBookingCareTaskPhoto;
exports.cleanupExpiredDailyCarePhotos =
  require("./daily_care/cleanup_expired_daily_care_photos")
      .cleanupExpiredDailyCarePhotos;
exports.stampDailyCarePhotoExpiryOnBooking =
  require("./daily_care/cleanup_expired_daily_care_photos")
      .stampDailyCarePhotoExpiryOnBooking;
exports.inspectDailyCarePhotos =
  require("./daily_care/cleanup_expired_daily_care_photos")
      .inspectDailyCarePhotos;

exports.rebuildShopReportSummary =
  require("./reports/shop_report_summary").rebuildShopReportSummary;
exports.backfillBookingSearchFields =
  require("./reports/shop_report_summary").backfillBookingSearchFields;
exports.backfillMemberSearchFields =
  require("./reports/shop_report_summary").backfillMemberSearchFields;

const cameraAccessCallables = require("./cameras/camera_access_callables");
const cameraAccessSync = require("./cameras/camera_access_sync");
exports.getCustomerRoomCamera = cameraAccessCallables.getCustomerRoomCamera;
exports.submitCameraAccessRequest =
  cameraAccessCallables.submitCameraAccessRequest;
exports.confirmCustomerCameraWatching =
  cameraAccessCallables.confirmCustomerCameraWatching;
exports.updateCameraAccessRequest =
  cameraAccessCallables.updateCameraAccessRequest;
exports.syncCameraAccessOnBooking = cameraAccessSync.syncCameraAccessOnBooking;
exports.syncCameraAccessOnDevice = cameraAccessSync.syncCameraAccessOnDevice;
exports.syncCameraAccessOnDeviceDeleted =
  cameraAccessSync.syncCameraAccessOnDeviceDeleted;
exports.syncCameraAccessOnShop = cameraAccessSync.syncCameraAccessOnShop;
exports.syncCameraRoomSignal = cameraAccessSync.syncCameraRoomSignal;

const legalPet = require("./legal_pet/callables");
exports.syncLegalPetBusinesses = legalPet.syncLegalPetBusinesses;
exports.syncLegalPetBusinessesDaily = legalPet.syncLegalPetBusinessesDaily;
exports.lookupLegalPetLicense = legalPet.lookupLegalPetLicense;
exports.saveShopInitialProfile = legalPet.saveShopInitialProfile;
exports.submitShopCertification = legalPet.submitShopCertification;
exports.reviewShopChangeRequest = legalPet.reviewShopChangeRequest;
exports.listLegalPetBusinesses = legalPet.listLegalPetBusinesses;
exports.getLegalPetBusiness = legalPet.getLegalPetBusiness;
exports.updateLegalPetContact = legalPet.updateLegalPetContact;
exports.backfillLegalPetDirectory = legalPet.backfillLegalPetDirectory;
exports.backfillLicenseLookupKeys = legalPet.backfillLicenseLookupKeys;
exports.guardShopLicenseCertification =
  legalPet.guardShopLicenseCertification;

const sales = require("./sales/callables");
exports.createShopWithActivation = sales.createShopWithActivation;
exports.validateShopActivationCode = sales.validateShopActivationCode;
exports.saveSalesRep = sales.saveSalesRep;
exports.listSalesReps = sales.listSalesReps;
exports.listAssignablePlatformMembers = sales.listAssignablePlatformMembers;
exports.getSalesIdentity = sales.getSalesIdentity;
exports.setSalesIdentity = sales.setSalesIdentity;
exports.saveActivationCode = sales.saveActivationCode;
exports.listActivationCodes = sales.listActivationCodes;
exports.registerSubscriptionPayment = sales.registerSubscriptionPayment;
exports.confirmSubscriptionPayment = sales.confirmSubscriptionPayment;
exports.refundSubscriptionPayment = sales.refundSubscriptionPayment;
exports.grantShopEntitlement = sales.grantShopEntitlement;
exports.assignShopSales = sales.assignShopSales;
exports.saveCommissionRule = sales.saveCommissionRule;
exports.settleCommission = sales.settleCommission;
exports.migrateShopCommercialData = sales.migrateShopCommercialData;
exports.listSubscriptionShops = sales.listSubscriptionShops;
exports.listSubscriptionPayments = sales.listSubscriptionPayments;
exports.getShopCommercial = sales.getShopCommercial;
exports.listResponsibleShops = sales.listResponsibleShops;
exports.listCommissionEntries = sales.listCommissionEntries;
exports.listCommissionRules = sales.listCommissionRules;
exports.migrateActivationCodes = sales.migrateActivationCodes;
exports.reconcileSalesSummaries = sales.reconcileSalesSummaries;
exports.previewSubscriptionPayment = sales.previewSubscriptionPayment;
exports.updateShopPlan = sales.updateShopPlan;
exports.applyDueShopPlans = sales.applyDueShopPlans;
exports.applyDueShopPlansDaily = onSchedule({
  schedule: "10 0 * * *",
  timeZone: "Asia/Taipei",
  region: "asia-east1",
}, async () => {
  const salesOps = require("./sales/commercial_ops");
  let cursor = "";
  do {
    const page = await salesOps.applyDueShopPlans(null, {
      limit: 80,
      cursor: cursor,
    });
    cursor = page.nextCursor || "";
  } while (cursor);
});
exports.salesMonthSummary = sales.salesMonthSummary;

// Member campaigns have isolated server-only drafts, audience resolution and delivery claims.
Object.assign(exports, require("./campaigns").createCampaignFunctions({
  admin, customerPushAllowed,
}));

const shopSharing = require("./shops/shop_sharing");
exports.manageShopSharing = shopSharing.manageShopSharing;
exports.resolveShopSharing = shopSharing.resolveShopSharing;

exports.customerShopBinding = shopSharing.customerShopBinding;

exports.transferCustomerShopBinding = shopSharing.transferCustomerShopBinding;

exports.inspectShop = require("./platform/shop_inspection").inspectShop;

exports.saveShopMapLocation = require("./shops/shop_map_location")
    .saveShopMapLocation;

exports.inspectionPreviewHeartbeat = require("./platform/inspection_owner_preview").inspectionPreviewHeartbeat;

// Platform fees paid by shop owners; isolated from customer booking payments.
Object.assign(exports, require("./platform_billing"));

// 用藥協助：設定、預估與訂單生命週期。
exports.saveMedicationSetting =
  require("./medication/medication_functions").saveMedicationSetting;
exports.quoteBookingMedication =
  require("./medication/medication_functions").quoteBookingMedication;
exports.recordBookingServiceTask = require("./care/service_task_functions").recordBookingServiceTask;

exports.manageBookingMedication =
  require("./medication/medication_functions").manageBookingMedication;

exports.sendCareUpdatePush =
  require("./notifications/care_update_push").sendCareUpdatePush;

exports.saveBookingCareEntryPolicy = require('./care/booking_care_entry_policy').saveBookingCareEntryPolicy;

exports.adjustMemberPoints = require("./points/adjust_member_points").adjustMemberPoints;

// 平台首頁登入安全監測：查詢限定平台操作紀錄權限，事件由後端寫入。
exports.getPlatformSecurityOverview = require("./security/security_monitor").getPlatformSecurityOverview;
const securityAudits = require("./security/security_monitor_events");
for (const key of ["auditShopBankSecurity", "auditShopMemberSecurity", "auditPlatformMemberSecurity",
  "auditPaymentSecurity", "auditMemberPointsSecurity", "auditAccountLockSecurity", "auditBookingPaymentSecurity"]) {
  exports[key] = securityAudits[key];
}

const ownerProfileChanges = require("./shops/owner_profile_changes");
exports.prepareOwnerProfileChange = ownerProfileChanges.prepareOwnerProfileChange;
exports.confirmOwnerProfileChange = ownerProfileChanges.confirmOwnerProfileChange;
exports.markOwnerProfileNoticeRead = ownerProfileChanges.markOwnerProfileNoticeRead;

// LINE Pay：每間店獨立送審、憑證僅後端、付款由伺服器確認。
const linePayFunctions = require("./payments/line_pay");
exports.getLinePaySetting = linePayFunctions.getLinePaySetting;
exports.submitLinePaySetting = linePayFunctions.submitLinePaySetting;
exports.listLinePayApplications = linePayFunctions.listLinePayApplications;
exports.reviewLinePaySetting = linePayFunctions.reviewLinePaySetting;
exports.setLinePayEnabled = linePayFunctions.setLinePayEnabled;
exports.createLinePayPayment = linePayFunctions.createLinePayPayment;
exports.resumeLinePayPayment = linePayFunctions.resumeLinePayPayment;
exports.refreshLinePayPayment = linePayFunctions.refreshLinePayPayment;
exports.linePayReturn = linePayFunctions.linePayReturn;
exports.cancelLinePayPayment = linePayFunctions.cancelLinePayPayment;
exports.requestLinePaySettingChange = linePayFunctions.requestLinePaySettingChange;
