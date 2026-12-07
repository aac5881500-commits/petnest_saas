import '../models/daily_care_photo_composition.dart';
import 'daily_care_composed_photo.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/daily_care_photo_model.dart';

/// Photo frames are display-only. Never draw into the uploaded/downloaded file.
class DailyCarePhotoGallery extends StatelessWidget {
  const DailyCarePhotoGallery({
    super.key,
    required this.photos,
    this.style = '',
    this.radius = 10,
    this.composition = const DailyCarePhotoComposition(),
  });
  final List<DailyCarePhotoModel> photos;
  final String style;
  final double radius;
  final DailyCarePhotoComposition composition;

  static ImageProvider? provider(DailyCarePhotoModel photo) {
    if (photo.retentionEnded) return null;
    if (photo.localBytes != null) return MemoryImage(photo.localBytes!);
    if (photo.previewUrl.startsWith('assets/')) {
      return AssetImage(photo.previewUrl);
    }
    return photo.canDisplayPreview ? NetworkImage(photo.previewUrl) : null;
  }

  static Future<void> showUnframed(BuildContext context, ImageProvider image) =>
      showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        '原照片・未加框',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                Expanded(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                      child: Image(
                        image: image,
                        fit: BoxFit.contain,
                        errorBuilder: (_, e, s) => const Text(
                          '照片載入失敗',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget buildPhoto(
    BuildContext context,
    DailyCarePhotoModel photo,
    int index, {
    BoxFit fit = BoxFit.contain,
  }) {
    final image = provider(photo);
    return Semantics(
      label: '本場照片 ${index + 1}，點開看未加框照片',
      button: image != null,
      child: InkWell(
        key: ValueKey('care-photo-${photo.id}'),
        onTap: image == null ? null : () => showUnframed(context, image),
        child: Container(
          padding: EdgeInsets.all(
            style == 'storybook' || style == 'forest' ? 6 : 2,
          ),
          decoration: BoxDecoration(
            color: style == 'forest' ? const Color(0xFFF8F2E4) : Colors.white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFFE2DEDA)),
          ),
          child: ColoredBox(
            color: const Color(0xFFF0EFEC),
            child: image == null
                ? Center(
                    child: photo.retentionEnded
                        ? const Text('照片保存期限已結束', textAlign: TextAlign.center)
                        : const Icon(Icons.photo_outlined),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(radius / 2),
                    child: DailyCareComposedPhoto(
                      photo: photo,
                      crop: composition.crop(photo.id),
                      fit: fit,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = composition.arrange(this.photos);
    // New sessions are limited to 3 by the upload service; do not hide legacy photos.
    if (photos.isEmpty) return const SizedBox.shrink();
    if (style == 'storybook' || style == 'magazine') {
      return Column(
        children: [
          AspectRatio(
            aspectRatio: 1.6,
            child: buildPhoto(context, photos.first, 0),
          ),
          if (photos.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 1; i < photos.length; i++) ...[
                  if (i > 1) const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1.2,
                      child: buildPhoto(context, photos[i], i),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: photos.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: photos.length == 1 ? 1 : 2,
            childAspectRatio: 1.25,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) =>
              buildPhoto(context, photos[index], index),
        ),
        const SizedBox(height: 6),
        const Text('點開查看未加框照片', style: TextStyle(fontSize: 11)),
      ],
    );
  }
}

/// Protected download bytes are loaded only after the user asks to preview.
class DailyCareUnframedDownloadPreview extends StatefulWidget {
  const DailyCareUnframedDownloadPreview({super.key, required this.loadBytes});
  final Future<Uint8List> Function() loadBytes;
  @override
  State<DailyCareUnframedDownloadPreview> createState() =>
      _DailyCareUnframedDownloadPreviewState();
}

class _DailyCareUnframedDownloadPreviewState
    extends State<DailyCareUnframedDownloadPreview> {
  late final Future<Uint8List> _bytes = widget.loadBytes();
  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: SafeArea(
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 16),
              const Expanded(
                child: Text('未加框下載照片', style: TextStyle(color: Colors.white)),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              '沿用壓縮後高清照片，不含回報相框與文字。',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          Expanded(
            child: FutureBuilder<Uint8List>(
              future: _bytes,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      '無法讀取照片，請確認保存期限與網路後再試。',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return InteractiveViewer(
                  maxScale: 5,
                  child: Center(
                    child: Image.memory(snapshot.data!, fit: BoxFit.contain),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
