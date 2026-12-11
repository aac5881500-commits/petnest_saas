import 'package:flutter/material.dart';

const exploreInk = Color(0xFF192535);
const exploreOrange = Color(0xFFE66B20);
const exploreLine = Color(0xFFE2E5E9);

/// Compact discovery controls. Their callbacks only change the public list.
class DenseExploreHeader extends StatelessWidget {
  const DenseExploreHeader({
    super.key,
    required this.search,
    required this.categories,
    required this.category,
    required this.cities,
    required this.city,
    required this.sort,
    required this.openOnly,
    required this.grid,
    required this.onSearch,
    required this.onCategory,
    required this.onCity,
    required this.onSort,
    required this.onOpenOnly,
    required this.onGrid,
    required this.onMap,
    required this.onMember,
    required this.onReset,
  });
  final TextEditingController search;
  final List<String> categories, cities;
  final String category, city, sort;
  final bool openOnly, grid;
  final VoidCallback onSearch, onMap, onMember, onReset;
  final ValueChanged<String> onCategory, onCity, onSort;
  final ValueChanged<bool> onOpenOnly, onGrid;

  String _category(String value) => switch (value) {
    '貓咪旅宿' => '貓旅館',
    '狗狗旅宿' => '狗旅館',
    '寵物美容' => '美容',
    '動物醫院' => '醫院',
    '寵物賣場' => '用品',
    _ => value,
  };

  Future<void> _filters(BuildContext context) async {
    var selectedCity = cities.contains(city) ? city : '';
    var selectedCategory = category, selectedSort = sort;
    var selectedOpen = openOnly;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '篩選店家',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedCity,
                  decoration: const InputDecoration(labelText: '縣市'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('全部縣市')),
                    for (final value in cities)
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (v) => update(() => selectedCity = v ?? ''),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: '服務類別'),
                  items: [
                    for (final value in categories)
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (v) => update(() => selectedCategory = v ?? '全部'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedSort,
                  decoration: const InputDecoration(labelText: '排序'),
                  items: const [
                    DropdownMenuItem(value: 'default', child: Text('預設順序')),
                    DropdownMenuItem(value: 'open', child: Text('營業中優先')),
                    DropdownMenuItem(value: 'name', child: Text('店名排序')),
                  ],
                  onChanged: (v) => update(() => selectedSort = v ?? 'default'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('只看營業中'),
                  value: selectedOpen,
                  onChanged: (v) => update(() => selectedOpen = v),
                ),
                FilledButton(
                  onPressed: () {
                    onCity(selectedCity);
                    onCategory(selectedCategory);
                    onSort(selectedSort);
                    onOpenOnly(selectedOpen);
                    Navigator.pop(context);
                  },
                  child: const Text('套用篩選'),
                ),
                TextButton(
                  onPressed: () {
                    onReset();
                    Navigator.pop(context);
                  },
                  child: const Text('清除全部條件'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cityMenu({bool top = false}) => PopupMenuButton<String>(
    tooltip: '選擇縣市',
    initialValue: city,
    onSelected: onCity,
    itemBuilder: (_) => [
      const PopupMenuItem(value: '', child: Text('全部縣市')),
      for (final value in cities)
        PopupMenuItem(value: value, child: Text(value)),
    ],
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: top ? 128 : 108),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (top) ...[
              const Icon(Icons.location_on_outlined, size: 17),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(
                city.isEmpty ? (top ? '全部縣市' : '地區') : city,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: exploreInk),
              ),
            ),
            const Icon(Icons.expand_more, size: 15),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.pets, size: 23, color: exploreOrange),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'PetNest',
                  style: TextStyle(
                    fontSize: 20,
                    color: exploreInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _cityMenu(top: true),
              IconButton(
                tooltip: '我的 PetNest／會員選單',
                onPressed: onMember,
                icon: const Icon(Icons.person_outline, size: 23),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: search,
            onChanged: (_) => onSearch(),
            style: const TextStyle(fontSize: 13, color: exploreInk),
            decoration: InputDecoration(
              hintText: '搜尋店名、地區或服務',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: Color(0xFF747B85),
              ),
              prefixIcon: const Icon(Icons.search, size: 21),
              suffixIcon: IconButton(
                tooltip: '篩選店家',
                onPressed: () => _filters(context),
                icon: const Icon(Icons.tune, size: 20),
              ),
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFFAFBFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFBFC5CD)),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final value in categories)
                InkWell(
                  onTap: () => onCategory(value),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: value == category
                              ? exploreOrange
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      _category(value),
                      style: TextStyle(
                        fontSize: 13,
                        color: value == category ? exploreOrange : exploreInk,
                        fontWeight: value == category
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1, color: exploreLine),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.sizeOf(context).width - 12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _cityMenu(),
                  TextButton(
                    onPressed: () => onOpenOnly(!openOnly),
                    style: TextButton.styleFrom(
                      foregroundColor: openOnly ? exploreOrange : exploreInk,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 44),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          openOnly ? '營業中 ✓' : '營業中',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: '排序',
                    initialValue: sort,
                    onSelected: onSort,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'default', child: Text('預設順序')),
                      PopupMenuItem(value: 'open', child: Text('營業中優先')),
                      PopupMenuItem(value: 'name', child: Text('店名排序')),
                    ],
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Text('排序', style: TextStyle(fontSize: 12)),
                          Icon(Icons.expand_more, size: 15),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '地圖找店',
                    onPressed: onMap,
                    icon: const Icon(Icons.map_outlined, size: 21),
                  ),
                  IconButton(
                    tooltip: grid ? '切換列表' : '切換雙欄',
                    onPressed: () => onGrid(!grid),
                    color: exploreOrange,
                    icon: Icon(
                      grid
                          ? Icons.grid_view_outlined
                          : Icons.format_list_bulleted,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: exploreLine),
      ],
    ),
  );
}

