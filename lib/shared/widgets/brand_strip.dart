import 'package:flutter/material.dart';

import '../../data/store_api.dart';
import '../../theme/kapson_theme.dart';

class BrandHouseStrip extends StatelessWidget {
  const BrandHouseStrip({
    super.key,
    required this.partners,
    required this.houses,
    required this.onPartnerTap,
    required this.onHouseTap,
    required this.onAllPartners,
    required this.onAllHouses,
  });

  final List<HouseBrand> partners;
  final List<HouseBrand> houses;
  final void Function(HouseBrand brand) onPartnerTap;
  final void Function(HouseBrand brand) onHouseTap;
  final VoidCallback onAllPartners;
  final VoidCallback onAllHouses;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: palette.line), color: palette.canvas),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Group(
                title: 'Global partner houses',
                action: 'Shop all partners',
                onAction: onAllPartners,
                brands: partners,
                onBrand: onPartnerTap,
              ),
              const SizedBox(height: 14),
              Divider(color: palette.line, height: 1),
              const SizedBox(height: 14),
              _Group(
                title: 'House of Kapson',
                action: 'Shop house labels',
                onAction: onAllHouses,
                brands: houses,
                onBrand: onHouseTap,
                accent: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.action,
    required this.onAction,
    required this.brands,
    required this.onBrand,
    this.accent = false,
  });

  final String title;
  final String action;
  final VoidCallback onAction;
  final List<HouseBrand> brands;
  final void Function(HouseBrand brand) onBrand;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: brands.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final brand = brands[index];
              return ActionChip(
                label: Text('${brand.name} · ${brand.count}'),
                onPressed: () => onBrand(brand),
                backgroundColor: accent ? palette.studio : palette.stone,
                side: BorderSide(color: palette.line),
              );
            },
          ),
        ),
      ],
    );
  }
}

class BrandTabRow extends StatelessWidget {
  const BrandTabRow({
    super.key,
    required this.brands,
    required this.selectedSlug,
    required this.onSelected,
    this.allLabel = 'All',
  });

  final List<HouseBrand> brands;
  final String? selectedSlug;
  final void Function(String? slug) onSelected;
  final String allLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _TabChip(label: allLabel, selected: selectedSlug == null, onTap: () => onSelected(null), palette: palette),
          for (final brand in brands)
            _TabChip(
              label: brand.name,
              selected: selectedSlug == brand.slug,
              onTap: () => onSelected(brand.slug),
              palette: palette,
            ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({required this.label, required this.selected, required this.onTap, required this.palette});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final KapsonPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: palette.ink,
        labelStyle: TextStyle(color: selected ? palette.onInk : palette.ink, fontSize: 13),
        showCheckmark: false,
      ),
    );
  }
}