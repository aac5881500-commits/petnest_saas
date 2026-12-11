import 'package:petnest_saas/core/models/pet_profile_catalog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/pet_species.dart';

class AdminPetSection extends StatelessWidget {
  const AdminPetSection({
    super.key,
    required this.shopId,
    required this.member,
    required this.selectedPetIds,
    required this.tempPets,
    required this.onCreatePet,
    required this.onTogglePet,
    this.theme,
  });
  final String shopId;
  final Map<String, dynamic>? member;
  final Set<String> selectedPetIds;
  final List<Map<String, dynamic>> tempPets;
  final VoidCallback onCreatePet;
  final HomeThemeModel? theme;
  final void Function({
    required String petId,
    required Map<String, dynamic> petData,
    required bool selected,
  })
  onTogglePet;

  @override
  Widget build(BuildContext context) {
    if (member == null) return const SizedBox.shrink();
    final home = theme ?? HomeThemeModel.modernDefault;
    final id = (member!['userId'] ?? '').toString();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: home.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: home.cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '選擇入住貓咪',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: home.textColor,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onCreatePet,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('新增寵物'),
                style: TextButton.styleFrom(foregroundColor: home.primaryColor),
              ),
            ],
          ),
          Text(
            '可複選本次入住的貓咪',
            style: TextStyle(
              fontSize: 13,
              color: home.textColor.withValues(alpha: .65),
            ),
          ),
          const SizedBox(height: 14),
          if (member!['isTempAdminMember'] == true)
            _pets(
              home,
              tempPets
                  .where((p) => PetSpecies.of(p) == 'cat')
                  .map((p) => Map<String, dynamic>.from(p))
                  .toList(),
            )
          else
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              key: ValueKey('member-pets-$shopId-$id'),
              stream: FirebaseFirestore.instance
                  .collection('shops')
                  .doc(shopId)
                  .collection('members')
                  .doc(id)
                  .collection('pets')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('寵物資料暫時無法載入，請稍後再試。'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final byId = <String, Map<String, dynamic>>{
                  for (final doc in snapshot.data!.docs)
                    doc.id: {...doc.data(), 'petId': doc.id},
                };
                // Newly created pets must remain visible before the shop cache catches up.
                for (final pet in tempPets) {
                  final localId = (pet['petId'] ?? pet['id'] ?? '').toString();
                  if (localId.isNotEmpty) byId.putIfAbsent(localId, () => pet);
                }
                return _pets(
                  home,
                  byId.values.where((p) => PetSpecies.of(p) == 'cat').toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _pets(HomeThemeModel home, List<Map<String, dynamic>> pets) {
    if (pets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          '目前沒有符合種類的貓咪，請先新增或補齊寵物種類。',
          style: TextStyle(
            color: home.textColor.withValues(alpha: .7),
            height: 1.5,
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final pet in pets)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AdminPetSelectionCard(
              pet: pet,
              theme: home,
              selected: selectedPetIds.contains(
                (pet['petId'] ?? pet['id'] ?? '').toString(),
              ),
              onChanged: (selected) => onTogglePet(
                petId: (pet['petId'] ?? pet['id'] ?? '').toString(),
                petData: pet,
                selected: selected,
              ),
            ),
          ),
      ],
    );
  }
}

class AdminPetSelectionCard extends StatelessWidget {
  const AdminPetSelectionCard({
    super.key,
    required this.pet,
    required this.theme,
    required this.selected,
    required this.onChanged,
  });
  final Map<String, dynamic> pet;
  final HomeThemeModel theme;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final gender = PetSpecies.genderLabel(pet['gender']);
    String text(String key) => (pet[key] ?? '').toString().trim();
    final summary = <String>[
      PetSpecies.label(PetSpecies.of(pet)),
      if (gender.isNotEmpty) gender,
      if (text('age').isNotEmpty) text('age'),
      if (text('breed').isNotEmpty) text('breed'),
    ];
    final photo = text('photoUrl').isNotEmpty
        ? text('photoUrl')
        : text('imageUrl');
    final neuter = pet['isNeutered'];
    final details = <String, String>{
      '性別': gender.isEmpty ? '尚未提供' : gender,
      '年齡': text('age').isEmpty ? '尚未提供' : text('age'),
      '品種': text('breed').isEmpty ? '尚未提供' : text('breed'),
      '結紮狀況': neuter == true
          ? '有結紮'
          : neuter == false
          ? '未結紮'
          : '尚未提供',
      '疫苗紀錄': text('vaccineTypes').isEmpty ? '尚未提供' : text('vaccineTypes'),
      '健康資訊': text('medicalStatus').isEmpty ? '尚未提供' : text('medicalStatus'),
      '貓砂種類': text('litterType').isEmpty ? '尚未提供' : text('litterType'),
      if (text('note').isNotEmpty) '照護備註': text('note'),
    };
    for (final entry in <String, String>{
      'birthday': '生日',
      'weight': '體重',
      'feedingInstructions': '餵食說明',
      'allergy': '過敏紀錄',
      'medication': '用藥紀錄',
      'personality': '個性',
      'dislikes': '不喜歡的事',
      'emergencyBehavior': '特殊行為',
    }.entries) {
      if (text(entry.key).isNotEmpty) details[entry.value] = text(entry.key);
    }
    for (final entry in PetProfileCatalog.habitRows(
      pet['careHabits'],
      PetSpecies.of(pet),
    )) {
      details[entry.key] = entry.value;
    }
    Widget placeholder() => ColoredBox(
      color: theme.primaryColor.withValues(alpha: .09),
      child: Icon(Icons.pets_outlined, color: theme.primaryColor, size: 24),
    );
    return Material(
      color: selected
          ? Color.alphaBlend(
              theme.primaryColor.withValues(alpha: .07),
              theme.cardColor,
            )
          : theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? theme.primaryColor.withValues(alpha: .6)
              : theme.cardBorderColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckboxListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            value: selected,
            activeColor: theme.primaryColor,
            checkColor: Colors.white,
            secondary: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 48,
                height: 48,
                child: photo.isEmpty
                    ? placeholder()
                    : Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) => placeholder(),
                        loadingBuilder: (_, child, progress) =>
                            progress == null ? child : placeholder(),
                      ),
              ),
            ),
            title: Text(
              text('name').isEmpty ? '未命名寵物' : text('name'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.textColor,
              ),
            ),
            subtitle: Text(
              summary.join(' · '),
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: theme.textColor.withValues(alpha: .65),
              ),
            ),
            onChanged: (value) => onChanged(value == true),
          ),
          ExpansionTile(
            key: PageStorageKey(
              'manual-pet-info-${pet['petId'] ?? pet['id'] ?? pet['name']}',
            ),
            dense: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              '查看寵物資料',
              style: TextStyle(fontSize: 12, color: theme.primaryColor),
            ),
            iconColor: theme.primaryColor,
            children: [
              for (final entry in details.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 82,
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.textColor.withValues(alpha: .6),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: theme.textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
