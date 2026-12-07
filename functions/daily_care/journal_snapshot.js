const fields = [
  "backgroundType",
  "backgroundColorKey",
  "backgroundImageUrl",
  "backgroundImagePath",
  "backgroundImageFit",
  "backgroundImageFade",
  "cardBackgroundType",
  "cardBackgroundPreset",
  "cardBackgroundImageUrl",
  "cardBackgroundImagePath",
  "cardBackgroundImageFit",
  "cardBackgroundImageFade",
  "pageBackgroundSource",
  "pageBackgroundAssetId",
  "cardDefaultSurfaceMode",
  "cardDefaultBackgroundAssetId",
  "enabledFields",
  "customFields",
  "photoEnabled",
  "logoVisible",
  "textColorKey",
  "accentColorKey",
  "iconSize",
  "iconColorKey",
  "categoryIcons",
  "cardRadius",
  "cardPadding",
  "journalTemplate",
  "cardGap",
  "showCardBorder",
  "photoRadius",
  "journalDisplay",
  "journalCards",
  "journalHeader",
];
function capture(setting = {}) {
  return {schemaVersion: 1, ...Object.fromEntries(fields.filter((key) => Object.hasOwn(setting, key)).map((key) => [key, setting[key]]))};
}
function publicationSnapshot(previous = {}, setting = {}) {
  if (previous.journalSnapshot && Object.keys(previous.journalSnapshot).length) {
    return capture(previous.journalSnapshot);
  }
  const published = Object.keys(previous.petReports || {}).length > 0 ||
    (!["draft", "partial"].includes(previous.reportStatus) &&
      (Object.keys(previous.values || {}).length > 0 || Object.keys(previous.petNotes || {}).length > 0));
  return capture(published && setting.legacyJournalSnapshot ? setting.legacyJournalSnapshot : setting);
}
module.exports = {capture, publicationSnapshot};
