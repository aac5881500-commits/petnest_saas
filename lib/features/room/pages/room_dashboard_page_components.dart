part of 'room_dashboard_page.dart';

class _OpsStat {
  const _OpsStat({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback? onTap;
}

class _BookingHit {
  const _BookingHit({this.id = '', this.data});

  final String id;
  final Map<String, dynamic>? data;
}

String _roomTypeImageUrl(Map<String, dynamic>? roomTypeData) {
  if (roomTypeData == null) {
    return '';
  }
  final Object? images = roomTypeData['images'];
  if (images is! List || images.isEmpty) {
    return '';
  }
  final Object? firstImage = images.first;
  if (firstImage is String) {
    return firstImage;
  }
  if (firstImage is Map) {
    return (firstImage['imageUrl'] ?? '').toString();
  }
  return '';
}

class _RoomTypeThumb extends StatefulWidget {
  const _RoomTypeThumb({
    required this.shopId,
    required this.roomTypeId,
    this.size = 40,
  });

  final String shopId;
  final String roomTypeId;
  final double size;

  @override
  State<_RoomTypeThumb> createState() => _RoomTypeThumbState();
}

class _RoomTypeThumbState extends State<_RoomTypeThumb> {
  String _url = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _RoomTypeThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomTypeId != widget.roomTypeId ||
        oldWidget.shopId != widget.shopId) {
      _url = '';
      _load();
    }
  }

  Future<void> _load() async {
    final String roomTypeId = widget.roomTypeId;
    if (roomTypeId.isEmpty) {
      return;
    }
    String imageUrl = '';
    try {
      final DocumentSnapshot<Map<String, dynamic>> roomTypeDoc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(widget.shopId)
              .collection('room_types')
              .doc(roomTypeId)
              .get();
      imageUrl = _roomTypeImageUrl(roomTypeDoc.data());
    } catch (_) {}
    if (!mounted || roomTypeId != widget.roomTypeId || imageUrl.isEmpty) {
      return;
    }
    setState(() {
      _url = imageUrl;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_url.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          _url,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) {
                return const SizedBox.shrink();
              },
        ),
      ),
    );
  }
}
