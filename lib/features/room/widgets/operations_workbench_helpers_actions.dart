part of 'operations_workbench.dart';

extension _OperationsWorkbenchActions on _OperationsWorkbenchState {
  Widget _action(
    String text,
    VoidCallback? onTap, {
    bool primary = false,
    IconData? icon,
  }) {
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
    if (primary) {
      return FilledButton.icon(
        onPressed: widget.busy ? null : onTap,
        style: style.copyWith(
          backgroundColor: const WidgetStatePropertyAll(opsBlue),
        ),
        icon: Icon(icon ?? Icons.arrow_forward, size: 16),
        label: Text(text),
      );
    }
    return OutlinedButton.icon(
      onPressed: widget.busy ? null : onTap,
      style: style.copyWith(
        foregroundColor: const WidgetStatePropertyAll(opsBlue),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Color(0xFFCFDAF0)),
        ),
      ),
      icon: Icon(icon ?? Icons.arrow_forward, size: 16),
      label: Text(text),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: data.date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null) widget.onDateSelected(date);
  }

  void _showRoom(OperationsRoom room) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: opsBackground,
      showDragHandle: true,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .87,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: _roomDetails(room),
        ),
      ),
    );
  }

  void _showRoomAt(OperationsRoom room, DateTime day) {
    // Wait for the parent to supply the newly selected date before opening.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showRoom(room);
    });
  }

  void _openTaskPage(WidgetBuilder builder) {
    if (widget.onTaskPage case final open?) {
      open(builder);
    } else {
      Navigator.of(context).push<void>(MaterialPageRoute(builder: builder));
    }
  }
}
