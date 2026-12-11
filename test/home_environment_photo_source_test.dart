import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:petnest_saas/core/models/about_builtin_photos.dart';
import 'package:petnest_saas/core/models/environment_layout_settings.dart';
import 'package:petnest_saas/core/models/home_diary_setting.dart';
import 'package:petnest_saas/core/models/home_storybook_setting.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/home_diary_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petnest_saas/core/models/home_theme_model.dart';
import 'package:petnest_saas/core/models/home_about_section_setting.dart';
import 'package:petnest_saas/features/shop/widgets/environment/environment_photo.dart';
import 'package:petnest_saas/features/shop/widgets/modern_home/editorial_section_widgets.dart';

class _BundleWithoutManifest extends CachingAssetBundle {
  final requests = <String>[];

  @override
  Future<ByteData> load(String key) {
    requests.add(key);
    if (key.startsWith('AssetManifest.')) {
      throw FlutterError('Unable to load asset: "$key"');
    }
    return rootBundle.load(key);
  }
}

void main() {
  testWidgets('about builtin cover is preserved from settings to homepage', (
    tester,
  ) async {
    final url = HomeAboutSectionSetting.resolveImageUrl(
      setting: const HomeAboutSectionSetting(imageSource: 'aboutCover'),
      shop: const {
        'homeAppearance': {
          'aboutPage': {
            'cover': {'source': 'builtin', 'assetId': 'daylight-cover'},
          },
        },
      },
      environmentIntro: const {},
    );
    expect(url, 'builtin-about:daylight-cover');
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(width: 200, height: 150, child: sectionPhoto(url)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      isA<AssetBundleImageProvider>(),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('homepage feature photos render environment template assets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EnvironmentHighlightCards(
            items: const [
              {'title': '窗邊貓窩', 'imageUrl': 'builtin-env:warm-room'},
              {'title': '垂直貓跳台', 'imageUrl': 'builtin-env:warm-climb'},
            ],
            theme: HomeThemeModel.modernDefault,
            onOpen: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EnvironmentPhoto), findsNWidgets(2));
    expect(find.byType(Image), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('about gallery photo resolves and renders same template source', (
    tester,
  ) async {
    final url = HomeAboutSectionSetting.resolveImageUrl(
      setting: const HomeAboutSectionSetting(imageSource: 'galleryFirst'),
      shop: const {},
      environmentIntro: const {
        'galleryImages': [
          {'imageUrl': 'builtin-env:warm-about'},
        ],
      },
    );
    expect(url, 'builtin-env:warm-about');
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(width: 200, height: 150, child: sectionPhoto(url)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      isA<AssetBundleImageProvider>(),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('diary photos, tape and flowers render without an asset manifest', (
    tester,
  ) async {
    final bundle = _BundleWithoutManifest();
    const diary = HomeDiarySetting(enabled: true);
    final theme = HomeThemeModel.modernDefault.copyWith(
      storybook: const HomeStorybookSetting(diary: diary),
    );
    Widget page(Widget body) => MaterialApp(
      home: DefaultAssetBundle(
        bundle: bundle,
        child: Scaffold(body: body),
      ),
    );

    // Finish the real PNG decodes before pumping frames in the fake test clock.
    await tester.pumpWidget(page(const SizedBox.shrink()));
    final context = tester.element(find.byType(Scaffold));
    const assets = [
      AboutBuiltinPhotos.atlas,
      EnvironmentBuiltinPhotos.warmAsset,
      HomeStorybookSetting.trimAsset,
      HomeDiarySetting.tapeAsset,
      HomeDiarySetting.paperAsset,
    ];
    await tester.runAsync(() async {
      for (final asset in assets) {
        await precacheImage(ExactAssetImage(asset), context);
      }
    });
    expect(bundle.requests, containsAll(assets));

    await tester.pumpWidget(
      page(
        SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: 110,
                child: sectionPhoto('builtin-about:daylight-cover'),
              ),
              HomeDiaryChapter(
                sectionId: 'facilities',
                setting: diary,
                theme: theme,
                child: HomeDiaryEnvironmentRows(
                  items: const [
                    {'title': '窗邊貓窩', 'imageUrl': 'builtin-env:warm-room'},
                  ],
                  theme: theme,
                  onOpen: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      bundle.requests.where((key) => key.startsWith('AssetManifest.')),
      isEmpty,
    );
    final rendered = tester.widgetList<RawImage>(find.byType(RawImage));
    expect(
      rendered,
      hasLength(4),
    ); // About photo, environment photo, flower trim and tape.
    for (final image in rendered) {
      expect(image.image, isNotNull);
      expect(image.image!.width, greaterThan(1));
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('uploaded photos keep their original HTTPS source', (
    tester,
  ) async {
    const url = 'https://example.com/shop/upload.jpg';
    await tester.pumpWidget(MaterialApp(home: sectionPhoto(url)));
    expect(tester.widget<Image>(find.byType(Image)).image, isA<NetworkImage>());
    expect(
      (tester.widget<Image>(find.byType(Image)).image as NetworkImage).url,
      url,
    );
    await tester.pumpAndSettle();
  });
}
