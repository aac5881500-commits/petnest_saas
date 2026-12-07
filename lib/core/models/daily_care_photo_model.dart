// 檔案名稱：lib/core/models/daily_care_photo_model.dart
// 功能說明：保存每日照護照片的預覽圖與一般顯示資料。
// 📷 每日照護照片 Model
// 前台入住期間主要使用 previewUrl 瀏覽。
// 高清下載資料另外存放於 daily_care_photo_downloads。
// 不保存手機原始超大照片。

import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'daily_care_date_helper.dart';

class DailyCarePhotoModel {
  const DailyCarePhotoModel({
    required this.id,
    required this.shopId,
    required this.bookingId,
    required this.roomId,
    required this.roomName,
    required this.recordDate,
    required this.sessionIndex,
    required this.sessionName,
    required this.previewUrl,
    required this.previewStoragePath,
    required this.createdAt,
    this.localBytes,
    this.dailyCareRecordId = '',
    this.taskKey = '',
    this.dateKey = '',
    this.previewBytes,
    this.uploadedByUid,
    this.uploadedByName,
    this.expiresAt,
    this.photoCleanupStatus = '',
  });

  /// 照片文件 ID
  final String id;

  /// Local draft only. Never serialized or sent to Firestore.
  final Uint8List? localBytes;

  /// 店家 ID
  final String shopId;

  /// 此次住宿訂單 ID
  final String bookingId;

  /// 對應 daily_care_records 文件 ID
  final String dailyCareRecordId;
  final String taskKey;

  /// 台北照護日 yyyyMMdd
  final String dateKey;

  /// 房間 ID
  final String roomId;

  /// 房號快照，例如 A01
  final String roomName;

  /// 照護日期
  final DateTime recordDate;

  /// 場次索引
  ///
  /// 0 = 第一場
  /// 1 = 第二場
  /// 2 = 第三場
  final int sessionIndex;

  /// 當時顯示名稱快照（僅顯示用，讀取仍靠 sessionIndex）
  final String sessionName;

  /// 前台平常瀏覽使用的小圖網址
  final String previewUrl;

  /// Firebase Storage 預覽圖實際路徑
  final String previewStoragePath;

  /// 預覽圖檔案大小
  final int? previewBytes;

  /// 上傳人員 UID
  final String? uploadedByUid;

  /// 上傳人員名稱快照
  final String? uploadedByName;

  /// 建立時間
  final DateTime? createdAt;

  /// 後端排程寫入的照片保存期限。固定為服務實際結束後 24 小時。
  final DateTime? expiresAt;

  /// 後端清理完成後為 cleaned。網址已清空，不可再載入。
  final String photoCleanupStatus;

  /// 保存期限是否已經過去，或後端已清掉檔案。
  bool get retentionEnded {
    if (photoCleanupStatus == 'cleaned') {
      return true;
    }
    return hasExpired();
  }

  /// 還能安全顯示的預覽網址。到期或已清理時不回傳網址。
  bool get canDisplayPreview {
    return previewUrl.trim().isNotEmpty && !retentionEnded;
  }

  /// 保存期限是否已經過去。
  bool hasExpired({DateTime? now}) {
    final DateTime? deadline = expiresAt;
    if (deadline == null) {
      return false;
    }
    return !(now ?? DateTime.now()).isBefore(deadline);
  }

  /// 是否進入最後 24 小時。
  bool expiringSoon({DateTime? now}) {
    final DateTime? deadline = expiresAt;
    if (deadline == null) {
      return false;
    }
    final DateTime current = now ?? DateTime.now();
    if (!deadline.isAfter(current)) {
      return false;
    }
    return deadline.difference(current) <= const Duration(hours: 24);
  }

