import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petnest_saas/core/constants/store_constants.dart';
import 'package:petnest_saas/core/models/pre_arrival_guide_model.dart';
import 'package:petnest_saas/core/models/storefront_template_suite.dart';

/// Apply appearance to the same documents the individual page editors use.
class StorefrontTemplateService {
  StorefrontTemplateService(this.db);
  final FirebaseFirestore db;
  static const _guideTypes = [
    PreArrivalGuideServiceType.accommodation,
    PreArrivalGuideServiceType.daycare,
  ];

  DocumentReference<Map<String, dynamic>> _store(DocumentReference shop) => shop
      .collection(StoreConstants.settingsCollection)
      .doc(StoreConstants.settingsDocId);

  Future<void> apply({
    required String shopId,
    required String presetId,
    required Map<String, dynamic> homeDraft,
    required String uid,
  }) async {
    final suite = StorefrontTemplateSuite.suites[presetId]!;
    final shop = db.collection('shops').doc(shopId);
    final guides = shop.collection('pre_arrival_guides');
    await db.runTransaction((transaction) async {
      // Read both guides before any writes. Firestore retries if a colleague
      // edits a guide, keeping concurrent content or ordering changes intact.
      final snapshots = [
        for (final type in _guideTypes) await transaction.get(guides.doc(type)),
      ];
      final merge = SetOptions(merge: true);
      transaction.set(shop, suite.shopWrite(presetId, homeDraft), merge);
      transaction.set(_store(shop), {
        'shopId': shopId,
        ...StorefrontTemplateSuite.storeFields,
      }, merge);
      for (final snap in snapshots) {
        final existing = snap.data();
        final data = guideWrite(
          suite: suite,
          shopId: shopId,
          serviceType: snap.id,
          existing: existing,
          uid: uid,
        );
        transaction.set(snap.reference, data, merge);
      }
    });
  }

  static Map<String, dynamic> guideWrite({
    required StorefrontTemplateSuite suite,
    required String shopId,
    required String serviceType,
    required Map<String, dynamic>? existing,
    required String uid,
  }) {
    final styled =
        PreArrivalGuideModel.empty(shopId: shopId, serviceType: serviceType)
            .copyWith(
              style: suite.guide,
              appearance: StorefrontTemplateSuite.guideAppearance,
            )
            .toStorageMap(updatedBy: uid);
    if (existing == null) return styled;
    final blocks = existing['blocks'];
    final kept = [
      if (blocks is List)
        for (final raw in blocks)
          if (!PreArrivalGuideModel.isPresentationBlock(raw)) raw,
    ];
    return {
      'blocks': [
        ...kept,
        {...(styled['blocks'] as List).single as Map, 'sortOrder': kept.length},
      ],
      'updatedAt': styled['updatedAt'],
      'updatedBy': uid,
      if (existing.containsKey('style')) 'style': FieldValue.delete(),
      if (existing.containsKey('appearance')) 'appearance': FieldValue.delete(),
    };
  }

  Stream<bool> watchPageMatch(String shopId, String presetId) {
    final suite = StorefrontTemplateSuite.suites[presetId]!;
    final shop = db.collection('shops').doc(shopId);
    final refs = [
      shop,
      _store(shop),
      for (final type in _guideTypes)
        shop.collection('pre_arrival_guides').doc(type),
    ];
    return Stream<bool>.multi((controller) {
      final matches = <int, bool>{};
      final subscriptions = <StreamSubscription>[];
      for (final (index, ref) in refs.indexed) {
        subscriptions.add(
          ref.snapshots().listen((snapshot) {
            final data = snapshot.data();
            matches[index] = switch (index) {
              0 => StorefrontTemplateSuite.matchesFields(
                data,
                suite.shopFields,
              ),
              1 => StorefrontTemplateSuite.matchesFields(
                data,
                StorefrontTemplateSuite.storeFields,
              ),
              _ =>
                data != null &&
                    suite.matchesGuide(
                      PreArrivalGuideModel.fromMap(
                        shopId: shopId,
                        serviceType: ref.id,
                        data: data,
                      ),
                    ),
            };
            if (matches.length == refs.length) {
              controller.add(matches.values.every((m) => m));
            }
          }, onError: controller.addError),
        );
      }
      controller.onCancel = () async {
        await Future.wait(subscriptions.map((s) => s.cancel()));
      };
    }).distinct();
  }
}
