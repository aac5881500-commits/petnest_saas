part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPageEditing on AdminMemberDetailPage {
  Future<void> _editAdminNote(BuildContext context, String currentNote) async {
    final controller = TextEditingController(text: currentNote);

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('店家備註'),
          content: TextField(
            controller: controller,
            maxLines: 6,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: '輸入店家備註...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('儲存'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    await FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId)
        .set({
          'adminNote1': result,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('店家備註已更新')));
    }
  }

  Future<void> _editManualMember(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final nameController = TextEditingController(
      text: (data['name'] ?? '').toString(),
    );
    final emergencyContact = data['emergencyContact'] is Map
        ? Map<String, dynamic>.from(data['emergencyContact'])
        : <String, dynamic>{};

    final emergencyNameController = TextEditingController(
      text: (emergencyContact['name'] ?? '').toString(),
    );
    final emergencyPhoneController = TextEditingController(
      text: (emergencyContact['phone'] ?? '').toString(),
    );
    String emergencyRelation =
        (emergencyContact['relation'] ?? '').toString().isEmpty
        ? '父母'
        : (emergencyContact['relation'] ?? '').toString();
    final emergencyAddressController = TextEditingController(
      text: (emergencyContact['address'] ?? '').toString(),
    );
    final addressController = TextEditingController(
      text: (data['address'] ?? '').toString(),
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('編輯手動會員資料'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: '姓名'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: '地址'),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '緊急聯絡人',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emergencyNameController,
                  decoration: const InputDecoration(labelText: '緊急聯絡人姓名'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emergencyPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: '緊急聯絡人電話'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: emergencyRelation,
                  decoration: const InputDecoration(labelText: '關係'),
                  items: const [
                    DropdownMenuItem(value: '父母', child: Text('父母')),
                    DropdownMenuItem(value: '夫妻', child: Text('夫妻')),
                    DropdownMenuItem(value: '配偶', child: Text('配偶')),
                    DropdownMenuItem(value: '兄弟姊妹', child: Text('兄弟姊妹')),
                    DropdownMenuItem(value: '情侶', child: Text('情侶')),
                    DropdownMenuItem(value: '朋友', child: Text('朋友')),
                    DropdownMenuItem(value: '其他', child: Text('其他')),
                  ],
                  onChanged: (value) {
                    emergencyRelation = value ?? '父母';
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emergencyAddressController,
                  decoration: const InputDecoration(labelText: '緊急聯絡人地址'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('儲存'),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    final newName = nameController.text.trim();
    final newPhone = (data['phone'] ?? '').toString().trim();

    if (newName.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('請輸入會員姓名')));
      }
      return;
    }

    await FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId)
        .set({
          'name': newName,
          'phone': newPhone,
          'address': addressController.text.trim(),
          'emergencyContact': {
            'name': emergencyNameController.text.trim(),
            'phone': emergencyPhoneController.text.trim(),
            'relation': emergencyRelation,
            'address': emergencyAddressController.text.trim(),
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    final bookingsSnapshot = await FirebaseFirestore.instance
        .collection('bookings')
        .where('shopId', isEqualTo: shopId)
        .where('userId', isEqualTo: userId)
        .get();

    final batch = FirebaseFirestore.instance.batch();

    for (final doc in bookingsSnapshot.docs) {
      batch.set(doc.reference, {
        'customerName': newName,
        'customerPhone': newPhone,
        'customerAddress': addressController.text.trim(),
        'customer': {
          'name': newName,
          'phone': newPhone,
          'address': addressController.text.trim(),
        },
        'emergencyContact': {
          'name': emergencyNameController.text.trim(),
          'phone': emergencyPhoneController.text.trim(),
          'relation': emergencyRelation,
          'address': emergencyAddressController.text.trim(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();

    nameController.dispose();
    addressController.dispose();
    emergencyNameController.dispose();
    emergencyPhoneController.dispose();
    emergencyAddressController.dispose();

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('手動會員資料已更新')));
    }
  }

  Future<void> _editManualPet(
    BuildContext context,
    Map<String, dynamic> pet,
  ) async {
    final petId = pet['petId']?.toString() ?? '';

    final nameController = TextEditingController(
      text: (pet['name'] ?? '').toString(),
    );
    final breedController = TextEditingController(
      text: (pet['breed'] ?? '').toString(),
    );
    final vaccineTypesController = TextEditingController(
      text: (pet['vaccineTypes'] ?? '').toString(),
    );
    String species = PetSpecies.of(pet);
    if (species.isEmpty) species = 'cat';
    String vaccine = PetSnapshot.medicalStatusText(pet);
    if (vaccine.isEmpty) vaccine = '無';
    String litterType = (pet['litterType'] ?? '').toString();
    final habits = PetProfileCatalog.cleanHabits(pet['careHabits'], species);
    final noteController = TextEditingController(
      text: (pet['note'] ?? '').toString(),
    );
    String gender = PetSpecies.genderLabel(pet['gender']);
    String age = (pet['age'] ?? '').toString();

    if (age != '6~12個月' &&
        age != '1~10歲' &&
        age != '10~12歲' &&
        age != '12歲以上') {
      age = '1~10歲';
    }

    bool isNeutered = pet['isNeutered'] == true;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('編輯寵物資料'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: species,
                      decoration: const InputDecoration(labelText: '寵物種類'),
                      items: const [
                        DropdownMenuItem(value: 'cat', child: Text('貓咪')),
                        DropdownMenuItem(value: 'dog', child: Text('狗狗')),
                      ],
                      onChanged: (v) => setDialogState(() {
                        species = v!;
                        breedController.clear();
                        vaccineTypesController.clear();
                        vaccine = '';
                        litterType = '';
                        habits.clear();
                      }),
                    ),
                    const SizedBox(height: 12),
                    PetCatalogField(
                      label: '疫苗類型',
                      value: vaccineTypesController.text,
                      options: PetProfileCatalog.vaccines(species),
                      multiple: true,
                      exclusiveValues: const {'未接種', '不確定'},
                      decoration: const InputDecoration(labelText: '疫苗類型（可複選）'),
                      onChanged: (v) =>
                          setDialogState(() => vaccineTypesController.text = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: '寵物名字'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('manual-gender-$species'),
                      value: gender,
                      decoration: const InputDecoration(labelText: '性別'),
                      items: const [
                        DropdownMenuItem(value: '公', child: Text('公')),
                        DropdownMenuItem(value: '母', child: Text('母')),
                      ],
                      onChanged: (value) {
                        gender = value ?? '';
                      },
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: age,
                      decoration: const InputDecoration(labelText: '年齡'),
                      items: const [
                        DropdownMenuItem(
                          value: '6~12個月',
                          child: Text('含6~12個月'),
                        ),
                        DropdownMenuItem(value: '1~10歲', child: Text('1~10歲')),
                        DropdownMenuItem(
                          value: '10~12歲',
                          child: Text('10~12歲'),
                        ),
                        DropdownMenuItem(value: '12歲以上', child: Text('12歲以上')),
                      ],
                      onChanged: (value) {
                        age = value ?? '1~10歲';
                      },
                    ),
                    const SizedBox(height: 12),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('是否已結紮'),
                      value: isNeutered,
                      onChanged: (value) {
                        setDialogState(() {
                          isNeutered = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    PetCatalogField(
                      label: '品種',
                      value: breedController.text,
                      options: PetProfileCatalog.breeds(species),
                      decoration: const InputDecoration(labelText: '品種（選填）'),
                      onChanged: (v) =>
                          setDialogState(() => breedController.text = v),
                    ),
                    const SizedBox(height: 12),
                    PetCatalogField(
                      label: '醫療狀況',
                      value: vaccine,
                      options: PetProfileCatalog.medical(species),
                      multiple: true,
                      exclusiveValues: const {'無', '不確定'},
                      decoration: const InputDecoration(labelText: '醫療狀況（可複選）'),
                      onChanged: (v) => setDialogState(() => vaccine = v),
                    ),
                    const SizedBox(height: 12),
                    if (species == 'cat')
                      PetCatalogField(
                        label: '貓砂種類',
                        value: litterType,
                        options: PetProfileCatalog.litters,
                        decoration: const InputDecoration(labelText: '貓砂種類'),
                        onChanged: (v) => setDialogState(() => litterType = v),
                      ),
                    for (final f in PetProfileCatalog.habits(species)) ...[
                      const SizedBox(height: 12),
                      PetCatalogField(
                        label: f.label,
                        value: habits[f.key] ?? '',
                        options: f.options,
                        decoration: InputDecoration(
                          labelText: '${f.label}（選填）',
                        ),
                        onChanged: (v) =>
                            setDialogState(() => habits[f.key] = v),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: '備註'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('儲存'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true || petId.isEmpty) return;

    final newName = nameController.text.trim();

    if (newName.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('請輸入寵物名字')));
      }
      return;
    }

    await FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .collection('members')
        .doc(userId)
        .collection('pets')
        .doc(petId)
        .set({
          'name': newName,
          'gender': gender,
          'careHabits': PetProfileCatalog.cleanHabits(habits, species),
          'age': age,
          'isNeutered': isNeutered,
          'breed': breedController.text.trim(),
          'species': species,
          'type': species,
          'vaccineTypes': vaccineTypesController.text.trim(),
          'medicalStatus': vaccine,
          'litterType': species == 'dog' ? '' : litterType,
          'note': noteController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    vaccineTypesController.dispose();
    nameController.dispose();
    breedController.dispose();
    noteController.dispose();

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('寵物資料已更新')));
    }
  }
}
