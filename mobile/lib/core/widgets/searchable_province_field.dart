import 'package:flutter/material.dart';

import '../constants/tr_provinces.dart';
import '../theme/app_theme.dart';

/// 81 il arasında Türkçe karakter duyarsız arama ve hızlı seçim sunan
/// yeniden kullanılabilir il seçici (searchable select) bileşeni.
class SearchableProvinceField extends StatelessWidget {
  const SearchableProvinceField({
    super.key,
    required this.value,
    required this.onChanged,
    this.labelText = 'İl Seçin (81 İl)',
    this.includeNationalOption = false,
    this.includeAllFilterOption = false,
    this.prefixIcon = Icons.location_city_outlined,
    this.isDense = false,
    this.customItems,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String labelText;
  final bool includeNationalOption;
  final bool includeAllFilterOption;
  final IconData prefixIcon;
  final bool isDense;
  final List<String>? customItems;

  List<String> get _items {
    if (customItems != null) return customItems!;
    return [
      if (includeAllFilterOption) kAllProvincesFilterOption,
      if (includeNationalOption) kNationalAllProvincesOption,
      ...TR_PROVINCES,
    ];
  }

  Future<void> _openPicker(BuildContext context) async {
    final items = _items;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProvinceSearchSheet(
        title: labelText,
        items: items,
        selectedValue: value,
      ),
    );
    if (selected != null && selected != value) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelText,
          isDense: isDense,
          prefixIcon: Icon(prefixIcon, size: 19),
          suffixIcon: const Icon(Icons.search_rounded, size: 19),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: AppTheme.slateMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProvinceSearchSheet extends StatefulWidget {
  const _ProvinceSearchSheet({
    required this.title,
    required this.items,
    required this.selectedValue,
  });

  final String title;
  final List<String> items;
  final String selectedValue;

  @override
  State<_ProvinceSearchSheet> createState() => _ProvinceSearchSheetState();
}

class _ProvinceSearchSheetState extends State<_ProvinceSearchSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = normalizeTurkishSearch(_query);
    final filtered = normalizedQuery.isEmpty
        ? widget.items
        : widget.items.where((item) {
            final normItem = normalizeTurkishSearch(item);
            if (normItem.contains(normalizedQuery)) return true;
            if (TR_PROVINCES.contains(item)) {
              final meta = getProvinceMeta(item);
              final plateStr = meta.plateCode.toString().padLeft(2, '0');
              if (plateStr == normalizedQuery) return true;
              if (normalizeTurkishSearch(meta.region)
                  .contains(normalizedQuery)) {
                return true;
              }
            }
            return false;
          }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6CDD4),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.public_rounded,
                      color: AppTheme.primaryRed,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                    Text(
                      '${filtered.length} seçenek',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  key: const Key('province_picker_search_field'),
                  controller: _searchCtrl,
                  autofocus: false,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'İl adı, plaka (01-81) veya bölge ara...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Aramanızla eşleşen il bulunamadı.',
                            style: TextStyle(color: AppTheme.slateMuted),
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 16, endIndent: 16),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = item == widget.selectedValue;
                          final isProvince = TR_PROVINCES.contains(item);
                          final meta =
                              isProvince ? getProvinceMeta(item) : null;

                          return ListTile(
                            key: Key('province_option_$item'),
                            selected: isSelected,
                            selectedTileColor: const Color(0xFFFFF5F6),
                            leading: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primaryRed
                                    : AppTheme.backgroundLight,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryRed
                                      : AppTheme.borderLight,
                                ),
                              ),
                              child: Text(
                                meta != null
                                    ? meta.plateCode.toString().padLeft(2, '0')
                                    : 'TR',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.darkNavy,
                                ),
                              ),
                            ),
                            title: Text(
                              item,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppTheme.primaryRed
                                    : AppTheme.darkNavy,
                              ),
                            ),
                            subtitle: meta != null
                                ? Text(
                                    '${meta.region} • Stok: %${meta.fillPercent}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.slateMuted,
                                    ),
                                  )
                                : const Text(
                                    'Tüm Türkiye (81 İl Kapsamı)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.slateMuted,
                                    ),
                                  ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppTheme.primaryRed,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
