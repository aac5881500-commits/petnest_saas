import 'package:petnest_saas/core/widgets/shop_frontend_theme_scope.dart';
import '../../../core/models/care_photo_category.dart';
// 檔案名稱：lib/features/booking/pages/customer_daily_care_photo_page.dart
// 功能說明：讓會員在入住期間查看店家回報的照護照片。
// 📷 客戶端每日照護照片頁
// 平常只載入 previewUrl 小圖，不提供原始下載版。
// 退房後的照片下載功能會由另一個流程處理。

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/daily_care_photo_model.dart';
import '../../../core/services/daily_care_photo_service.dart';
import 'customer_daily_care_download_page.dart';

class CustomerDailyCarePhotoPage extends StatefulWidget {
  const CustomerDailyCarePhotoPage({
    super.key,
    required this.bookingId,
    required this.roomName,
    this.shopId = '',
    this.photoId,
    this.initialCategory = CarePhotoCategory.all,
    this.photosOverride,
  });

  final String bookingId;
  final String roomName;
  final String shopId;
  final String? photoId;

  final CarePhotoCategory initialCategory;
  final Stream<List<DailyCarePhotoModel>>? photosOverride;
  @override
  State<CustomerDailyCarePhotoPage> createState() =>
      _CustomerDailyCarePhotoPageState();
}

class _CustomerDailyCarePhotoPageState
    extends State<CustomerDailyCarePhotoPage> {
  late CarePhotoCategory _category = widget.initialCategory;
  late final Stream<List<DailyCarePhotoModel>> _photos =
      widget.photosOverride ??
      DailyCarePhotoService.instance.streamBookingPhotos(
        bookingId: widget.bookingId,
        shopId: widget.shopId,
      );
  String get bookingId => widget.bookingId;
  String get shopId => widget.shopId;
  String get roomName => widget.roomName;
  String? get photoId => widget.photoId;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      appBar: AppBar(
        title: const Text('照護照片'),
        actions: <Widget>[
          if (photoId == null && shopId.trim().isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.push<void>(
                  context,
                  storefrontPageRoute<void>(
                    context,
                    builder: (_) => CustomerDailyCareDownloadPage(
                      shopId: shopId,
                      bookingId: bookingId,
                      roomName: roomName,
                    ),
                  ),
                );
              },
              child: const Text('全部下載'),
            ),
        ],
      ),
      body: StreamBuilder<List<DailyCarePhotoModel>>(
        stream: _photos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  '讀取照護照片失敗\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final List<DailyCarePhotoModel> allPhotos =
              (snapshot.data ?? <DailyCarePhotoModel>[])
                  .where((photo) => photoId == null || photo.id == photoId)
                  .toList();

          final photos = allPhotos.where(_category.includes).toList();

          final Map<String, List<DailyCarePhotoModel>> grouped =
              <String, List<DailyCarePhotoModel>>{};

          for (final DailyCarePhotoModel photo in photos) {
            final String dateKey = DailyCarePhotoMatch.photoDisplayDateKey(
              photo,
            );

            grouped.putIfAbsent(dateKey, () => <DailyCarePhotoModel>[]);

            grouped[dateKey]!.add(photo);
          }

          final List<String> dateKeys = grouped.keys.toList()..sort();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: <Widget>[
              _headerCard(),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in CarePhotoCategory.values)
                    ChoiceChip(
                      label: Text(
                        '${category.label} ${allPhotos.where(category.includes).length}',
                      ),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
              if (photos.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    '目前沒有${_category == CarePhotoCategory.all ? '照護' : _category.label}照片',
                    textAlign: TextAlign.center,
                  ),
                ),

              if (photos.isNotEmpty &&
                  photos.every(
                    (DailyCarePhotoModel photo) => photo.retentionEnded,
                  )) ...<Widget>[
                const SizedBox(height: 12),
                const Text(
                  '照片保存期限已結束',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '照護紀錄仍會保留，照片已依保存期限自動清除。',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],

              const SizedBox(height: 14),

              for (final String dateKey in dateKeys) ...<Widget>[
                _datePhotoCard(
                  context: context,
                  dateKey: dateKey,
                  photos: grouped[dateKey]!,
                ),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF3D6F9F).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF3D6F9F).withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.photo_camera_outlined,
              color: Color(0xFF3D6F9F),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _category == CarePhotoCategory.all
                      ? '住宿照護照片'
                      : '${_category.label}照片',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  roomName.trim().isEmpty
                      ? '每日回報、用藥與專屬服務照片'
                      : '$roomName・每日回報、用藥與專屬服務照片',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _datePhotoCard({
    required BuildContext context,
    required String dateKey,
    required List<DailyCarePhotoModel> photos,
  }) {
    photos.sort((DailyCarePhotoModel a, DailyCarePhotoModel b) {
      final int sessionCompare = a.sessionIndex.compareTo(b.sessionIndex);

      if (sessionCompare != 0) {
        return sessionCompare;
      }

      final DateTime aTime = a.createdAt ?? DateTime(1970);

      final DateTime bTime = b.createdAt ?? DateTime(1970);

      return aTime.compareTo(bTime);
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.calendar_today_outlined,
                size: 17,
                color: Color(0xFF3D6F9F),
              ),
              const SizedBox(width: 7),
              Text(
                dateKey,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${photos.length} 張',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),

          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: photos.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width < 600 ? 3 : 5,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final DailyCarePhotoModel photo = photos[index];

              if (photo.retentionEnded) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Text(
                        '照片保存期限已結束',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }
              if (photo.previewUrl.trim().isEmpty) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.photo_outlined, color: Colors.grey),
                  ),
                );
              }

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  _showPreview(context, photo);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Container(
                        color: Colors.grey.shade100,
                        child: Image.network(
                          photo.previewUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.grey,
                              ),
                            );
                          },
                        ),
                      ),

                      Positioned(
                        left: 5,
                        bottom: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            photo.sessionName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPreview(BuildContext context, DailyCarePhotoModel photo) {
    if (!photo.canDisplayPreview) {
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(18),
          backgroundColor: Colors.black,
          child: Stack(
            children: <Widget>[
              InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Image.network(
                  photo.previewUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox(
                      height: 300,
                      child: Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton.filled(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 16,
                child: FilledButton.icon(
                  onPressed: () async {
                    final Uri? uri = Uri.tryParse(photo.previewUrl);
                    if (uri == null) {
                      return;
                    }
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('下載這張'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
