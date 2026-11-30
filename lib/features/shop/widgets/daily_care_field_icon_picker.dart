import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/daily_care_setting_model.dart';
import '../../../core/widgets/daily_care_field_icon.dart';
import '../../../core/services/daily_care_background_service.dart';

class DailyCareFieldIconPicker extends StatefulWidget {
  const DailyCareFieldIconPicker({
    super.key,
    required this.shopId,
    required this.field,
    this.uploadOverride,
  });
  final String shopId;
  final DailyCareCustomField field;
  final Future<DailyCareCustomField?> Function()? uploadOverride;
  @override
  State<DailyCareFieldIconPicker> createState() =>
      _DailyCareFieldIconPickerState();
}

class _DailyCareFieldIconPickerState extends State<DailyCareFieldIconPicker> {
  late DailyCareCustomField selected = widget.field;
  bool uploading = false;
  String error = '';
  Future<void> upload() async {
    setState(() {
      uploading = true;
      error = '';
    });
    try {
      DailyCareCustomField? result;
      if (widget.uploadOverride != null) {
        result = await widget.uploadOverride!();
      } else {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 256,
          maxHeight: 256,
          imageQuality: 90,
        );
        if (file != null) {
          final bytes = await file.readAsBytes();
          if (bytes.length > 1024 * 1024) throw Exception('圖示請使用1MB以內圖片');
          final name = file.name.toLowerCase();
          final mime = name.endsWith('.png')
              ? 'image/png'
              : name.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
          final image = await DailyCareBackgroundService.instance.uploadBytes(
            shopId: widget.shopId,
            bytes: bytes,
            contentType: mime,
            folder: 'daily_care/settings/field_icons',
            filePrefix: 'icon_',
          );
          result = selected.copyWith(
            iconKey: '',
            iconUrl: image.downloadUrl,
            iconStoragePath: image.storagePath,
          );
        }
      }
      if (mounted && result != null) setState(() => selected = result!);
    } catch (e) {
      if (mounted) setState(() => error = '圖示上傳失敗：$e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.field.label}的圖示'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('選內建圖示，或上傳自己的小圖。圖示會跟隨此自訂項目，切換快速模板也保留。'),
            const SizedBox(height: 12),
            Center(
              child: DailyCareFieldIcon(
                fieldKey: selected.id,
                setting: DailyCareSettingModel(customFields: [selected]),
                size: 48,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final entry in DailyCareFieldIcon.labels.entries)
                  Tooltip(
                    message: entry.value,
                    child: InkWell(
                      key: ValueKey('select-care-icon-${entry.key}'),
                      onTap: uploading
                          ? null
                          : () => setState(
                              () => selected = selected.copyWith(
                                iconKey: entry.key,
                                iconUrl: '',
                                iconStoragePath: '',
                              ),
                            ),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected.iconKey == entry.key
                              ? const Color(0xFFFFEBD0)
                              : Colors.white,
                          border: Border.all(color: const Color(0xFFE2D4C3)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DailyCareFieldIcon(
                          fieldKey: entry.key,
                          setting: const DailyCareSettingModel(),
                          size: 30,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('upload-care-field-icon'),
              onPressed: uploading ? null : upload,
              icon: const Icon(Icons.upload_outlined),
              label: Text(uploading ? '正在上傳…' : '上傳自己的圖示'),
            ),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: Colors.red)),
            const Text(
              '請回照護內容頁按確認儲存，正式回報才會使用新圖示。',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: uploading ? null : () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      TextButton(
        onPressed: uploading
            ? null
            : () => setState(
                () => selected = selected.copyWith(
                  iconKey: '',
                  iconUrl: '',
                  iconStoragePath: '',
                ),
              ),
        child: const Text('清除圖示'),
      ),
      FilledButton(
        onPressed: uploading ? null : () => Navigator.pop(context, selected),
        child: const Text('使用此圖示'),
      ),
    ],
  );
}
