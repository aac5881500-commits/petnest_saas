import 'care_task_dialog.dart';

/// Each destination owns its open order; selecting a tab returns to its root.
class CareReportNavigation<T> {
  CareReportNavigation(this.selected);
  T selected;
  final Map<T, CareReportTarget> _targets = {};
  CareReportTarget? get target => _targets[selected];
  void open(CareReportTarget target) {
    _targets[selected] = target;
  }

  void close() {
    _targets.remove(selected);
  }

  void select(T destination) {
    selected = destination;
    _targets.remove(destination);
  }
}