  factory DailyCarePhotoModel.fromMap({
    required String id,
    required Map<String, dynamic> map,
  }) {
    return DailyCarePhotoModel(
      id: id,
      shopId: _readString(map['shopId']),
      bookingId: _readString(map['bookingId']),
      dailyCareRecordId: _readString(map['dailyCareRecordId']),
      taskKey: _readString(map['taskKey']),
      dateKey: _readCompactDateKey(map['dateKey']),
      roomId: _readString(map['roomId']),
      roomName: _readString(map['roomName']),
      recordDate: _readDateTime(map['recordDate']) ?? DateTime.now(),
      sessionIndex: _readInt(map['sessionIndex']),
      sessionName: _readString(map['sessionName']),
      previewUrl: _readString(map['previewUrl']),
      previewStoragePath: _readString(map['previewStoragePath']),
      previewBytes: _readNullableInt(map['previewBytes']),
      uploadedByUid: _readNullableString(map['uploadedByUid']),
      uploadedByName: _readNullableString(map['uploadedByName']),
      createdAt: _readDateTime(map['createdAt']),
      expiresAt: _readDateTime(map['expiresAt']),
      photoCleanupStatus: _readString(map['photoCleanupStatus']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'shopId': shopId,
      'bookingId': bookingId,
      'dailyCareRecordId': dailyCareRecordId,
      if (taskKey.isNotEmpty) 'taskKey': taskKey,
      'dateKey': dateKey.isNotEmpty
          ? dateKey
          : DailyCareDateHelper.recordIdDateKey(recordDate),
      'roomId': roomId,
      'roomName': roomName,
      'recordDate': Timestamp.fromDate(
        DailyCareDateHelper.calendarDateInTaipei(recordDate),
      ),
      'sessionIndex': sessionIndex,
      'sessionName': sessionName,
      'previewUrl': previewUrl,
      'previewStoragePath': previewStoragePath,
      'previewBytes': previewBytes,
      'uploadedByUid': uploadedByUid,
      'uploadedByName': uploadedByName,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'expiresAt': expiresAt == null ? null : Timestamp.fromDate(expiresAt!),
      'photoCleanupStatus': photoCleanupStatus,
    };
  }

  static String _readString(Object? value) {
    return value?.toString().trim() ?? '';
  }

  static String _readCompactDateKey(Object? value) {
    final String raw = _readString(
      value,
    ).replaceAll('/', '').replaceAll('-', '');
    if (raw.length >= 8) {
      return raw.substring(0, 8);
    }
    return raw;
  }

  static String? _readNullableString(Object? value) {
    final String result = _readString(value);
    return result.isEmpty ? null : result;
  }

  static int _readInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _readNullableInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '');
  }

  static DateTime? _readDateTime(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}

/// 日誌摘要與照片頁對同一筆本場照片的判定（日曆日 + sessionIndex）。
/// 不用場次顯示名稱當比對條件。
class DailyCarePhotoMatch {
  DailyCarePhotoMatch._();

  static String normalizeDateKey(String dateKey) {
    return DailyCareDateHelper.displayDateKey(dateKey);
  }

  static String canonicalDateKey(DateTime recordDate) {
    return DailyCareDateHelper.dateKey(
      DailyCareDateHelper.calendarDateInTaipei(recordDate),
    );
  }

  static String photoDisplayDateKey(DailyCarePhotoModel photo) {
    if (photo.dateKey.trim().isNotEmpty) {
      return normalizeDateKey(photo.dateKey);
    }
    return canonicalDateKey(photo.recordDate);
  }

  static bool matchesDate(DailyCarePhotoModel photo, String dateKey) {
    final String selected = normalizeDateKey(dateKey);
    if (selected.isEmpty) {
      return false;
    }
    return photoDisplayDateKey(photo) == selected;
  }

  static bool matchesSession({
    required DailyCarePhotoModel photo,
    required String dateKey,
    required int sessionIndex,
    String sessionName = '',
    String roomId = '',
  }) {
    if (!matchesDate(photo, dateKey)) {
      return false;
    }
    if (photo.sessionIndex != sessionIndex) {
      return false;
    }
    final String wantedRoom = roomId.trim();
    if (wantedRoom.isEmpty) {
      return true;
    }
    final String photoRoom = photo.roomId.trim();
    if (photoRoom.isEmpty) {
      return true;
    }
    return photoRoom == wantedRoom;
  }

  static List<DailyCarePhotoModel> sessionPhotos({
    required List<DailyCarePhotoModel> photos,
    required String dateKey,
    required int sessionIndex,
    String sessionName = '',
    String roomId = '',
  }) {
    return photos
        .where(
          (DailyCarePhotoModel photo) => matchesSession(
            photo: photo,
            dateKey: dateKey,
            sessionIndex: sessionIndex,
            sessionName: sessionName,
            roomId: roomId,
          ),
        )
        .toList();
  }

  /// 新資料只依 dailyCareRecordId；舊資料或錯 ID 時才用台北日＋場次＋房間。
  static List<DailyCarePhotoModel> recordPhotos({
    required List<DailyCarePhotoModel> photos,
    required String dailyCareRecordId,
    required String dateKey,
    required int sessionIndex,
    String roomId = '',
  }) {
    final String recordId = dailyCareRecordId.trim();
    return photos.where((DailyCarePhotoModel photo) {
      final String boundRecordId = photo.dailyCareRecordId.trim();
      // 正常新資料：精準綁定同一筆照護紀錄。
      if (recordId.isNotEmpty && boundRecordId == recordId) {
        return true;
      }
      // 相容舊資料與曾被舊版寫成不同 record ID 的照片：
      // 只要同一個台北日、同一場次、同一房間（安親無房間限制），
      // 就仍歸到目前這場照護紀錄。
      //
      // 這不能只在 boundRecordId 為空時才 fallback，
      // 因為目前問題正是照片已有舊／錯 record ID 而被排除。
      return matchesSession(
        photo: photo,
        dateKey: dateKey,
        sessionIndex: sessionIndex,
        roomId: roomId,
      );
    }).toList();
  }
}
