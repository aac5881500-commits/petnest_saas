"use strict";
const admin = require("firebase-admin");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const mailer = require("../platform/inspection_mailer");
const {createAccountSecurity} = require("./account_security");
const handlers = createAccountSecurity({admin, HttpsError,
  send: mailer.sendInspectionEmail});
const {observeSession} = require("./security_monitor_events");
const options = {region: "asia-east1", timeoutSeconds: 60};
exports.accountSession = onCall(options, observeSession(handlers.session));
exports.endAccountSession = onCall(options, handlers.end);
exports.lockAccount = onCall(options, handlers.lock);
exports.recoverAccount = onCall({...options, secrets: mailer.secrets}, handlers.recover);
