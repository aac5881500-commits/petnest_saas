import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/store_admin_queries.dart';

class StoreCatalogToolbar extends StatelessWidget {
  const StoreCatalogToolbar({
    super.key,
    required this.search,
    required this.category,
    required this.sort,
    required this.filter,
    required this.categories,
    required this.counts,
    required this.onSearch,
    required this.onCategory,
    required this.onSort,
    required this.onFilter,
    required this.onReset,
    required this.shown,
    required this.total,
  });
  final TextEditingController search;
  final String category, sort, filter;
  final Map<String, String> categories;
  final Map<String, int> counts;
  final ValueChanged<String> onSearch, onCategory, onSort, onFilter;
  final VoidCallback onReset;
  final int shown, total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Column(
      children: [
        TextField(
          controller: search,
          onChanged: onSearch,
          decoration: InputDecoration(
            hintText: '搜尋商品、分類或庫存品項',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: const OutlineInputBorder(),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '清除搜尋',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      search.clear();
                      onSearch('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('category:$category'),
                initialValue: category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: '商品分類',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('全部分類')),
                  for (final item in categories.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(item.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) onCategory(value);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('sort:$sort'),
                initialValue: sort,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: '排序',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final item in const {
                    'default': '原始排序',
                    'updated': '最近更新',
                    'name': '商品名稱',
                    'priceLow': '售價低到高',
                    'priceHigh': '售價高到低',
                  }.entries)
                    DropdownMenuItem(
                      value: item.key,
                      child: Text(item.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) onSort(value);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final item in StoreAdminCatalogQuery.filters.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${item.value} ${counts[item.key] ?? 0}'),
                    selected: filter == item.key,
                    onSelected: (_) => onFilter(item.key),
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(child: Text('顯示 $shown / $total 項商品')),
            TextButton(
              onPressed:
                  search.text.isNotEmpty ||
                      category.isNotEmpty ||
                      filter != 'all' ||
                      sort != 'default'
                  ? onReset
                  : null,
              child: const Text('重設條件'),
            ),
          ],
        ),
      ],
    ),
  );
}
