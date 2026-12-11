// 檔案名稱：lib/features/shop/pages/shop_change_request_page.dart
// 功能說明：店主送出店名、特寵字號與統編修改申請
// 📨 重要資料修改申請

import 'package:flutter/material.dart';
import 'package:petnest_saas/core/constants/taiwan_city_data.dart';
import '../../../core/services/owner_profile_change_service.dart';

class ShopChangeRequestPage extends StatefulWidget {
  const ShopChangeRequestPage({
    super.key,
    required this.shopId,
    required this.shopName,
    required this.currentPhone,
    required this.currentAddress,
    required this.currentCity,
    required this.currentDistrict,
    required this.currentLicenseNumber,
    required this.currentTaxId,
    required this.currentLineUrl,
    required this.currentIgUrl,
    required this.currentFbUrl,
    this.initialRequestType = 'name',
    this.initialNewCity,
    this.initialNewDistrict,
    this.initialNewAddress,
    this.initialHint,
  });

  final String shopId;
  final String shopName;
  final String currentPhone;
  final String currentCity;
  final String currentDistrict;
  final String currentAddress;
  final String currentLicenseNumber;
  final String currentTaxId;
  final String currentLineUrl;
  final String currentIgUrl;
  final String currentFbUrl;
  final String initialRequestType;
  final String? initialNewCity;
  final String? initialNewDistrict;
  final String? initialNewAddress;
  final String? initialHint;

  @override
  State<ShopChangeRequestPage> createState() => _ShopChangeRequestPageState();
}

class _ShopChangeRequestPageState extends State<ShopChangeRequestPage> {
  final _reasonController = TextEditingController();
  final _newValueController = TextEditingController();

  String _requestType = 'name';
  String _newCity = '新竹縣';
  String _newDistrict = '新埔鎮';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _requestType =
        [
          'name',
          'licenseNumber',
          'taxId',
          'phone',
          'address',
        ].contains(widget.initialRequestType)
        ? widget.initialRequestType
        : 'name';
    final city = widget.initialNewCity ?? widget.currentCity;
    if (cityData.containsKey(city)) {
      _newCity = city;
      final districts = cityData[city] ?? <String>[];
      final district = widget.initialNewDistrict ?? widget.currentDistrict;
      _newDistrict = districts.contains(district)
          ? district
          : (districts.isEmpty ? _newDistrict : districts.first);
    }
    final address = widget.initialNewAddress;
    if (address != null && address.trim().isNotEmpty) {
      _newValueController.text = address.trim();
    }
  }

  Future<void> _submitRequest() async {
    if (_submitting) return;
    final reason = _reasonController.text.trim();
    final value = _newValueController.text.trim();
    if (reason.isEmpty || value.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請填寫新資料與修改原因')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final saved = await OwnerProfileChangeService.instance.save(
        context,
        shopId: widget.shopId,
        kind: 'review',
        requestType: _requestType,
        reason: reason,
        updates: _requestType == 'address'
            ? {'city': _newCity, 'district': _newDistrict, 'address': value}
            : {_requestType: value},
      );
      if (!saved || !mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('申請已送出，平台核准前維持原資料。')));
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('送件未完成：$error')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _currentValueText() {
    switch (_requestType) {
      case 'name':
        return widget.shopName;
      case 'licenseNumber':
        return widget.currentLicenseNumber;
      case 'taxId':
        return widget.currentTaxId;
      case 'phone':
        return widget.currentPhone;
      case 'address':
        return '${widget.currentCity} ${widget.currentDistrict}\n${widget.currentAddress}';
      case 'lineUrl':
        return widget.currentLineUrl;
      case 'igUrl':
        return widget.currentIgUrl;
      case 'fbUrl':
        return widget.currentFbUrl;
      default:
        return '';
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _newValueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('重要資料修改申請')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _requestType,
            decoration: const InputDecoration(
              labelText: '申請類型',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'name', child: Text('店名修改')),
              DropdownMenuItem(value: 'licenseNumber', child: Text('特寵字號修改')),
              DropdownMenuItem(value: 'taxId', child: Text('統編修改')),
              DropdownMenuItem(value: 'phone', child: Text('電話修改')),
              DropdownMenuItem(value: 'address', child: Text('地址修改')),
            ],
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _requestType = value;

                if (_requestType == 'address') {
                  _newCity = cityData.containsKey(widget.currentCity)
                      ? widget.currentCity
                      : cityData.keys.first;
                  _newDistrict =
                      (cityData[_newCity] ?? []).contains(
                        widget.currentDistrict,
                      )
                      ? widget.currentDistrict
                      : cityData[_newCity]!.first;
                }

                _newValueController.clear();
              });
            },
          ),

          if ((widget.initialHint ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(widget.initialHint!),
          ],

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              '目前資料：${_currentValueText().isEmpty ? '尚未設定' : _currentValueText()}',
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ),

          const SizedBox(height: 16),

          if (_requestType == 'address') ...[
            DropdownButtonFormField<String>(
              initialValue: _newCity,
              decoration: const InputDecoration(
                labelText: '新縣市',
                border: OutlineInputBorder(),
              ),
              items: cityData.keys
                  .map(
                    (city) => DropdownMenuItem(value: city, child: Text(city)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _newCity = value;
                  _newDistrict = cityData[value]!.first;
                });
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              key: ValueKey(_newCity),
              initialValue: _newDistrict,
              decoration: const InputDecoration(
                labelText: '新區域',
                border: OutlineInputBorder(),
              ),
              items: (cityData[_newCity] ?? [])
                  .map(
                    (district) => DropdownMenuItem(
                      value: district,
                      child: Text(district),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _newDistrict = value;
                });
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _newValueController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '新詳細地址',
                border: OutlineInputBorder(),
              ),
            ),
          ] else ...[
            TextFormField(
              controller: _newValueController,
              maxLines: 1,
              keyboardType: _requestType == 'phone'
                  ? TextInputType.phone
                  : TextInputType.text,
              decoration: InputDecoration(
                labelText: _requestType == 'name'
                    ? '新店名'
                    : _requestType == 'licenseNumber'
                    ? '新的完整特寵字號'
                    : _requestType == 'taxId'
                    ? '新統編'
                    : _requestType == 'phone'
                    ? '新電話'
                    : _requestType == 'lineUrl'
                    ? '新 LINE 連結'
                    : _requestType == 'igUrl'
                    ? '新 IG 連結'
                    : _requestType == 'fbUrl'
                    ? '新 FB 連結'
                    : '申請修改後的新資料',
                border: const OutlineInputBorder(),
              ),
            ),
          ],

          const SizedBox(height: 16),

          TextFormField(
            controller: _reasonController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: '修改原因',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 24),
          const Text('填寫新資料與修改原因後即可送件；平台核准前，正式資料維持不變。'),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _submitting ? null : _submitRequest,
            child: Text(_submitting ? '送件處理中…' : '送出申請'),
          ),
        ],
      ),
    );
  }
}
