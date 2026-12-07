import 'daily_care_photo_model.dart';

enum CarePhotoCategory {
  all('全部'),
  reports('照護回報'),
  medication('用藥'),
  addons('加值服務');

  const CarePhotoCategory(this.label);
  final String label;
  bool includes(DailyCarePhotoModel photo) => this == all || this == of(photo);
  static CarePhotoCategory of(DailyCarePhotoModel photo) {
    if (photo.taskKey.startsWith('medication:')) return medication;
    if (photo.taskKey.startsWith('service:')) return addons;
    if (photo.sessionIndex < 0 || photo.roomId == 'task') {
      return photo.sessionName.contains('用藥') ? medication : addons;
    }
    return reports;
  }
}
