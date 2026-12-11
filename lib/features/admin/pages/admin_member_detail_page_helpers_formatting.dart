part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageFormatting on AdminMemberDetailPage {
  Widget _sectionTitle({
    required IconData icon,
    required Color color,
    required String title,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  String _logTitle(dynamic typeValue) {
    final type = typeValue?.toString() ?? '';

    switch (type) {
      case 'member_blacklisted':
        return '加入黑名單';
      case 'member_link_approved':
        return '確認會員綁定';
      case 'member_link_rejected':
        return '拒絕會員綁定';
      case 'member_blacklist_removed':
        return '解除黑名單';
      case 'member_vip_added':
        return '設為常客';
      case 'member_vip_removed':
        return '取消常客';
      case 'member_archived':
        return '封存會員';
      case 'member_unarchived':
        return '解除封存';
      case 'member_deleted':
        return '刪除會員';
      default:
        return type.isEmpty ? '操作紀錄' : type;
    }
  }

  /// 格式化點數流水時間。
  String _formatPointLogTime(DateTime value) {
    String twoDigits(int number) {
      return number.toString().padLeft(2, '0');
    }

    return '${value.year}/${twoDigits(value.month)}/${twoDigits(value.day)} '
        '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }

  String _formatTime(dynamic value) {
    if (value is! Timestamp) return '-';

    final dt = value.toDate();
    String two(int n) => n.toString().padLeft(2, '0');

    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}
