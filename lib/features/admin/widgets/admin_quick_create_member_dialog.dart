// 檔案名稱：lib/features/admin/widgets/admin_quick_create_member_dialog.dart
// 功能說明：手動新增訂單時，讓店家快速建立會員基本資料，地址改為縣市/區域下拉
// 👤 後台快速建立會員彈窗

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/constants/taiwan_city_data.dart';

class AdminQuickCreateMemberDialog extends StatefulWidget {
  const AdminQuickCreateMemberDialog({
    super.key,
    required this.defaultPhone,
    this.theme,
  });

  final HomeThemeModel? theme;

  final String defaultPhone;

  @override
  State<AdminQuickCreateMemberDialog> createState() =>
      _AdminQuickCreateMemberDialogState();
}

class _AdminQuickCreateMemberDialogState
    extends State<AdminQuickCreateMemberDialog> {
  final TextEditingController _nameController = TextEditingController();
  late final TextEditingController _phoneController;

  String? _city;
  String? _district;
  final TextEditingController _detailAddressController =
      TextEditingController();

  final TextEditingController _emergencyNameController =
      TextEditingController();
  final TextEditingController _emergencyPhoneController =
      TextEditingController();

  String _emergencyRelation = '父母';

  final TextEditingController _emergencyAddressController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    final candidate = widget.defaultPhone.trim();
    // 無效搜尋字串不可直接成為電話，也不截斷成另一支號碼。
    _phoneController = TextEditingController(
      text: RegExp(r'^\d{0,10}$').hasMatch(candidate) ? candidate : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _detailAddressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _emergencyAddressController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請輸入會員姓名')));
      return;
    }

    if (phone.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請輸入手機號碼')));
      return;
    }

    if (!RegExp(r'^09\d{8}$').hasMatch(phone)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('手機號碼格式錯誤，請輸入 09 開頭共 10 碼')));
      return;
    }

    final fullAddress =
        '${_city ?? ''}${_district ?? ''}${_detailAddressController.text.trim()}';

    Navigator.pop(context, {
      'name': name,
      'phone': phone,
      'address': fullAddress,
      'emergencyName': _emergencyNameController.text.trim(),
      'emergencyPhone': _emergencyPhoneController.text.trim(),
      'emergencyRelation': _emergencyRelation,
      'emergencyAddress': _emergencyAddressController.text.trim(),
    });
  }

  InputDecoration _decoration(
    HomeThemeModel theme,
    String label,
    IconData icon, {
    String? hint,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, size: 20, color: theme.primaryColor),
    filled: true,
    fillColor: theme.primaryColor.withValues(alpha: .025),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: theme.cardBorderColor),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: theme.cardBorderColor),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: theme.primaryColor, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? HomeThemeModel.modernDefault;
    final media = MediaQuery.of(context);
    Widget section(
      String title,
      IconData icon,
      List<Widget> fields, {
      bool optional = false,
    }) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.cardBorderColor),
      ),
      child: optional
          ? ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 12),
              shape: const Border(),
              collapsedShape: const Border(),
              leading: Icon(icon, size: 20, color: theme.primaryColor),
              title: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.textColor,
                ),
              ),
              children: fields,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: theme.primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.textColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ...fields,
              ],
            ),
    );
    return Dialog(
      backgroundColor: theme.backgroundColor,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: (media.size.height - media.viewInsets.bottom) * .9,
        ),
        child: SizedBox(
          width: 620,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.person_add_alt_1,
                        color: theme.primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '建立無 APP 客人',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: theme.textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '先填姓名與手機，其他資料可稍後補齊。',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: theme.textColor.withValues(alpha: .65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '關閉建立客人',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      section('基本資料', Icons.person_outline, [
                        TextField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            theme,
                            '會員姓名 *',
                            Icons.person_outline,
                            hint: '怎麼稱呼這位客人',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          maxLength: 10,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            theme,
                            '手機號碼 *',
                            Icons.phone_outlined,
                            hint: '09 開頭，共 10 碼',
                          ).copyWith(counterText: ''),
                        ),
                      ]),
                      section('聯絡地址（選填）', Icons.location_on_outlined, [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _city,
                                isExpanded: true,
                                decoration: _decoration(
                                  theme,
                                  '縣市',
                                  Icons.location_city_outlined,
                                ),
                                items: cityData.keys
                                    .map(
                                      (city) => DropdownMenuItem(
                                        value: city,
                                        child: Text(city),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) => setState(() {
                                  _city = value;
                                  _district = null;
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('district-$_city-$_district'),
                                initialValue: _district,
                                isExpanded: true,
                                decoration: _decoration(
                                  theme,
                                  '區域',
                                  Icons.map_outlined,
                                ),
                                items:
                                    (_city == null
                                            ? <String>[]
                                            : cityData[_city]!)
                                        .map(
                                          (value) => DropdownMenuItem(
                                            value: value,
                                            child: Text(value),
                                          ),
                                        )
                                        .toList(),
                                onChanged: _city == null
                                    ? null
                                    : (value) =>
                                          setState(() => _district = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _detailAddressController,
                          decoration: _decoration(
                            theme,
                            '詳細地址',
                            Icons.home_outlined,
                            hint: '路名、門牌或樓層',
                          ),
                        ),
                      ], optional: true),
                      section('緊急聯絡人（選填）', Icons.contact_phone_outlined, [
                        TextField(
                          controller: _emergencyNameController,
                          decoration: _decoration(
                            theme,
                            '緊急聯絡人',
                            Icons.person_outline,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emergencyPhoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _decoration(
                            theme,
                            '緊急聯絡電話',
                            Icons.phone_outlined,
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _emergencyRelation,
                          isExpanded: true,
                          decoration: _decoration(
                            theme,
                            '與客人關係',
                            Icons.people_outline,
                          ),
                          items: ['父母', '夫妻', '配偶', '兄弟姊妹', '情侶', '朋友']
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(
                            () => _emergencyRelation = value ?? '父母',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emergencyAddressController,
                          decoration: _decoration(
                            theme,
                            '緊急聯絡地址',
                            Icons.home_outlined,
                          ),
                        ),
                      ], optional: true),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.textColor,
                            minimumSize: const Size.fromHeight(46),
                            side: BorderSide(color: theme.cardBorderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('取消'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('建立並繼續'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
