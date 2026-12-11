part of 'daily_care_setting_page.dart';

extension _DailyCareSettingPageAssets on _DailyCareSettingPageState {
  Future<void> _pickPageAsset() async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCarePage,
      selectedId: _pageBackgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    _updateSplitState(() {
      _pageBackgroundSource = DailyCareJournalTheme.pageSourceLibrary;
      _pageBackgroundAssetId = asset.id;
      _backgroundType = DailyCareJournalTheme.typeSystem;
    });
  }

  Future<void> _pickDefaultCardAsset() async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareCard,
      selectedId: _cardDefaultBackgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    _updateSplitState(() {
      _cardDefaultSurfaceMode = DailyCareJournalCardStyle.surfaceLibrary;
      _cardDefaultBackgroundAssetId = asset.id;
      _cardBackgroundType = DailyCareJournalTheme.cardTypeSolid;
    });
  }

  Future<void> _pickCardIconFor(DailyCareJournalCardLayout item) async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareIcon,
      selectedId: item.iconAssetId,
    );
    if (asset == null) {
      return;
    }
    _updateSplitState(() {
      _patchCard(item.copyWith(iconAssetId: asset.id));
    });
  }

  Widget _cardTitleIconEditor(DailyCareJournalCardLayout item) {
    final DailyCareTitleIconResolution resolved =
        DailyCareJournalAppearance.resolveTitleIcon(
          item,
          assetLookup: (String id) =>
              PlatformMediaLibraryScope.lookup(context, id),
        );
    final bool invalid = resolved.status == DailyCareTitleIconStatus.invalid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DailyCareTitleIcon(
              layout: item,
              color: DailyCareInk.dark,
              size: 22,
            ),
            if (!invalid)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  resolved.statusLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ),
          ],
        ),
        if (invalid)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFF4E5),
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  '原選擇的小圖示已不可使用，目前顯示預設圖示',
                  style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () => _pickCardIconFor(item),
              icon: const Icon(Icons.collections_outlined),
              label: Text(
                item.iconAssetId.isEmpty
                    ? '從圖庫選擇'
                    : (invalid ? '重新選擇' : '更換圖示'),
              ),
            ),
            if (item.iconAssetId.isNotEmpty)
              TextButton(
                onPressed: () {
                  _updateSplitState(() {
                    _patchCard(item.copyWith(iconAssetId: ''));
                  });
                },
                child: const Text('使用預設圖示'),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickCardAssetFor(DailyCareJournalCardLayout item) async {
    final PlatformMediaAsset? asset = await showPlatformMediaAssetPicker(
      context: context,
      category: PlatformMediaCategories.dailyCareCard,
      selectedId: item.backgroundAssetId,
    );
    if (asset == null) {
      return;
    }
    _updateSplitState(() {
      _patchCard(
        item.copyWith(
          surfaceMode: DailyCareJournalCardStyle.surfaceLibrary,
          backgroundAssetId: asset.id,
          backgroundSource: DailyCareJournalCardStyle.backgroundFollow,
        ),
      );
    });
  }
}
