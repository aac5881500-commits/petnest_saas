import 'package:flutter/material.dart';
import '../models/daily_care_photo_composition.dart';
import '../models/daily_care_photo_model.dart';
import 'daily_care_composed_photo.dart';

class DailyCarePhotoComposer extends StatefulWidget {
  const DailyCarePhotoComposer({
    super.key,
    required this.photos,
    required this.initial,
    this.storybook = false,
  });
  final List<DailyCarePhotoModel> photos;
  final DailyCarePhotoComposition initial;
  final bool storybook;
  @override
  State<DailyCarePhotoComposer> createState() => _DailyCarePhotoComposerState();
}

class _DailyCarePhotoComposerState extends State<DailyCarePhotoComposer> {
  late final List<Map<String, dynamic>> slots = [
    for (final p in widget.initial.arrange(widget.photos))
      {...widget.initial.crop(p.id)},
    for (final p in widget.photos.where(
      (p) => widget.initial.hidden.contains(p.id),
    ))
      {...widget.initial.crop(p.id)},
  ];
  late final Set<String> hidden = widget.initial.hidden.toSet();
  List<Map<String, dynamic>> get visible =>
      slots.where((s) => !hidden.contains(s['id'])).toList();
  String label(int index) => widget.storybook
      ? const ['主照片（左上）', '照片 2（下方左）', '照片 3（下方右）'][index]
      : '照片位置 ${index + 1}';
  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    child: Scaffold(
      appBar: AppBar(
        title: const Text('編排回報照片'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, widget.initial),
            child: const Text('取消'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '顯示 ${visible.length} / ${widget.photos.length} 張',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text('勾選要放進回報的照片，用上下按鈕安排位置。調整取景只影響回報相框，原照片及下載檔會保留。'),
              const SizedBox(height: 16),
              for (final slot in slots) _card(slot),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: () => Navigator.pop(
              context,
              DailyCarePhotoComposition([
                for (final s in slots) {...s},
              ], hidden.toList()),
            ),
            child: const Text('套用照片編排'),
          ),
        ),
      ),
    ),
  );
  Widget _card(Map<String, dynamic> slot) {
    final photo = widget.photos.firstWhere((p) => p.id == slot['id']);
    final index = visible.indexOf(slot);
    final show = !hidden.contains(photo.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Checkbox(
                  value: show,
                  onChanged: (_) => setState(() {
                    if (show) {
                      hidden.add(photo.id);
                    } else {
                      hidden.remove(photo.id);
                    }
                  }),
                ),
                Expanded(
                  child: Text(
                    show ? label(index) : '不顯示在回報',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (show) ...[
                  IconButton(
                    tooltip: '往前移',
                    onPressed: index <= 0 ? null : () => _move(slot, -1),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  IconButton(
                    tooltip: '往後移',
                    onPressed: index >= visible.length - 1
                        ? null
                        : () => _move(slot, 1),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                ],
              ],
            ),
            if (show) ...[
              SizedBox(
                width: 280,
                child: AspectRatio(
                  aspectRatio: widget.storybook
                      ? const [.76, 1.20, 1.35][index]
                      : 1.3,
                  child: DailyCareComposedPhoto(photo: photo, crop: slot),
                ),
              ),
              _slider(slot, 'zoom', '縮放取景', .25, 3),
              _slider(slot, 'x', '左右取景', -1, 1),
              _slider(slot, 'y', '上下取景', -1, 1),
              TextButton(
                onPressed: () => setState(() {
                  slot.addAll({'zoom': 1.0, 'x': 0.0, 'y': 0.0});
                }),
                child: const Text('重設取景'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _slider(
    Map<String, dynamic> slot,
    String key,
    String title,
    double min,
    double max,
  ) => Row(
    children: [
      SizedBox(width: 76, child: Text(title)),
      Expanded(
        child: Slider(
          label: title,
          value: (slot[key] as num).toDouble(),
          min: min,
          max: max,
          onChanged: (value) => setState(() => slot[key] = value),
        ),
      ),
    ],
  );
  void _move(Map<String, dynamic> slot, int delta) => setState(() {
    final other = visible[visible.indexOf(slot) + delta];
    final a = slots.indexOf(slot), b = slots.indexOf(other);
    slots[a] = other;
    slots[b] = slot;
  });
}
