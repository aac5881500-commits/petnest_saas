import 'package:petnest_saas/features/shop/widgets/modern_home/home_diary_heading_scope.dart';
import 'package:petnest_saas/core/models/home_card_image_setting.dart';
import 'package:petnest_saas/core/models/home_about_section_setting.dart';
import 'package:petnest_saas/core/models/home_news_section_setting.dart';
import 'package:petnest_saas/core/models/home_quick_booking_section_setting.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/environment_end_entry.dart';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_environment_section_setting.dart';
import 'package:petnest_saas/core/models/home_information_sections_setting.dart';
import 'package:petnest_saas/core/models/home_room_section_setting.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/review_model.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_layout_canvas.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_section_order.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_section_span.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/faq_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_section_layout_option_card.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/policy_section_settings_panel.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_appearance_tabs.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_entry_card.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_faq_section.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_home_policy_section.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/modern_review_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'FAQ card uses its chapter title once, and retains a distinct card title',
    (tester) async {
      const label = '常見問題';
      for (final layout in [
        HomeFaqLayouts.compact,
        HomeFaqLayouts.diaryDoor,
        HomeFaqLayouts.minimalAccordion,
        HomeFaqLayouts.horizontalCards,
        HomeFaqLayouts.twoColumnCards,
      ]) {
        for (final chapter in [label, '入住前的準備']) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      Text(chapter),
                      HomeDiaryHeadingScope(
                        title: chapter,
                        child: ModernHomeFaqSection(
                          theme: HomeThemeModel.modernDefault,
                          setting: HomeFaqSectionSetting(
                            layout: layout,
                            title: label,
                          ),
                          items: const [
                            HomeFaqItem(
                              id: 'check-in',
                              sortOrder: 0,
                              question: '幾點入住？',
                              answer: '下午兩點。',
                            ),
                          ],
                          phase: HomeInfoSectionPhase.ready,
                          onOpen: () {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          expect(
            find.text(label),
            findsOneWidget,
            reason: '$chapter / $layout',
          );
        }
      }
    },
  );
  testWidgets('簡潔FAQ讀回並能展開答案', (tester) async {
    final setting = HomeFaqSectionSetting.fromMap(
      const HomeFaqSectionSetting(
        layout: HomeFaqLayouts.minimalAccordion,
        headingAccent: false,
        showOnHome: true,
        previewCount: 3,
      ).toMap(),
    );
    expect(setting.layout, HomeFaqLayouts.minimalAccordion);
    expect(setting.headingAccent, false);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ModernHomeFaqSection(
              theme: HomeThemeModel.modernDefault,
              setting: setting,
              items: const [
                HomeFaqItem(
                  id: 'one',
                  sortOrder: 0,
                  question: '需要準備什麼？',
                  answer: '準備熟悉的日常用品。',
                ),
              ],
              phase: HomeInfoSectionPhase.ready,
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('準備熟悉的日常用品。'), findsNothing);
    await tester.tap(find.byKey(const Key('home-faq-item-one')));
    await tester.pump();
    expect(find.text('準備熟悉的日常用品。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('入口圖庫與末端樣式保存、舊資料及未知值相容', () {
    const image = HomeCardImageSetting(
      source: 'platformCard',
      assetId: 'card-123',
    );
    final maps = [
      HomeAboutSectionSetting.fromMap(
        const HomeAboutSectionSetting(
          cardImage: image,
          imageSource: 'galleryFirst',
          summarySource: 'shop',
        ).toMap(),
      ).toMap(),
      HomeNewsSectionSetting.fromMap(
        const HomeNewsSectionSetting(
          cardImage: image,
          multiLineCount: 5,
        ).toMap(),
      ).toMap(),
      HomeQuickBookingSectionSetting.fromMap(
        const HomeQuickBookingSectionSetting(cardImage: image).toMap(),
      ).toMap(),
      HomePolicySectionSetting.fromMap(
        const HomePolicySectionSetting(cardImage: image).toMap(),
      ).toMap(),
      HomeFaqSectionSetting.fromMap(
        const HomeFaqSectionSetting(
          cardImage: image,
          endEntryStyle: 'circle',
        ).toMap(),
      ).toMap(),
      HomeReviewSectionSetting.fromMap(
        const HomeReviewSectionSetting(
          cardImage: image,
          endEntryStyle: 'text',
        ).toMap(),
      ).toMap(),
    ];
    for (final map in maps) {
      expect(map['cardImage'], image.toMap());
    }
    expect(maps[0]['imageSource'], 'galleryFirst');
    expect(maps[0]['summarySource'], 'shop');
    expect(maps[1]['multiLineCount'], 5);
    expect(maps[4]['endEntryStyle'], 'circle');
    expect(maps[5]['endEntryStyle'], 'text');
    expect(HomeAboutSectionSetting.fromMap({}).imageSource, 'legacy');
    expect(HomeAboutSectionSetting.fromMap({}).summarySource, 'legacy');
    expect(
      HomeCardImageSetting.fromMap({
        'source': 'bad',
        'assetId': '../bad',
      }).toMap(),
      const HomeCardImageSetting().toMap(),
    );
    expect(
      HomeFaqSectionSetting.fromMap({'endEntryStyle': 900}).endEntryStyle,
      'minimal',
    );
    expect(HomeReviewSectionSetting.fromMap({}).endEntryStyle, 'minimal');
    expect(
      const HomeFaqSectionSetting(cardImage: image)
          .copyWith(layout: HomeFaqLayouts.preview)
          .copyWith(layout: HomeFaqLayouts.compact)
          .cardImage
          .assetId,
      image.assetId,
    );
  });

  test('關於我們明確圖片來源不回填 Logo，環境相簿排序即時生效', () {
    String photo(List<Object> gallery) =>
        HomeAboutSectionSetting.resolveImageUrl(
          setting: const HomeAboutSectionSetting(
            imageSource: 'galleryFirst',
            imageUrl: 'old',
          ),
          shop: const {'logoUrl': 'logo', 'aboutImageUrl': 'cover'},
          environmentIntro: {'heroImageUrl': 'hero', 'galleryImages': gallery},
        );
    expect(
      photo([
        '',
        {'imageUrl': 'first'},
        'second',
      ]),
      'first',
    );
    expect(
      photo([
        'second',
        {'imageUrl': 'first'},
      ]),
      'second',
    );
    expect(photo([]), '');
    expect(
      HomeAboutSectionSetting.resolveImageUrl(
        setting: const HomeAboutSectionSetting(imageSource: 'aboutCover'),
        shop: const {'logoUrl': 'logo'},
        environmentIntro: const {},
      ),
      '',
    );
  });

  testWidgets('FAQ 與評價四種末端入口位於同一列表，可滑入並保留捲動位置', (tester) async {
    int opens = 0;
    for (final reviews in [false, true]) {
      for (final style in HomeEnvironmentEndEntryStyles.all) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 360,
                  child: reviews
                      ? ModernReviewSection(
                          theme: HomeThemeModel.modernDefault,
                          setting: HomeReviewSectionSetting(
                            endEntryStyle: style,
                          ),
                          reviews: [
                            for (int i = 0; i < 5; i++) _review(id: 'r$i'),
                          ],
                          phase: HomeInfoSectionPhase.ready,
                          onOpen: () => opens++,
                        )
                      : ModernHomeFaqSection(
                          theme: HomeThemeModel.modernDefault,
                          setting: HomeFaqSectionSetting(
                            layout: HomeFaqLayouts.horizontalCards,
                            previewCount: 5,
                            endEntryStyle: style,
                          ),
                          items: [
                            for (int i = 0; i < 5; i++)
                              HomeFaqItem(
                                id: 'q$i',
                                question: '問題$i',
                                answer: '答案',
                                sortOrder: i,
                              ),
                          ],
                          phase: HomeInfoSectionPhase.ready,
                          onOpen: () => opens++,
                        ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final list = find.byType(ListView);
        final scrollable = find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        );
        final state = tester.state<ScrollableState>(scrollable);
        // 換樣式不重設列表位置。
        if (style != HomeEnvironmentEndEntryStyles.minimal) {
          expect(state.position.pixels, greaterThan(0));
        }
        state.position.jumpTo(state.position.maxScrollExtent);
        await tester.pumpAndSettle();
        final end = find.byType(EnvironmentEndEntry);
        expect(end, findsOneWidget);
        expect(
          find.ancestor(of: end, matching: find.byType(ListView)),
          findsOneWidget,
        );
        expect(tester.getBottomRight(end).dx, lessThanOrEqualTo(360));
        await tester.tap(end);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
    expect(opens, 8);
  });

  const HomeRoomSectionSetting rooms = HomeRoomSectionSetting(
    layout: HomeRoomSectionLayouts.simpleEntry,
    simple: HomeRoomSimpleSetting(cardSize: HomeRoomSimpleCardSizes.small),
  );
  const HomeEnvironmentSectionSetting environment =
      HomeEnvironmentSectionSetting();

  HomeSectionSpan span(String id, HomeInformationSectionsSetting info) {
    return homeSectionSpan(
      sectionId: id,
      rooms: rooms,
      environment: environment,
      information: info,
    );
  }

  test('settings round-trip and illegal layouts fall back', () {
    const HomeInformationSectionsSetting original =
        HomeInformationSectionsSetting(
          policy: HomePolicySectionSetting(
            showOnHome: true,
            layout: HomePolicyLayouts.summary,
            title: '須知',
            subtitle: '請先閱讀',
            keepServiceEntry: false,
            summaryItemCount: 2,
          ),
          faq: HomeFaqSectionSetting(
            showOnHome: true,
            layout: HomeFaqLayouts.preview,
            previewCount: 3,
          ),
          reviews: HomeReviewSectionSetting(
            showOnHome: false,
            layout: HomeReviewLayouts.scoreCompact,
            carouselCount: 4,
          ),
        );
    final HomeInformationSectionsSetting loaded =
        HomeInformationSectionsSetting.fromMap(original.toMap());
    expect(loaded.policy.showOnHome, isTrue);
    expect(loaded.policy.layout, HomePolicyLayouts.summary);
    expect(loaded.policy.keepServiceEntry, isFalse);
    expect(loaded.faq.previewCount, 3);
    expect(loaded.reviews.layout, HomeReviewLayouts.scoreCompact);
    expect(loaded.reviews.carouselCount, 4);
    expect(
      loaded
          .copyWith(policy: loaded.policy.copyWith(showOnHome: false))
          .policy
          .showOnHome,
      isFalse,
    );
    expect(
      HomePolicySectionSetting.fromMap(<String, dynamic>{
        'layout': 'poster',
      }).layout,
      HomePolicyLayouts.compact,
    );
    expect(
      HomeFaqSectionSetting.fromMap(<String, dynamic>{'layout': 'grid'}).layout,
      HomeFaqLayouts.compact,
    );
    expect(
      HomeReviewSectionSetting.fromMap(<String, dynamic>{
        'layout': 'marquee',
      }).layout,
      HomeReviewLayouts.carousel,
    );
  });

  test('counts, titles and old data keep the current review carousel', () {
    expect(HomeFaqSectionSetting.migratePreviewCount(1), 2);
    expect(HomeFaqSectionSetting.migratePreviewCount(3), 3);
    expect(HomeFaqSectionSetting.migratePreviewCount(4), 4);
    expect(HomeFaqSectionSetting.migratePreviewCount(9), 5);
    expect(HomeReviewSectionSetting.migrateCarouselCount(1), 2);
    expect(HomeReviewSectionSetting.migrateCarouselCount(5), 5);
    expect(HomeReviewSectionSetting.migrateCarouselCount(8), 5);
    expect(HomePolicySectionSetting.migrateSummaryCount(2), 2);
    expect(HomePolicySectionSetting.migrateSummaryCount(4), 3);
    final HomeInformationSectionsSetting legacy =
        HomeInformationSectionsSetting.fromMap(null);
    expect(legacy.reviews.showOnHome, isTrue);
    expect(legacy.reviews.layout, HomeReviewLayouts.carousel);
    expect(legacy.reviews.keepServiceEntry, isTrue);
    expect(legacy.policy.showOnHome, isFalse);
    expect(legacy.faq.showOnHome, isFalse);
    expect(legacy.policy.keepServiceEntry, isTrue);
    expect(legacy.faq.keepServiceEntry, isTrue);
    expect(
      HomePolicySectionSetting.fromMap(<String, dynamic>{
        'title': '標' * 20,
        'subtitle': '副' * 40,
      }).toMap()['title'],
      '標' * 12,
    );
  });

  test('spans and pairing use the shared half row', () {
    const HomeInformationSectionsSetting compact =
        HomeInformationSectionsSetting(
          policy: HomePolicySectionSetting(layout: HomePolicyLayouts.compact),
          faq: HomeFaqSectionSetting(layout: HomeFaqLayouts.compact),
          reviews: HomeReviewSectionSetting(
            layout: HomeReviewLayouts.scoreCompact,
          ),
        );
    expect(span('policy', compact), HomeSectionSpan.half);
    expect(span('faq', compact), HomeSectionSpan.half);
    expect(span('reviews', compact), HomeSectionSpan.full);
    expect(
      span(
        'policy',
        const HomeInformationSectionsSetting(
          policy: HomePolicySectionSetting(layout: HomePolicyLayouts.summary),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'faq',
        const HomeInformationSectionsSetting(
          faq: HomeFaqSectionSetting(layout: HomeFaqLayouts.preview),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span('reviews', const HomeInformationSectionsSetting()),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'policy',
        const HomeInformationSectionsSetting(
          policy: HomePolicySectionSetting(
            layout: HomePolicyLayouts.serviceSplit,
          ),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'faq',
        const HomeInformationSectionsSetting(
          faq: HomeFaqSectionSetting(layout: HomeFaqLayouts.horizontalCards),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'faq',
        const HomeInformationSectionsSetting(
          faq: HomeFaqSectionSetting(layout: HomeFaqLayouts.twoColumnCards),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'reviews',
        const HomeInformationSectionsSetting(
          reviews: HomeReviewSectionSetting(
            layout: HomeReviewLayouts.scoreOverview,
          ),
        ),
      ),
      HomeSectionSpan.full,
    );
    expect(
      span(
        'reviews',
        const HomeInformationSectionsSetting(
          reviews: HomeReviewSectionSetting(
            layout: HomeReviewLayouts.scoreAndLatest,
          ),
        ),
      ),
      HomeSectionSpan.full,
    );
    final List<HomeSectionRow> rows = packHomeSections(<String>[
      'rooms',
      'policy',
      'faq',
      'reviews',
    ], (String id) => span(id, compact));
    expect(rows.map((HomeSectionRow row) => row.sectionIds), <List<String>>[
      <String>['rooms', 'policy'],
      <String>['faq'],
      <String>['reviews'],
    ]);
  });

  test('old section order gains policy and faq without losing saved order', () {
    const List<String> saved = <String>[
      'rooms',
      'banners',
      'services',
      'reviews',
      'about',
    ];
    final List<String> next = HomeSectionOrder.normalize(saved);
    expect(next.toSet().length, next.length);
    expect(next.toSet(), HomeSectionOrder.defaultOrder.toSet());
    expect(next.indexOf('rooms'), lessThan(next.indexOf('banners')));
    expect(next.indexOf('services'), lessThan(next.indexOf('policy')));
    expect(next.indexOf('policy'), lessThan(next.indexOf('faq')));
    expect(next.indexOf('faq'), lessThan(next.indexOf('reviews')));
    final List<String> hidden = HomeSectionOrder.visible(
      next,
      showAnnouncements: true,
      showPolicy: false,
      showFaq: false,
      showReviews: false,
    );
    expect(hidden.contains('policy'), isFalse);
    expect(hidden.contains('faq'), isFalse);
    expect(hidden.contains('reviews'), isFalse);
    expect(next.contains('policy'), isTrue);
    expect(
      packHomeSections(hidden, (_) => HomeSectionSpan.half).any(
        (HomeSectionRow row) =>
            row.sectionIds.contains('policy') ||
            row.sectionIds.contains('reviews'),
      ),
      isFalse,
    );
  });

  test('empty live sections stay out and preview still shows a sample', () {
    expect(
      resolveHomeInfoPhase(
        showOnHome: true,
        editorPreview: false,
        ready: true,
        failed: false,
        hasContent: false,
      ),
      HomeInfoSectionPhase.hidden,
    );
    expect(
      resolveHomeInfoPhase(
        showOnHome: true,
        editorPreview: true,
        ready: true,
        failed: false,
        hasContent: false,
      ),
      HomeInfoSectionPhase.empty,
    );
    expect(
      resolveHomeInfoPhase(
        showOnHome: true,
        editorPreview: false,
        featureEnabled: false,
        ready: true,
        failed: false,
        hasContent: true,
      ),
      HomeInfoSectionPhase.hidden,
    );
    expect(homeInfoOccupiesSection(HomeInfoSectionPhase.hidden), isFalse);
    expect(readHomePolicySnapshot(null).hasContent, isFalse);
    expect(
      readHomePolicySnapshot(<String, dynamic>{
        'version': 4,
        'enabled': <String, dynamic>{'checkinTime': true, 'facility': false},
        'sections': <String, dynamic>{
          'checkinTime': '上午可入住',
          'facility': '不應出現',
        },
      }).titles,
      <String>['營業時間與環境參觀時間'],
    );
    expect(
      readHomePolicySnapshot(<String, dynamic>{
        'version': 4,
        'enabled': <String, dynamic>{'checkinTime': true},
        'sections': <String, dynamic>{'checkinTime': '上午可入住'},
      }).coverageLabel,
      '住宿適用',
    );
    final List<HomeFaqItem> faqs = homeFaqsFromMaps(<Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'draft',
        'question': '未發布',
        'isPublished': false,
        'sortOrder': 0,
      },
      <String, dynamic>{
        'id': 'b',
        'question': '第二題',
        'isPublished': true,
        'sortOrder': 2,
      },
      <String, dynamic>{
        'id': 'a',
        'question': '第一題',
        'isPublished': true,
        'sortOrder': 1,
      },
    ]);
    expect(faqs.map((HomeFaqItem item) => item.id), <String>['a', 'b']);
    final List<ReviewModel> reviews = sortPublicReviews(<ReviewModel>[
      _review(id: 'old', createdAt: DateTime(2026, 1, 1)),
      _review(id: 'hidden', status: 'hidden', createdAt: DateTime(2026, 3, 1)),
      _review(id: 'new', createdAt: DateTime(2026, 2, 1)),
    ]);
    expect(reviews.map((ReviewModel review) => review.reviewId), <String>[
      'new',
      'old',
    ]);
  });

  test(
    'service shortcuts follow keepServiceEntry and the FAQ feature switch',
    () {
      expect(showPolicyServiceEntry(const HomePolicySectionSetting()), isTrue);
      expect(
        showPolicyServiceEntry(
          const HomePolicySectionSetting(keepServiceEntry: false),
        ),
        isFalse,
      );
      expect(
        showFaqServiceEntry(
          const HomeFaqSectionSetting(),
          featureEnabled: true,
        ),
        isTrue,
      );
      expect(
        showFaqServiceEntry(
          const HomeFaqSectionSetting(),
          featureEnabled: false,
        ),
        isFalse,
      );
      expect(
        showReviewServiceEntry(
          const HomeReviewSectionSetting(keepServiceEntry: false),
        ),
        isFalse,
      );
    },
  );

  test('preview and the live homepage share the same renderers', () {
    final String page = File(
      'lib/features/shop/pages/shop_public_modern_page.dart',
    ).readAsStringSync();
    expect(page.contains('ModernHomePolicySection('), isTrue);
    expect(page.contains('ModernHomeFaqSection('), isTrue);
    expect(page.contains('ModernReviewSection('), isTrue);
    expect(page.contains("collection('reviews')"), isTrue);
    final String reviewWidget = File(
      'lib/features/shop/widgets/modern_home/modern_review_section.dart',
    ).readAsStringSync();
    expect(reviewWidget.contains("collection('reviews')"), isFalse);
    expect(ModernHomeAppearanceTabs.quickBooking, 5);
    expect(ModernHomeAppearanceTabs.policy, 6);
    expect(ModernHomeAppearanceTabs.faq, 7);
    expect(ModernHomeAppearanceTabs.reviews, 8);
    expect(ModernHomeAppearanceTabs.navigation, 9);
    expect(ModernHomeAppearanceTabs.length, 11);
    expect(
      ModernHomeAppearanceTabs.sectionTab('footer'),
      ModernHomeAppearanceTabs.shopInfo,
    );
    expect(
      ModernHomeAppearanceTabs.sectionTab('policy'),
      ModernHomeAppearanceTabs.policy,
    );
    expect(
      ModernHomeAppearanceTabs.sectionTab('faq'),
      ModernHomeAppearanceTabs.faq,
    );
    expect(
      ModernHomeAppearanceTabs.sectionTab('reviews'),
      ModernHomeAppearanceTabs.reviews,
    );
    final themeEntry = File(
      'lib/features/shop/pages/shop_theme_setting_page.dart',
    );
    final String entrySource = themeEntry.readAsStringSync();
    final String theme = [
      entrySource,
      for (final match in RegExp(r"part '([^']+)';").allMatches(entrySource))
        File('${themeEntry.parent.path}/${match.group(1)}').readAsStringSync(),
    ].join('\n');
    expect(theme.contains('資訊與信任'), isFalse);
    expect(theme.contains('_buildInformationPane'), isFalse);
    expect(theme.contains('isScrollable: true'), isTrue);
    expect(theme.contains('tabAlignment: TabAlignment.start'), isTrue);
    expect(theme.contains('TabAlignment.fill'), isFalse);
    expect(theme.contains('_homeSectionOrder'), isTrue);
    final String navigation = File(
      'lib/features/shop/pages/shop_theme_setting_page_helpers_navigation.dart',
    ).readAsStringSync();
    final int tabStart = navigation.indexOf('void _onTabChanged()');
    final int tabEnd = navigation.indexOf('bool get _hasUnsaved', tabStart);
    expect(tabStart, greaterThanOrEqualTo(0));
    expect(tabEnd, greaterThan(tabStart));
    final String tabChanged = navigation.substring(tabStart, tabEnd);
    expect(tabChanged.contains('_homeSectionOrder'), isFalse);
    expect(theme.contains("text: '前台功能'"), isFalse);
    expect(theme.contains('FrontendRoleActionsPanel('), isTrue);
    expect(
      theme.contains('ShopAnnouncementManagePage(shopId: widget.shopId)'),
      isTrue,
    );
    expect(theme.contains('ShopFaqManagePage(shopId: widget.shopId)'), isTrue);
    expect(
      theme.contains("'informationSections': _informationSections.toMap()"),
      isTrue,
    );
  });

  testWidgets('narrow cards keep their height and do not overflow', (
    WidgetTester tester,
  ) async {
    final String longText = '很長的入住說明與評價內容' * 8;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ListView(
              cacheExtent: 5000,
              children: <Widget>[
                ModernHomePolicySection(
                  theme: HomeThemeModel.modernDefault,
                  setting: const HomePolicySectionSetting(
                    showOnHome: true,
                    layout: HomePolicyLayouts.compact,
                    subtitle: '入住前請先閱讀相關規定，這段副標會被省略',
                  ),
                  snapshot: const HomePolicySnapshot(
                    version: 4,
                    coverageLabel: '住宿適用',
                    titles: <String>['營業時間與環境參觀時間'],
                  ),
                  phase: HomeInfoSectionPhase.ready,
                  onOpen: (_) {},
                ),
                ModernHomeFaqSection(
                  theme: HomeThemeModel.modernDefault,
                  setting: const HomeFaqSectionSetting(
                    showOnHome: true,
                    layout: HomeFaqLayouts.preview,
                    previewCount: 2,
                  ),
                  items: <HomeFaqItem>[
                    HomeFaqItem(
                      id: '1',
                      question: longText,
                      answer: longText,
                      sortOrder: 1,
                    ),
                  ],
                  phase: HomeInfoSectionPhase.ready,
                  onOpen: () {},
                ),
                ModernReviewSection(
                  theme: HomeThemeModel.modernDefault,
                  setting: const HomeReviewSectionSetting(
                    layout: HomeReviewLayouts.carousel,
                    carouselCount: 2,
                  ),
                  reviews: <ReviewModel>[
                    _review(id: 'a', content: longText),
                    _review(id: 'b', content: longText),
                  ],
                  phase: HomeInfoSectionPhase.ready,
                  onOpen: () {},
                ),
                ModernHomePolicySection(
                  theme: HomeThemeModel.modernDefault,
                  setting: const HomePolicySectionSetting(
                    showOnHome: true,
                    layout: HomePolicyLayouts.summary,
                  ),
                  snapshot: const HomePolicySnapshot(),
                  phase: HomeInfoSectionPhase.empty,
                  onOpen: (_) {},
                ),
                ModernReviewSection(
                  theme: HomeThemeModel.modernDefault,
                  setting: const HomeReviewSectionSetting(
                    layout: HomeReviewLayouts.featured,
                  ),
                  reviews: const <ReviewModel>[],
                  phase: HomeInfoSectionPhase.empty,
                  onOpen: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('home-policy-card')).first).height,
      closeTo(kModernHomeSmallCardHeight, 0.5),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('預覽示意：尚無已發布條款'), findsOneWidget);
    expect(find.text('示意：入住時間'), findsNothing);
    expect(find.text('預覽示意：尚未有公開評價'), findsOneWidget);
    expect(find.text('示意評價：環境乾淨，照顧很細心。'), findsNothing);
    expect(tester.getSize(find.text('預覽示意：尚未有公開評價')).height, greaterThan(12));
  });

  testWidgets('FAQ lock and the hidden-entry reminder are visible', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int opens = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FaqSectionSettingsPanel(
            setting: const HomeInformationSectionsSetting(),
            theme: HomeThemeModel.modernDefault,
            locked: true,
            onChanged: (_) {},
            onOpenFeatures: () => opens++,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(kHomeFaqLockedMessage), findsOneWidget);
    expect(find.text('前往前台功能'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-faq-open-features')));
    await tester.pump();
    expect(opens, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PolicySectionSettingsPanel(
            setting: const HomeInformationSectionsSetting(
              policy: HomePolicySectionSetting(
                showOnHome: false,
                keepServiceEntry: false,
              ),
            ),
            theme: HomeThemeModel.modernDefault,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(kHomeInfoHiddenEntryMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('new layouts and fields keep older saved values', () {
    final HomePolicySectionSetting policy =
        HomePolicySectionSetting.fromMap(<String, dynamic>{
          'showOnHome': true,
          'layout': HomePolicyLayouts.serviceSplit,
          'title': '入住須知',
          'subtitle': '請先看',
          'keepServiceEntry': false,
          'summaryItemCount': 2,
        });
    expect(policy.layout, HomePolicyLayouts.serviceSplit);
    expect(policy.showOnHome, isTrue);
    expect(policy.keepServiceEntry, isFalse);
    expect(policy.summaryItemCount, 2);
    expect(policy.showVersion, isTrue);
    expect(policy.showCoverage, isTrue);
    expect(policy.toMap()['layout'], HomePolicyLayouts.serviceSplit);

    final HomeFaqSectionSetting faq = HomeFaqSectionSetting.fromMap(
      <String, dynamic>{
        'layout': HomeFaqLayouts.horizontalCards,
        'previewCount': 4,
        'showOnHome': true,
      },
    );
    expect(faq.layout, HomeFaqLayouts.horizontalCards);
    expect(faq.previewCount, 4);
    expect(faq.showAnswerPreview, isFalse);
    expect(faq.showQuestionCount, isTrue);
    expect(faq.showViewAll, isTrue);
    expect(faq.leadingStyle, HomeFaqLeadingStyles.icon);
    expect(
      HomeFaqSectionSetting.fromMap(<String, dynamic>{
        'layout': HomeFaqLayouts.twoColumnCards,
        'leadingStyle': HomeFaqLeadingStyles.number,
        'showAnswerPreview': true,
      }).copyWith(previewCount: 5).previewCount,
      5,
    );

    final HomeReviewSectionSetting reviews =
        HomeReviewSectionSetting.fromMap(<String, dynamic>{
          'layout': HomeReviewLayouts.scoreOverview,
          'carouselCount': 3,
          'showOnHome': false,
        });
    expect(reviews.layout, HomeReviewLayouts.scoreOverview);
    expect(reviews.showOnHome, isFalse);
    expect(reviews.carouselCount, 3);
    expect(reviews.showCustomerName, isTrue);
    expect(reviews.showImages, isFalse);
    expect(
      HomeReviewSectionSetting.fromMap(<String, dynamic>{
        'layout': HomeReviewLayouts.scoreAndLatest,
      }).layout,
      HomeReviewLayouts.scoreAndLatest,
    );
    expect(HomeReviewLayouts.badge(HomeReviewLayouts.scoreAndLatest), '獨立整排');
    expect(const HomeReviewSectionSetting().layout, HomeReviewLayouts.carousel);
  });

  testWidgets('layout cards stay wide on desktop and full width on a phone', (
    WidgetTester tester,
  ) async {
    Future<void> pump(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: width,
                child: HomeSectionLayoutPicker(
                  theme: HomeThemeModel.modernDefault,
                  selectedId: HomePolicyLayouts.compact,
                  onSelected: (_) {},
                  choices: <HomeSectionLayoutChoice>[
                    for (final String layout in HomePolicyLayouts.all)
                      HomeSectionLayoutChoice(
                        id: layout,
                        title: HomePolicyLayouts.label(layout),
                        description: HomePolicyLayouts.description(layout),
                        badge: HomePolicyLayouts.badge(layout),
                        preview: const SizedBox(height: 24),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pump(860);
    final double desktopWidth = tester
        .getSize(find.byKey(const Key('info-layout-compact')))
        .width;
    expect(desktopWidth, greaterThan(300));
    expect(tester.takeException(), isNull);

    await pump(360);
    final double phoneWidth = tester
        .getSize(find.byKey(const Key('info-layout-serviceSplit')))
        .width;
    expect(phoneWidth, greaterThan(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching focus reveals the room title above the cards', (
    tester,
  ) async {
    const order = ['banners', 'rooms', 'announcements', 'about'];
    Widget canvas(String focus) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 390,
          height: 480,
          child: HomeLayoutCanvas(
            background: Colors.white,
            sectionIds: order,
            sectionOrder: order,
            spanOf: (_) => HomeSectionSpan.full,
            pinFooter: false,
            shopInfo: null,
            bottomInset: 0,
            selectedSectionId: 'announcements',
            onSelectSection: null,
            onSectionOrderChanged: null,
            focusSectionId: focus,
            focusSectionToken: 0,
            buildSection: (id) => SizedBox(
              height: id == 'header' ? 55 : 320,
              child: Align(
                alignment: Alignment.topLeft,
                child: Text(id == 'rooms' ? '逛逛商城' : id),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(canvas('announcements'));
    await tester.pumpAndSettle();
    expect(find.text('逛逛商城').hitTestable(), findsNothing);

    await tester.pumpWidget(canvas('rooms'));
    await tester.pumpAndSettle();
    final buttonY = tester.getCenter(find.text('逛逛商城')).dy;
    expect(buttonY, inInclusiveRange(55.0, 110.0));
  });

  testWidgets('dragging policy updates order without a framework assertion', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });
    try {
      final _InfoDragHost host = _InfoDragHost();
      await tester.pumpWidget(host);
      await tester.pump();
      final _InfoDragHostState state = tester.state<_InfoDragHostState>(
        find.byType(_InfoDragHost),
      );
      expect(find.byTooltip('拖曳整個入住須知區塊'), findsOneWidget);
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('home-section-drag-policy'))),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(milliseconds: 20));
      final Rect rooms = tester.getRect(
        find.byKey(const ValueKey<String>('home-section-rooms')),
      );
      await gesture.moveTo(Offset(rooms.left + 12, rooms.top - 28));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(state.selected, 'policy');
      expect(state.order.first, 'policy');
      expect(state.order.toSet().length, state.order.length);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

ReviewModel _review({
  required String id,
  String content = '住得很安心',
  String status = 'visible',
  DateTime? createdAt,
}) {
  final Timestamp? time = createdAt == null
      ? null
      : Timestamp.fromDate(createdAt);
  return ReviewModel(
    reviewId: id,
    shopId: 'shop',
    bookingId: 'booking',
    userId: 'user',
    customerName: '小明',
    petNames: const <String>[],
    roomTypeName: '標準房',
    startDate: null,
    endDate: null,
    nights: 1,
    rating: 5,
    environmentRating: 5,
    serviceRating: 5,
    priceRating: 5,
    content: content,
    imageUrls: const <String>[],
    reply: '',
    replyAt: null,
    replyBy: '',
    status: status,
    createdAt: time,
    updatedAt: time,
  );
}

class _InfoDragHost extends StatefulWidget {
  const _InfoDragHost();

  @override
  State<_InfoDragHost> createState() => _InfoDragHostState();
}

class _InfoDragHostState extends State<_InfoDragHost> {
  List<String> order = <String>['rooms', 'policy'];
  String? selected;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 420,
          height: 640,
          child: HomeLayoutCanvas(
            background: Colors.white,
            sectionIds: order,
            sectionOrder: order,
            spanOf: (_) => HomeSectionSpan.half,
            pinFooter: false,
            shopInfo: null,
            bottomInset: 12,
            selectedSectionId: selected,
            onSelectSection: (String sectionId) {
              setState(() => selected = sectionId);
            },
            onSectionOrderChanged: (List<String> next) {
              setState(() => order = next);
            },
            focusSectionId: null,
            focusSectionToken: 0,
            buildSection: (String sectionId) {
              return ModernHomeEntryCard(
                cardKey: Key('card-$sectionId'),
                theme: HomeThemeModel.modernDefault,
                title: sectionId,
                subtitle: '副標',
                showSubtitle: true,
                cardSize: 'small',
                surface: 'filled',
                icon: Icons.pets_outlined,
                onTap: () {},
              );
            },
          ),
        ),
      ),
    );
  }
}
