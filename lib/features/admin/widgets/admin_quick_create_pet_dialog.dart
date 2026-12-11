import 'package:flutter/material.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/pet_profile_catalog.dart';
import 'package:petnest_saas/core/models/shop_frontend_theme.dart';
import 'package:petnest_saas/features/pet/widgets/pet_profile_form.dart';

/// Manual bookings use the same species-specific profile inputs as members.
class AdminQuickCreatePetDialog extends StatefulWidget {
  const AdminQuickCreatePetDialog({
    super.key,
    this.theme,
    this.memberName = '',
  });
  final HomeThemeModel? theme;
  final String memberName;
  @override
  State<AdminQuickCreatePetDialog> createState() =>
      _AdminQuickCreatePetDialogState();
}

class _AdminQuickCreatePetDialogState extends State<AdminQuickCreatePetDialog> {
  final key = GlobalKey<FormState>();
  final name = TextEditingController(),
      breed = TextEditingController(),
      vaccine = TextEditingController(),
      medicalOther = TextEditingController(),
      litterOther = TextEditingController(),
      note = TextEditingController();
  String species = 'cat';
  String? gender, age, neuter, medical, litter;
  final Map<String, String> habits = {};
  @override
  void dispose() {
    for (final c in [name, breed, vaccine, medicalOther, litterOther, note]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _missingRequired() => [
    if (!['cat', 'dog'].contains(species)) '寵物種類',
    if (name.text.trim().isEmpty) '寵物名字',
  ];

  void submit() {
    final missing = _missingRequired();
    if (key.currentState?.validate() != true || missing.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('請完成：${missing.join('、')}')));
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'name': name.text.trim(),
      'type': species,
      'species': species,
      'gender': gender,
      'breed': breed.text.trim(),
      'age': age,
      'isNeutered': neuter == null || neuter!.isEmpty ? null : neuter == '有結紮',
      'medicalStatus': medical,
      'vaccineTypes': vaccine.text.trim(),
      'vaccine': '',
      'litterType': species == 'cat' ? litter : '',
      'careHabits': PetProfileCatalog.cleanHabits(habits, species),
      'note': note.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? ShopFrontendTheme.of(context).home;
    final media = MediaQuery.of(context);
    final phone = media.size.width < 600;
    final missing = _missingRequired();
    return Dialog(
      backgroundColor: theme.backgroundColor,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: phone ? 8 : 24,
        vertical: phone ? 12 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 720,
        height:
            (media.size.height - media.viewInsets.bottom) * (phone ? .94 : .88),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                border: Border(
                  bottom: BorderSide(
                    color: theme.cardBorderColor.withValues(alpha: .65),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.pets_outlined,
                          color: theme.primaryColor,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '認識這位毛孩',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: theme.textColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.memberName.isEmpty
                                  ? '新增寵物資料，安排更安心的住宿'
                                  : '為 ${widget.memberName} 新增寵物',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: theme.textColor.withValues(alpha: .65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '關閉新增寵物',
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.close,
                          color: theme.textColor.withValues(alpha: .6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final label in ['基本資料', '健康資訊', '生活習慣'])
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: .055),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: PetProfileForm(
                theme: theme,
                formKey: key,
                nameController: name,
                breedController: breed,
                otherMedicalController: medicalOther,
                otherLitterController: litterOther,
                noteController: note,
                vaccineController: vaccine,
                showPhoto: false,
                relaxedRequired: true,
                bottomPadding: 16,
                species: species,
                gender: gender,
                ageRange: age,
                neuterStatus: neuter,
                medicalStatus: medical,
                litterType: litter,
                careHabits: habits,
                onSpeciesChanged: (v) => setState(() {
                  if (v != null && v != species) {
                    species = v;
                    breed.clear();
                    vaccine.clear();
                    medicalOther.clear();
                    litterOther.clear();
                    medical = null;
                    litter = null;
                    habits.clear();
                  }
                }),
                onGenderChanged: (v) => setState(() => gender = v),
                onAgeChanged: (v) => setState(() => age = v),
                onNeuterChanged: (v) => setState(() => neuter = v),
                onMedicalChanged: (v) => setState(() => medical = v),
                onLitterChanged: (v) => setState(() => litter = v),
                onCareHabitChanged: (k, v) => setState(() => habits[k] = v),
                onPickPhoto: () {},
                onChanged: () => setState(() {}),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  missing.isEmpty
                      ? '種類與名字已填妥，其餘資料可稍後補齊。'
                      : '還需填寫 ${missing.length} 項必填資料',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textColor.withValues(alpha: .65),
                  ),
                ),
              ),
            ),
            PetFormStickyBar(
              theme: theme,
              primaryLabel: '儲存並選用寵物',
              secondaryLabel: '取消',
              onPrimary: submit,
              onSecondary: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