class DenseExploreCard extends StatelessWidget {
  const DenseExploreCard({
    super.key,
    required this.name,
    required this.area,
    required this.services,
    required this.imageUrl,
    required this.isOpen,
    required this.onTap,
    required this.onFavorite,
    this.favorite = false,
    this.logoUrl = '',
    this.list = false,
    this.hours = '',
  });
  final String name, area, services, imageUrl, logoUrl, hours;
  final bool isOpen, list, favorite;
  final VoidCallback onTap, onFavorite;

  Widget _image() {
    final url = imageUrl.trim().isNotEmpty ? imageUrl.trim() : logoUrl.trim();
    return ColoredBox(
      color: const Color(0xFFF2EFE9),
      child: url.isEmpty
          ? const Center(
              child: Icon(
                Icons.storefront_outlined,
                color: Color(0xFF96938D),
                size: 30,
              ),
            )
          : Image.network(
              url,
              fit: imageUrl.trim().isEmpty ? BoxFit.contain : BoxFit.cover,
              cacheWidth: list ? 240 : 600,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.storefront_outlined,
                  color: Color(0xFF96938D),
                  size: 30,
                ),
              ),
            ),
    );
  }

  Widget _favorite() => IconButton(
    tooltip: favorite ? '取消收藏' : '收藏店家',
    onPressed: onFavorite,
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    padding: const EdgeInsets.all(10),
    icon: Icon(
      favorite ? Icons.favorite : Icons.favorite_border,
      size: 21,
      color: favorite ? exploreOrange : (list ? exploreInk : Colors.white),
      shadows: list
          ? null
          : const [Shadow(color: Colors.black54, blurRadius: 4)],
    ),
  );

  Widget _details() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        name,
        maxLines: list ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.25,
          fontWeight: FontWeight.w600,
          color: exploreInk,
        ),
      ),
      const SizedBox(height: 3),
      Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 12,
            color: Color(0xFF69717C),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              area.isEmpty ? '地區未填' : area,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.2,
                color: Color(0xFF69717C),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Row(
        children: [
          Icon(
            Icons.circle,
            size: 5,
            color: isOpen ? const Color(0xFF358349) : const Color(0xFF8B8F94),
          ),
          const SizedBox(width: 3),
          Text(
            isOpen ? '營業中' : '休息中',
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              color: isOpen ? const Color(0xFF358349) : const Color(0xFF777D85),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              services,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                height: 1.2,
                color: Color(0xFF69717C),
              ),
            ),
          ),
        ],
      ),
      if (list && hours.isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(
          hours,
          style: const TextStyle(fontSize: 11, color: Color(0xFF69717C)),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: list
        ? const Border(bottom: BorderSide(color: exploreLine))
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: exploreLine),
          ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: list
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: SizedBox(width: 84, height: 78, child: _image()),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: _details(),
                    ),
                  ),
                  _favorite(),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.75,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _image(),
                      Positioned(right: 0, top: 0, child: _favorite()),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(7, 7, 7, 6),
                  child: _details(),
                ),
              ],
            ),
    ),
  );
}

class DenseExploreNav extends StatelessWidget {
  const DenseExploreNav({
    super.key,
    this.selectedIndex = 0,
    required this.onExplore,
    required this.onMap,
    required this.onFavorites,
    required this.onMember,
  });
  final int selectedIndex;
  final VoidCallback onExplore, onMap, onFavorites, onMember;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: exploreLine)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final item in [
              (Icons.search, '探索', onExplore),
              (Icons.map_outlined, '地圖', onMap),
              (Icons.favorite_border, '收藏', onFavorites),
              (Icons.person_outline, '我的', onMember),
            ])
              Expanded(
                child: InkWell(
                  onTap: item.$3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.$1,
                          size: 22,
                          color:
                              item.$2 ==
                                  const ['探索', '地圖', '收藏', '我的'][selectedIndex]
                              ? exploreOrange
                              : exploreInk,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 10,
                            color:
                                item.$2 ==
                                    const [
                                      '探索',
                                      '地圖',
                                      '收藏',
                                      '我的',
                                    ][selectedIndex]
                                ? exploreOrange
                                : exploreInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
