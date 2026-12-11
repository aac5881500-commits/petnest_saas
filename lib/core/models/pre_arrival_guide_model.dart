import 'package:petnest_saas/core/models/pre_arrival_appearance.dart';
// 檔案名稱：lib/core/models/pre_arrival_guide_model.dart
// 功能說明：入住前準備：店家公告圖文，不是法律條款。

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petnest_saas/core/utils/safe_parse.dart';

class PreArrivalGuideServiceType {
  PreArrivalGuideServiceType._();

  static const String accommodation = 'accommodation';
  static const String daycare = 'daycare';

  static bool isValid(String value) {
    return value == accommodation || value == daycare;
  }
}

class PreArrivalGuideBlockType {
  PreArrivalGuideBlockType._();

  static const String heading = 'heading';
  static const String text = 'text';
  static const String image = 'image';
  static const String checklist = 'checklist';

  static bool isValid(String value) {
    return value == heading ||
        value == text ||
        value == image ||
        value == checklist;
  }
}

class PreArrivalGuideBlock {
  const PreArrivalGuideBlock({
    required this.id,
    required this.type,
    this.text = '',
    this.imageUrl = '',
    this.storagePath = '',
    this.caption = '',
    this.sortOrder = 0,
  });

  final String id;
  final String type;
  final String text;
  final String imageUrl;
  final String storagePath;
  final String caption;
  final int sortOrder;

  bool get hasVisibleContent {
    if (type == PreArrivalGuideBlockType.image) {
      return imageUrl.trim().isNotEmpty || storagePath.trim().isNotEmpty;
    }
    return text.trim().isNotEmpty;
  }

