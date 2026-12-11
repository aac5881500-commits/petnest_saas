"use strict";
const admin=require("firebase-admin");
const logger=require("firebase-functions/logger");
const {onDocumentWrittenWithAuthContext}=require("firebase-functions/v2/firestore");
const {safeEvent,sourceOf,auditEvent,hash}=require("./security_monitor_policy");
async function recordSecurityEvent(data,db=admin.firestore()) {
  const event=safeEvent(data);if(!event)return;
  const id=hash(event.kind+":"+event.id);
  try {await db.collection("platform_security_events").doc(id).create({
    ...event,occurredAt:admin.firestore.Timestamp.fromMillis(event.at),
    expiresAt:admin.firestore.Timestamp.fromMillis(event.at+90*86400000),
  });} catch(error) {if(error.code!==6&&error.code!=="already-exists")throw error;}
}
function observeSession(handler,record=recordSecurityEvent,now=Date.now) {
  async function safely(data) {
    let timer;
    try {
      await Promise.race([record(data), new Promise((_,reject) => {
        timer=setTimeout(() => reject({code:"record-timeout"}),2000);
      })]);
    } catch(error) {
      logger.error("security_monitor_record_failed",{code:String(error.code||"unknown").slice(0,40)});
    } finally { clearTimeout(timer); }
  }
  return async request=>{
    const meta=sourceOf(request);const uid=request.auth?.uid||"";
    try {
      const result=await handler(request);
      const kind=result.status==="enrolled" ? (request.data?.replace===true?"session_replaced":"session_established") :
        result.status==="conflict"?"session_conflict":["displaced","locked"].includes(result.status)?"session_denied":null;
      if(kind)await safely({id:require("node:crypto").randomUUID(),kind,at:now(),uid,actor:uid,actorType:"user",...meta,
        reasonCode:result.status});
      return result;
    } catch(error) {
      // These are session-establishment rejections, not failed password attempts.
      // Deduplicate repeated rejections within a minute; never save request data/tokens.
      if(uid)await safely({id:hash([uid,meta.ip,Math.floor(now()/60000),error.code||"unknown"].join(":")),
        kind:"session_denied",at:now(),uid,actor:uid,actorType:"user",...meta,reasonCode:error.code||"unknown"});
      throw error;
    }
  };
}
const specs=[
 ["auditShopBankSecurity","shops/{shopId}","bank_settings_changed",["bankName","accountName","accountNumber","paymentMethods","depositEnabled","depositType","depositValue","depositAmount","depositBase","depositExpireHours"]],
 ["auditShopMemberSecurity","shop_members/{memberId}","shop_permissions_changed",["shopId","uid","role","permissions"]],
 ["auditPlatformMemberSecurity","platform_users/{uid}","platform_permissions_changed",["role","permissions","enabled"]],
 ["auditBookingPaymentSecurity","bookings/{bookingId}","payment_changed",["paidAmount","paymentPaidAmount","remainingAmount","depositPaid","depositStatus","paymentStatus"]],
 ["auditPaymentSecurity","payments/{paymentId}","payment_changed",["status","amount","paidAmount","refundedAmount"]],
 ["auditMemberPointsSecurity","shops/{shopId}/member_points/{uid}","points_changed",["currentPoints","points","totalEarnedPoints","totalUsedPoints"]],
];
for(const [name,document,kind,fields]of specs)exports[name]=onDocumentWrittenWithAuthContext({document,region:"asia-east1",retry:true},async event=>{
  const data=auditEvent(event,kind,fields);if(data)await recordSecurityEvent(data);
});
exports.auditAccountLockSecurity=onDocumentWrittenWithAuthContext({document:"account_security/{uid}",region:"asia-east1",retry:true},async event=>{
  const before=event.data?.before?.data()||{},after=event.data?.after?.data()||{};
  const kind=after.locked===true&&before.locked!==true?"account_locked":
    before.locked===true&&after.locked===false?"account_recovered":null;
  if(kind){const data=auditEvent(event,kind,["locked"]);if(data)await recordSecurityEvent(data);}
});
exports.recordSecurityEvent=recordSecurityEvent;exports.observeSession=observeSession;
