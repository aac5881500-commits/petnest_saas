import 'package:flutter/material.dart';

/// 送審的申請項目；核准後的營運收款開關由收款設定管理。
class EcpayApplicationMethods extends StatelessWidget {
  const EcpayApplicationMethods({
    super.key,
    required this.editable,
    required this.creditCard,
    required this.atm,
    required this.cvs,
    required this.onCreditCardChanged,
    required this.onAtmChanged,
    required this.onCvsChanged,
  });
  final bool editable, creditCard, atm, cvs;
  final ValueChanged<bool> onCreditCardChanged, onAtmChanged, onCvsChanged;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '申請付款方式',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Text('至少選擇一種，且須已向綠界開通。平台核准後，請在本分頁開啟收款開關。'),
          CheckboxListTile(
            title: const Text('信用卡'),
            value: creditCard,
            onChanged: editable ? (v) => onCreditCardChanged(v == true) : null,
          ),
          CheckboxListTile(
            title: const Text('ATM 虛擬帳號'),
            value: atm,
            onChanged: editable ? (v) => onAtmChanged(v == true) : null,
          ),
          CheckboxListTile(
            title: const Text('超商代碼'),
            value: cvs,
            onChanged: editable ? (v) => onCvsChanged(v == true) : null,
          ),
        ],
      ),
    ),
  );
}
