part of 'operations_workbench.dart';

class OperationsSurface extends StatelessWidget {
  const OperationsSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: opsLine),
    ),
    child: child,
  );
}

class OperationsEmpty extends StatelessWidget {
  const OperationsEmpty({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.event_available_outlined,
    this.compact = false,
  });
  final String title, message;
  final IconData icon;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final illustration = Container(
      padding: EdgeInsets.all(compact ? 11 : 17),
      decoration: const BoxDecoration(
        color: Color(0xFFEEF3FC),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: const Color(0xFF829AC6),
        size: compact ? 23 : 34,
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          title,
          textAlign: compact ? TextAlign.left : TextAlign.center,
          style: const TextStyle(
            color: opsInk,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: compact ? TextAlign.left : TextAlign.center,
          style: const TextStyle(color: opsMuted, height: 1.6, fontSize: 12),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 13 : 30,
        horizontal: 10,
      ),
      child: compact
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                illustration,
                const SizedBox(width: 13),
                Expanded(child: text),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [illustration, const SizedBox(height: 14), text],
            ),
    );
  }
}

class OperationsBadge extends StatelessWidget {
  const OperationsBadge(
    this.label, {
    super.key,
    this.color = opsBlue,
    this.icon,
  });
  final String label;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
