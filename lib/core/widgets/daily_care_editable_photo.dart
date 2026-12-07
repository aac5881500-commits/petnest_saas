import 'package:flutter/material.dart';
import '../models/daily_care_photo_model.dart';
import 'daily_care_composed_photo.dart';

/// Inline frame controls; customer rendering continues to use the saved crop.
class DailyCareEditablePhoto extends StatefulWidget {
  const DailyCareEditablePhoto({
    super.key,
    required this.photo,
    required this.crop,
    required this.menuItems,
    required this.onSelect,
    required this.onCrop,
    this.enabled = true,
  });
  final DailyCarePhotoModel photo;
  final Map<String, dynamic> crop;
  final List<PopupMenuEntry<String>> menuItems;
  final ValueChanged<String> onSelect;
  final ValueChanged<Map<String, dynamic>> onCrop;
  final bool enabled;
  @override
  State<DailyCareEditablePhoto> createState() => _DailyCareEditablePhotoState();
}

class _DailyCareEditablePhotoState extends State<DailyCareEditablePhoto> {
  double startZoom = 1;
  bool get empty => widget.photo.id.startsWith('empty-slot-');
  void update(double zoom, double x, double y) => widget.onCrop({
    'id': widget.photo.id,
    'zoom': zoom.clamp(.25, 3),
    'x': x.clamp(-1, 1),
    'y': y.clamp(-1, 1),
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final zoom = (widget.crop['zoom'] as num).toDouble();
      final x = (widget.crop['x'] as num).toDouble(),
          y = (widget.crop['y'] as num).toDouble();
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (empty)
              const ColoredBox(
                color: Color(0xFFF1EEE6),
                child: Center(
                  child: Icon(Icons.add_photo_alternate_outlined, size: 32),
                ),
              )
            else
              GestureDetector(
                onScaleStart: widget.enabled
                    ? (_) {
                        startZoom = zoom;
                      }
                    : null,
                onScaleUpdate: widget.enabled
                    ? (details) => update(
                        startZoom * details.scale,
                        x - details.focalPointDelta.dx * 2 / size.maxWidth,
                        y - details.focalPointDelta.dy * 2 / size.maxHeight,
                      )
                    : null,
                child: DailyCareComposedPhoto(
                  photo: widget.photo,
                  crop: widget.crop,
                ),
              ),
            Positioned(
              top: 0,
              right: 0,
              child: Material(
                color: Colors.white.withValues(alpha: .92),
                borderRadius: BorderRadius.circular(8),
                child: PopupMenuButton<String>(
                  key: ValueKey('inline-photo-menu-${widget.photo.id}'),
                  enabled: widget.enabled,
                  tooltip: empty ? '加入照片' : '選擇照片與位置',
                  icon: Icon(empty ? Icons.add : Icons.more_horiz),
                  onSelected: widget.onSelect,
                  itemBuilder: (_) => widget.menuItems,
                ),
              ),
            ),
            if (!empty)
              Positioned(
                left: 0,
                bottom: 0,
                right: 0,
                child: Material(
                  color: Colors.white.withValues(alpha: .9),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: '縮小取景',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.enabled
                            ? () => update(zoom - .25, x, y)
                            : null,
                        icon: const Icon(Icons.remove, size: 16),
                      ),
                      Flexible(
                        child: Text(
                          '拖曳取景',
                          style: const TextStyle(fontSize: 10),
                          maxLines: 1,
                        ),
                      ),
                      IconButton(
                        tooltip: '放大取景',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.enabled
                            ? () => update(zoom + .25, x, y)
                            : null,
                        icon: const Icon(Icons.add, size: 16),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
