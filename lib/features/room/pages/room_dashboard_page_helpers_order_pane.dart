part of 'room_dashboard_page.dart';

extension _RoomDashboardPageOrderPane on _RoomDashboardPageState {
  Widget _withOrderPane(Widget list) {
    final selection = _openBooking;
    final task = _activeShiftTask;
    final hasDetail = selection != null || task != null;
    void close() => _updateSplitState(() {
      _openBooking = null;
      _activeShiftTask = null;
    });
    return LayoutBuilder(
      builder: (context, bounds) {
        final split = hasDetail && bounds.maxWidth >= 900;
        final visible = split && !_workPaneCollapsed;
        final paneToggle = split
            ? TextButton.icon(
                onPressed: () =>
                    _updateSplitState(() => _workPaneCollapsed = visible),
                icon: Icon(visible ? Icons.chevron_left : Icons.chevron_right),
                label: Text(visible ? '收合訂單清單' : '展開訂單清單'),
              )
            : null;
        final maxWidth = bounds.maxWidth - 520;
        final width = split
            ? (_workPaneWidth ?? (bounds.maxWidth * .34).clamp(310.0, 470.0))
                  .clamp(280.0, maxWidth)
                  .toDouble()
            : bounds.maxWidth;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Offstage(
              offstage: hasDetail && !visible,
              child: SizedBox(width: width, child: list),
            ),
            if (visible)
              MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (event) => _updateSplitState(() {
                    _workPaneWidth = (width + event.delta.dx)
                        .clamp(280.0, maxWidth)
                        .toDouble();
                  }),
                  child: const VerticalDivider(width: 10, thickness: 1),
                ),
              ),
            if (task != null) ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: close,
                        icon: const Icon(Icons.close),
                        label: const Text('返回今日行程'),
                      ),
                    ),
                    Expanded(
                      child: Navigator(
                        key: ObjectKey(task),
                        onGenerateInitialRoutes: (_, _) {
                          final route = MaterialPageRoute<void>(builder: task);
                          route.popped.then((_) {
                            if (mounted && identical(_activeShiftTask, task)) {
                              close();
                            }
                          });
                          return [
                            MaterialPageRoute<void>(
                              builder: (_) => const SizedBox.shrink(),
                            ),
                            route,
                          ];
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (selection != null) ...[
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey((selection.id, selection.section)),
                  child: selection.data == null
                      ? AdminBookingRouteGate(
                          bookingId: selection.id,
                          shopId: widget.shopId,
                          canEdit: _canManageCare,
                          initialSection: selection.section,
                          onClose: close,
                          paneToggle: paneToggle,
                        )
                      : AdminBookingRoute.page(
                          bookingId: selection.id,
                          data: selection.data,
                          shopId: widget.shopId,
                          canEdit: _mayEditOrder(selection.data),
                          initialSection: selection.section,
                          onClose: close,
                          paneToggle: paneToggle,
                        ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
