const fs = require("fs");
const path = require("path");
const test = require("node:test");
const assert = require("node:assert/strict");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const {doc, getDoc, setDoc, updateDoc, deleteDoc} = require("firebase/firestore");

const rulesPath = path.resolve(__dirname, "../../firestore.rules");

let testEnv;

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-petnest-permission-v2",
    firestore: {rules: fs.readFileSync(rulesPath, "utf8")},
  });
});

test.after(async () => {
  if (testEnv) await testEnv.cleanup();
});

test.beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "shops/shopA"), {ownerUid: "ownerA"});
    await setDoc(doc(db, "shop_members/shopA_ownerA"), {
      shopId: "shopA",
      uid: "ownerA",
      role: "owner",
      permissions: {},
    });
    await setDoc(doc(db, "shop_members/shopA_managerA"), {
      shopId: "shopA",
      uid: "managerA",
      role: "manager",
      permissions: {manage_staff: true, manage_bookings: true},
    });
    await setDoc(doc(db, "shop_members/shopA_staffA"), {
      shopId: "shopA",
      uid: "staffA",
      role: "staff",
      email: "staff@example.com",
      permissions: {manage_bookings: true},
    });
    await setDoc(doc(db, "shop_notifications/pay1"), {
      shopId: "shopA",
      type: "payment_failed",
      audience: "owner",
      title: "付款失敗",
      content: "secret",
      status: "unread",
    });
    await setDoc(doc(db, "shop_notifications/sys1"), {
      shopId: "shopA",
      type: "system",
      audience: "everyone",
      title: "維護",
      content: "ok",
      status: "unread",
    });
    await setDoc(doc(db, "shop_member_invites/shopA_new@example.com"), {
      shopId: "shopA",
      emailKey: "new@example.com",
      role: "staff",
      status: "pending",
    });
  });
});

function db(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

test("員工不能修改自己的權限", async () => {
  await assertFails(updateDoc(doc(db("staffA"), "shop_members/shopA_staffA"), {
    role: "owner",
    permissions: {manage_payment_settings: true},
  }));
});

test("店長不能把自己改成老闆，也不能打開金流權限", async () => {
  await assertFails(updateDoc(doc(db("managerA"), "shop_members/shopA_managerA"), {
    shopId: "shopA",
    uid: "managerA",
    role: "owner",
    permissions: {manage_staff: true},
  }));
  await assertFails(updateDoc(doc(db("managerA"), "shop_members/shopA_staffA"), {
    shopId: "shopA",
    uid: "staffA",
    role: "staff",
    permissions: {manage_payment_settings: true},
  }));
});

test("店長可以更新一般員工的非核心權限", async () => {
  await assertSucceeds(updateDoc(doc(db("managerA"), "shop_members/shopA_staffA"), {
    shopId: "shopA",
    uid: "staffA",
    role: "staff",
    email: "staff@example.com",
    permissions: {manage_bookings: true, manage_payment_settings: false, manage_staff: false},
  }));
});

test("店長可以取消一般員工邀請，員工不可以", async () => {
  await assertSucceeds(getDoc(doc(db("managerA"), "shop_member_invites/shopA_new@example.com")));
  await assertFails(deleteDoc(doc(db("staffA"), "shop_member_invites/shopA_new@example.com")));
  await assertSucceeds(deleteDoc(doc(db("managerA"), "shop_member_invites/shopA_new@example.com")));
});

test("員工讀不到老闆專屬通知，但讀得到一般通知", async () => {
  await assertFails(getDoc(doc(db("staffA"), "shop_notifications/pay1")));
  const visible = await assertSucceeds(getDoc(doc(db("staffA"), "shop_notifications/sys1")));
  assert.equal(visible.data().title, "維護");
  const ownerVisible = await assertSucceeds(getDoc(doc(db("ownerA"), "shop_notifications/pay1")));
  assert.equal(ownerVisible.data().audience, "owner");
});

test("新員工可以讀自己尚不存在的正規文件、接受邀請並保留暱稱與原始權限", async () => {
  const invite = {shopId: "shopA", emailKey: "new@example.com", role: "staff", nickname: "小花", status: "pending", permissions: {manage_room_dashboard: true}};
  await testEnv.withSecurityRulesDisabled(async (ctx) => setDoc(doc(ctx.firestore(), "shop_member_invites/shopA_new@example.com"), invite));
  const newDb = testEnv.authenticatedContext("newStaff", {email: "new@example.com"}).firestore();
  const member = doc(newDb, "shop_members/shopA_newStaff");
  await assertSucceeds(getDoc(member));
  await assertFails(setDoc(member, {shopId: "shopA", uid: "newStaff", emailKey: "new@example.com", role: "staff", nickname: "假冒", permissions: invite.permissions}));
  await assertSucceeds(setDoc(member, {shopId: "shopA", uid: "newStaff", emailKey: "new@example.com", role: "staff", nickname: "小花", permissions: invite.permissions}));
  await assertFails(updateDoc(doc(newDb, "shop_member_invites/shopA_new@example.com"), {status: "accepted", permissions: {manage_staff: true}}));
  await assertSucceeds(updateDoc(doc(newDb, "shop_member_invites/shopA_new@example.com"), {status: "accepted"}));
});

test("店長不能透過直接寫入授予自己沒有的權限，也不能修改員工信箱", async () => {
  const target = doc(db("managerA"), "shop_members/shopA_staffA");
  await assertFails(updateDoc(target, {permissions: {manage_bookings: true, manage_member_points: true}}));
  await assertFails(updateDoc(target, {email: "forged@example.com"}));
  await assertSucceeds(updateDoc(target, {nickname: "小花"}));
  await assertFails(setDoc(doc(db("managerA"), "shop_member_invites/shopA_escalate@example.com"), {shopId: "shopA", emailKey: "escalate@example.com", role: "staff", permissions: {manage_member_points: true}}));
});

test("操作紀錄關閉時不能直接讀店家紀錄，授權後可讀，其他店不可讀", async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => setDoc(doc(ctx.firestore(), "action_logs/permission-change"), {shopId: "shopA", targetType: "shop_member", action: "update_member_permission"}));
  await assertFails(getDoc(doc(db("staffA"), "action_logs/permission-change")));
  await assertSucceeds(getDoc(doc(db("ownerA"), "action_logs/permission-change")));
  await assertSucceeds(getDoc(doc(db("managerA"), "action_logs/permission-change")));
  await testEnv.withSecurityRulesDisabled(async (ctx) => updateDoc(doc(ctx.firestore(), "shop_members/shopA_staffA"), {permissions: {view_action_logs: true}}));
  await assertSucceeds(getDoc(doc(db("staffA"), "action_logs/permission-change")));
  await assertFails(getDoc(doc(db("outsider"), "action_logs/permission-change")));
});
