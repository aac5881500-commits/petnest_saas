const {test} = require("node:test");
const assert = require("node:assert/strict");
const {capture, publicationSnapshot} = require("./journal_snapshot");
test("new reports freeze current presentation without freezing quota or access", () => {
  const saved = publicationSnapshot({}, {journalTemplate: "storybook", cardRadius: 20, enabled: false, sessionCount: 3, revision: 2});
  assert.equal(saved.journalTemplate, "storybook");
  assert.equal(saved.cardRadius, 20);
  assert.equal(saved.enabled, undefined);
  assert.equal(saved.sessionCount, undefined);
  assert.equal(saved.revision, undefined);
});
test("edits preserve a previously published snapshot", () => {
  const previous = {journalSnapshot: capture({journalTemplate: "old"}), values: {temperature: 28}, reportStatus: "completed"};
  assert.equal(publicationSnapshot(previous, {journalTemplate: "new"}).journalTemplate, "old");
});
test("legacy completed reports use immutable baseline; drafts use current", () => {
  const setting = {journalTemplate: "new", legacyJournalSnapshot: capture({journalTemplate: "old"})};
  assert.equal(publicationSnapshot({values: {note: "sent"}}, setting).journalTemplate, "old");
  assert.equal(publicationSnapshot({values: {note: "draft"}, reportStatus: "draft"}, setting).journalTemplate, "new");
});
test("first pet publication fixes layout for all later pet publications", () => {
  const first = publicationSnapshot({}, {journalTemplate: "first"});
  assert.equal(publicationSnapshot({petReports: {cat: {}}, journalSnapshot: first}, {journalTemplate: "second"}).journalTemplate, "first");
});
test("empty shop settings still save a versioned default presentation", () => {
  assert.equal(publicationSnapshot({}, {}).schemaVersion, 1);
});
