import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

Future<void> uploadCareTaskPhoto({
  required String bookingId,
  required String taskId,
  required String kind,
  required Uint8List bytes,
}) async {
  await FirebaseFunctions.instanceFor(
    region: 'asia-east1',
  ).httpsCallable('uploadBookingCareTaskPhoto').call({
    'bookingId': bookingId,
    'taskId': taskId,
    'kind': kind,
    'image': base64Encode(bytes),
  });
}

class CareTaskPhotoField extends StatefulWidget {
  const CareTaskPhotoField({
    super.key,
    required this.bytes,
    required this.enabled,
    required this.onChanged,
    this.hasPhoto = false,
  });

  final Uint8List? bytes;
  final bool enabled, hasPhoto;
  final ValueChanged<Uint8List?> onChanged;

  @override
  State<CareTaskPhotoField> createState() => _CareTaskPhotoFieldState();
}

class _CareTaskPhotoFieldState extends State<CareTaskPhotoField> {
  bool _picking = false;

  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 75,
      );
      if (photo == null || !mounted) return;
      if (await photo.length() > 5 * 1024 * 1024) {
        throw const FormatException();
      }
      final bytes = await FlutterImageCompress.compressWithList(
        await photo.readAsBytes(),
        minWidth: 960,
        minHeight: 960,
        quality: 72,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (bytes.isEmpty || bytes.length > 1024 * 1024) {
        throw const FormatException();
      }
      if (mounted) widget.onChanged(bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('無法處理照片，請選擇 5 MB 以內的 JPG 或 PNG。')),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hasPhoto) {
      return const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.image_outlined),
        title: Text('這筆紀錄已上傳照片'),
        subtitle: Text('每筆限一張，照片已同步至照護相簿。'),
      );
    }
    final bytes = widget.bytes;
    final enabled = widget.enabled && !_picking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        const Text('照護照片（選填，限一張）'),
        if (bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              bytes,
              width: 112,
              height: 84,
              fit: BoxFit.cover,
            ),
          ),
        Wrap(
          spacing: 6,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(bytes == null ? '選擇照片' : '更換照片'),
              onPressed: enabled ? _pick : null,
            ),
            if (bytes != null)
              TextButton(
                onPressed: enabled ? () => widget.onChanged(null) : null,
                child: const Text('移除'),
              ),
          ],
        ),
      ],
    );
  }
}
