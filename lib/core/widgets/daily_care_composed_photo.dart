import 'package:flutter/material.dart';
import '../models/daily_care_photo_composition.dart';
import '../models/daily_care_photo_model.dart';
import 'daily_care_photo_gallery.dart';

/// Shared by the final report and the editor's crop preview.
class DailyCareComposedPhoto extends StatelessWidget {
  const DailyCareComposedPhoto({
    super.key,
    required this.photo,
    required this.crop,
    this.fit = BoxFit.cover,
  });
  final DailyCarePhotoModel photo;
  final Map<String, dynamic> crop;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final provider = DailyCarePhotoGallery.provider(photo);
    if (provider == null) {
      return const Center(child: Icon(Icons.photo_outlined));
    }
    final normalized = DailyCarePhotoComposition.decode({
      'slots': [crop],
    }).crop(photo.id);
    return ClipRect(
      child: Transform.scale(
        scale: (normalized['zoom'] as num).toDouble(),
        alignment: Alignment(
          (normalized['x'] as num).toDouble(),
          (normalized['y'] as num).toDouble(),
        ),
        child: FittedBox(
          fit: fit,
          alignment: Alignment(
            (normalized['x'] as num).toDouble(),
            (normalized['y'] as num).toDouble(),
          ),
          child: Image(
            image: provider,
            errorBuilder: (_, e, s) => const SizedBox(
              width: 100,
              height: 100,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      ),
    );
  }
}
