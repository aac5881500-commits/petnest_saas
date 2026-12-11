part of 'operations_workbench.dart';

extension _OperationsWorkbenchRoomDetails on _OperationsWorkbenchState {
  Widget _roomDetails(OperationsRoom? room) {
    if (room == null) {
      return OperationsSurface(
        child: const Center(
          child: OperationsEmpty(
            title: '每一天，都照顧得剛剛好',
            message: '選擇房間後，在這裡查看訂單、\n照護回報與房務操作。',
            icon: Icons.pets_outlined,
          ),
        ),
      );
    }
    final facts = data.day(room, data.date);
    final care = data.careItems
        .where((item) => item.roomId == room.id)
        .toList();
    final status = facts.status.presentation;
    return ListView(
      children: [
        OperationsSurface(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${room.name}・${opsShortDate(data.date)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: opsInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${room.type}　所選日期房況',
                      style: const TextStyle(color: opsMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              OperationsBadge(status.label, color: facts.status.color),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _section('訂單與入住資訊', Icons.description_outlined, [
          if (facts.orders.isEmpty)
            const OperationsEmpty(
              title: '今天還沒有小房客',
              message: '所選日期沒有有效訂單。\n有預訂後，入住資訊與寵物資料會在這裡顯示。',
              compact: true,
            )
          else
            for (final order in facts.orders) ...[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.pets, size: 18, color: opsBlue),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            opsPets(order.data).isEmpty
                                ? '寵物資料請見訂單'
                                : opsPets(order.data),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: opsInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _info(
                      '訂單編號',
                      (order.data['bookingCode'] ?? order.id).toString(),
                    ),
                    _info('服務期間', opsOrderRange(order.data)),
                    if ((order.data['customerName'] ?? '')
                        .toString()
                        .isNotEmpty)
                      _info('聯絡人', order.data['customerName'].toString()),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _action(
                    '查看訂單',
                    () => widget.onOrder(order),
                    primary: true,
                    icon: Icons.receipt_long_outlined,
                  ),
                  if (widget.onOrderCare != null)
                    _action(
                      '查看照護',
                      () => widget.onOrderCare!(order),
                      icon: Icons.pets_outlined,
                    ),
                ],
              ),
              if (order != facts.orders.last) const SizedBox(height: 12),
            ],
        ]),
        const SizedBox(height: 12),
        _section('今日照護回報', Icons.assignment_outlined, [
          if (care.isEmpty)
            OperationsEmpty(
              title: data.report?.hasError == true
                  ? '照護資料暫時讀取不到'
                  : data.report?.settingEnabled != true
                  ? '每日回報尚未啟用'
                  : !data.isToday
                  ? '歷史回報請至回報中心查詢'
                  : '目前沒有待填場次',
              message: data.report?.hasError == true
                  ? '請稍後重試，或至每日回報中心查看。'
                  : data.report?.settingEnabled != true
                  ? '啟用後，符合資格的入住訂單會顯示照護場次。'
                  : !data.isToday
                  ? '前往每日回報中心，查詢指定日期的照護紀錄。'
                  : '有符合資格的入住與照護場次時，\n會在這裡提醒你填寫。',
              icon: Icons.task_alt,
              compact: true,
            )
          else
            for (final item in care)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.sessionName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: opsInk,
                            ),
                          ),
                          const SizedBox(height: 5),
                          OperationsBadge(
                            item.statusLabel,
                            color: item.isCompleted
                                ? Colors.green.shade700
                                : const Color(0xFFDC8D20),
                          ),
                        ],
                      ),
                    ),
                    _action(
                      item.canFill ? '填寫回報' : '查看回報',
                      () => widget.onCare(item),
                      primary: item.canFill,
                      icon: Icons.edit_note_outlined,
                    ),
                  ],
                ),
              ),
          if (care.isEmpty && data.report?.settingEnabled == true)
            _action('前往每日回報', widget.onReports, icon: Icons.arrow_forward),
        ]),
        const SizedBox(height: 12),
        _section('房務作業', Icons.cleaning_services_outlined, [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: facts.status.color.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Icon(status.icon, color: facts.status.color, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '房間狀態：${status.label}',
                    style: TextStyle(
                      color: facts.status.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (!facts.status.canEditStatus)
            const Text(
              '歷史日期僅供查詢，無法變更房況。',
              style: TextStyle(color: opsMuted, fontSize: 12),
            )
          else if (facts.hasBooking ||
              const [
                'occupied',
                'checked_in',
                'daycare',
                'daycare_checked_in',
                'checkout_cleaning',
              ].contains(status.value))
            const Text(
              '此日有預訂、入住或退房清潔保留，請依原訂單與房務流程處理。',
              style: TextStyle(color: opsMuted, height: 1.6, fontSize: 12),
            )
          else if (status.value == 'cleaning')
            _action(
              '完成清潔',
              () => widget.onRoomStatus(room, 'cleaning_complete'),
              primary: true,
              icon: Icons.check,
            )
          else if (const ['closed', 'maintenance'].contains(status.value))
            _action(
              '管理房況與恢復開放',
              () => widget.onRoomRecord(room),
              icon: Icons.build_outlined,
            )
          else if (status.value == 'available')
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _action(
                  '關閉此日',
                  () => widget.onRoomStatus(room, 'closed'),
                  icon: Icons.block,
                ),
                _action(
                  '設為維修中',
                  () => widget.onRoomStatus(room, 'maintenance'),
                  icon: Icons.build_outlined,
                ),
              ],
            )
          else
            _action(
              '查看房務操作',
              () => widget.onRoomRecord(room),
              icon: Icons.settings_outlined,
            ),
        ]),
        const SizedBox(height: 12),
        OperationsSurface(
          padding: EdgeInsets.zero,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: const Icon(Icons.history, size: 20, color: opsBlue),
              title: const Text(
                '房務操作紀錄',
                style: TextStyle(
                  color: opsInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text(
                  '查看這個房間的完整操作紀錄與歷史日期。',
                  style: TextStyle(color: opsMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                _action(
                  '查看房間紀錄',
                  () => widget.onRoomRecord(room),
                  icon: Icons.history,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(color: opsMuted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(color: opsInk, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    ),
  );
}