  factory PreArrivalGuideBlock.fromMap(dynamic raw, {int fallbackOrder = 0}) {
    final Map<String, dynamic> map = SafeParse.parseMap(raw);
    final String type = SafeParse.parseString(map['type']);
    return PreArrivalGuideBlock(
      id: SafeParse.parseString(map['id']),
      type: PreArrivalGuideBlockType.isValid(type)
          ? type
          : PreArrivalGuideBlockType.text,
      text: SafeParse.parseString(map['text']),
      imageUrl: SafeParse.parseString(map['imageUrl']),
      storagePath: SafeParse.parseString(map['storagePath']),
      caption: SafeParse.parseString(map['caption']),
      sortOrder: SafeParse.parseMoney(
        map['sortOrder'],
        fallback: fallbackOrder,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'type': type,
      'text': text,
      'imageUrl': imageUrl,
      'storagePath': storagePath,
      'caption': caption,
      'sortOrder': sortOrder,
    };
  }

  PreArrivalGuideBlock copyWith({
    String? id,
    String? type,
    String? text,
    String? imageUrl,
    String? storagePath,
    String? caption,
    int? sortOrder,
  }) {
    return PreArrivalGuideBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      storagePath: storagePath ?? this.storagePath,
      caption: caption ?? this.caption,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

class PreArrivalGuideStyle {
  static const classic = 'classic';
  static const packing = 'packing';
  static const timeline = 'timeline';
  static const minimal = 'minimal';
  static const values = [classic, packing, timeline, minimal];
  static String parse(dynamic value) =>
      values.contains(value) ? value as String : classic;
}

class PreArrivalGuideModel {
  static const presentationBlockId = '__petnest_pre_arrival_presentation_v1';
  const PreArrivalGuideModel({
    required this.shopId,
    required this.serviceType,
    this.enabled = false,
    this.style = PreArrivalGuideStyle.classic,
    this.appearance = const PreArrivalAppearance(),
    this.title = '入住前請準備',
    this.blocks = const <PreArrivalGuideBlock>[],
    this.inheritAccommodation = false,
    this.updatedAt,
    this.updatedBy = '',
  });

  final String shopId;
  final String serviceType;
  final bool enabled;
  final String style;
  final PreArrivalAppearance appearance;
  final String title;
  final List<PreArrivalGuideBlock> blocks;
  final bool inheritAccommodation;
  final DateTime? updatedAt;
  final String updatedBy;

  String get displayTitle {
    final String value = title.trim();
    if (value.isNotEmpty) {
      return value;
    }
    return serviceType == PreArrivalGuideServiceType.daycare
        ? '安親前準備'
        : '入住前準備';
  }

  List<PreArrivalGuideBlock> get visibleBlocks {
    final List<PreArrivalGuideBlock> sorted =
        List<PreArrivalGuideBlock>.from(blocks)..sort(
          (PreArrivalGuideBlock a, PreArrivalGuideBlock b) =>
              a.sortOrder.compareTo(b.sortOrder),
        );
    return sorted
        .where((PreArrivalGuideBlock block) => block.hasVisibleContent)
        .toList();
  }

  bool get hasCustomerContent => enabled && visibleBlocks.isNotEmpty;

  factory PreArrivalGuideModel.empty({
    required String shopId,
    required String serviceType,
  }) {
    return PreArrivalGuideModel(
      shopId: shopId.trim(),
      serviceType: serviceType,
      title: serviceType == PreArrivalGuideServiceType.daycare
          ? '安親前準備'
          : '入住前準備',
    );
  }

  static bool isPresentationBlock(Object? raw) =>
      raw is Map &&
      raw['id'] == presentationBlockId &&
      raw['type'] == 'text' &&
      raw['text'] == '' &&
      raw['presentation'] is Map &&
      raw['presentation']['version'] == 1;

  factory PreArrivalGuideModel.fromMap({
    required String shopId,
    required String serviceType,
    Map<String, dynamic>? data,
  }) {
    final Map<String, dynamic> map = SafeParse.parseMap(data);
    final List<PreArrivalGuideBlock> blocks = <PreArrivalGuideBlock>[];
    final List<dynamic> rawBlocks = SafeParse.parseList(map['blocks']);
    Map<String, dynamic>? presentation;
    for (int i = 0; i < rawBlocks.length; i++) {
      final raw = SafeParse.parseMap(rawBlocks[i]);
      if (isPresentationBlock(raw)) {
        presentation = SafeParse.parseMap(raw['presentation']);
        continue;
      }
      blocks.add(PreArrivalGuideBlock.fromMap(rawBlocks[i], fallbackOrder: i));
    }
    return PreArrivalGuideModel(
      shopId: shopId.trim(),
      serviceType: serviceType,
      enabled: SafeParse.parseBool(map['enabled']),
      style: PreArrivalGuideStyle.parse(
        presentation == null ? map['style'] : presentation['style'],
      ),
      appearance: PreArrivalAppearance.fromMap(
        presentation == null ? map['appearance'] : presentation['appearance'],
      ),
      title: SafeParse.parseString(map['title'], fallback: '入住前請準備'),
      blocks: blocks,
      inheritAccommodation: SafeParse.parseBool(map['inheritAccommodation']),
      updatedAt: SafeParse.parseDate(map['updatedAt']),
      updatedBy: SafeParse.parseString(map['updatedBy']),
    );
  }

  Map<String, dynamic> toMap({required String updatedBy}) {
    final List<PreArrivalGuideBlock> ordered = List<PreArrivalGuideBlock>.from(
      blocks,
    );
    for (int i = 0; i < ordered.length; i++) {
      ordered[i] = ordered[i].copyWith(sortOrder: i);
    }
    return <String, dynamic>{
      'shopId': shopId.trim(),
      'serviceType': serviceType,
      'enabled': enabled,
      'style': style,
      if (!appearance.isDefault) 'appearance': appearance.toMap(),
      'title': displayTitle,
      'blocks': ordered
          .map((PreArrivalGuideBlock block) => block.toMap())
          .toList(),
      'inheritAccommodation': inheritAccommodation,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    };
  }

  /// Preserve the deployed document contract. The reserved empty-text block is
  /// hidden from customer content and the editor; old clients ignore it visually.
  Map<String, dynamic> toStorageMap({required String updatedBy}) {
    final data = toMap(updatedBy: updatedBy)
      ..remove('style')
      ..remove('appearance');
    final stored = List<Map<String, dynamic>>.from(data['blocks'] as List);
    if (style != PreArrivalGuideStyle.classic || !appearance.isDefault) {
      stored.add({
        'id': presentationBlockId,
        'type': 'text',
        'text': '',
        'sortOrder': stored.length,
        'presentation': {
          'version': 1,
          'style': style,
          'appearance': appearance.toMap(),
        },
      });
    }
    data['blocks'] = stored;
    return data;
  }

  PreArrivalGuideModel copyWith({
    bool? enabled,
    String? style,
    PreArrivalAppearance? appearance,
    String? title,
    List<PreArrivalGuideBlock>? blocks,
    bool? inheritAccommodation,
  }) {
    return PreArrivalGuideModel(
      shopId: shopId,
      serviceType: serviceType,
      enabled: enabled ?? this.enabled,
      style: style == null ? this.style : PreArrivalGuideStyle.parse(style),
      appearance: appearance ?? this.appearance,
      title: title ?? this.title,
      blocks: blocks ?? this.blocks,
      inheritAccommodation: inheritAccommodation ?? this.inheritAccommodation,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
    );
  }
}
