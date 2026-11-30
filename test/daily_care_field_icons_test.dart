import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/daily_care_setting_model.dart';
import 'package:petnest_saas/core/models/daily_care_appearance_preset.dart';
import 'package:petnest_saas/core/widgets/daily_care_field_icon.dart';
import 'package:petnest_saas/features/shop/widgets/daily_care_field_icon_picker.dart';
void main() {
  const field = DailyCareCustomField(id:'custom1',label:'梳毛',category:'relax',inputType:'yesNo');
  test('legacy fields retain map shape; template switching preserves owner icon metadata', () {
    expect(field.toMap().length,4);
    final own=field.copyWith(iconKey:'catGrass',iconUrl:'https://example.com/icon.png',iconStoragePath:'shops/s/icon.png');
    expect(DailyCareCustomField.fromMap(own.toMap()).toMap(),own.toMap());
    for(final preset in dailyCareAppearancePresets) {
      expect(preset.apply(DailyCareSettingModel(customFields:[own])).customFields.single.toMap(),own.toMap());
    }
  });
  testWidgets('all default icons load and render their SVG assets', (tester) async {
    for(final key in DailyCareFieldIcon.labels.keys) {
      expect(await rootBundle.loadString(DailyCareFieldIcon.asset(key)),contains('<svg'));
    }
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Wrap(children:[for(final key in DailyCareFieldIcon.labels.keys) DailyCareFieldIcon(fieldKey:key,setting:const DailyCareSettingModel())]))));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(find.byType(DailyCareFieldIcon),findsNWidgets(19));
  });
  testWidgets('owner chooses icon without changing custom field identity or report type', (tester) async {
    DailyCareCustomField? result;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()async {result=await showDialog<DailyCareCustomField>(context:context,builder:(_)=>const DailyCareFieldIconPicker(shopId:'s',field:field));},child:const Text('open'))))));
    await tester.tap(find.text('open')); await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-care-icon-wandToy'))); await tester.pump();
    await tester.tap(find.text('使用此圖示')); await tester.pumpAndSettle();
    expect(result?.iconKey,'wandToy'); expect(result?.id,field.id); expect(result?.label,field.label); expect(result?.inputType,field.inputType);
  });
}
