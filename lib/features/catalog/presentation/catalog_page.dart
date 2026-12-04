import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/store_api.dart';
import '../../../shared/widgets/department_tiles.dart';
import '../../../shared/widgets/kapson_ui.dart';
import '../../../shared/widgets/product_card.dart';
import '../../../shop/bloc/catalog_bloc.dart';
import '../../../shop/bloc/search_bloc.dart';
import '../../../theme/kapson_theme.dart';
import '../../local/phone_vault_cubit.dart';
import '../../product/presentation/product_page.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({
    super.key,
    this.initialBrand,
    this.initialOwnership,
    this.initialGender,
    this.initialCategory,
    this.initialQuery,
    this.title,
    this.isTabRoot = false,
  });

  final String? initialBrand;
  final String? initialOwnership;
  final String? initialGender;
  final String? initialCategory;
  final String? initialQuery;
  final String? title;
  final bool isTabRoot;

  @override
  Widget build(BuildContext context) {
    final filters = SearchFilters(
      query: initialQuery ?? '',
      brand: initialBrand,
      ownership: initialOwnership,
      gender: initialGender,
      category: initialCategory,
    );
    return BlocProvider(
      create: (context) {
        final seed = context.read<CatalogBloc>().state.items;
        final bloc = SearchBloc(context.read<StoreApi>(), seed: seed, filters: filters);
        if (!filters.isEmpty || seed.isEmpty) bloc.add(SearchFiltersApplied(filters));
        return bloc;
      },
      child: _SearchView(title: title, isTabRoot: isTabRoot, initialQuery: initialQuery ?? ''),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView({required this.title, required this.isTabRoot, required this.initialQuery});

  final String? title;
  final bool isTabRoot;
  final String initialQuery;

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  late final _query = TextEditingController(text: widget.initialQuery);
  final _focus = FocusNode();

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  SearchFilters get _filters => context.read<SearchBloc>().state.filters;

  void _apply(SearchFilters filters) => context.read<SearchBloc>().add(SearchFiltersApplied(filters));

  void _submit(String value) {
    context.read<PhoneVaultCubit>().recordSearch(value);
    _apply(_filters.copyWith(query: value.trim()));
  }

  void _useTerm(String term) {
    _query.text = term;
    _focus.unfocus();
    _submit(term);
  }

  void _clearAll() {
    _query.clear();
    _apply(const SearchFilters());
  }

  Future<void> _openFilters() async {
    final next = await showKapsonSheet<SearchFilters>(context, (_) => _FilterSheet(initial: _filters, shelf: context.read<CatalogBloc>().state));
    if (next != null && mounted) _apply(next.copyWith(query: _query.text.trim()));
  }

  Future<void> _openSort() async {
    final bloc = context.read<SearchBloc>();
    final next = await showKapsonSheet<SearchSort>(context, (_) => _SortSheet(current: bloc.state.sort));
    if (next != null && mounted) bloc.add(SearchSortChanged(next));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final search = context.watch<SearchBloc>().state;
    final shelf = context.watch<CatalogBloc>().state;
    final recent = context.select<PhoneVaultCubit, List<String>>((vault) => vault.state.recentSearches);
    final filters = search.filters;
    final browsing = filters.isEmpty;
    final items = search.sorted;
    final categories = shelf.items.map((item) => item.category).where((c) => c.isNotEmpty).toSet().toList()..sort();

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: !widget.isTabRoot,
            title: Text(widget.title ?? (widget.isTabRoot ? 'Search' : 'Catalog')),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  key: const Key('search-field'),
                  controller: _query,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _submit,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search brands, styles, colours',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _query.clear();
                              _apply(filters.copyWith(query: ''));
                            },
                          ),
                    filled: true,
                    fillColor: palette.studio,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ),
          ),
          if (browsing && recent.isNotEmpty) ...[
            _Heading(title: 'Recent searches', action: 'Clear', onAction: () => context.read<PhoneVaultCubit>().clearSearches()),
            SliverToBoxAdapter(
              child: _ChipRow(children: [for (final term in recent) KapsonChip(label: term, icon: Icons.history, selected: false, onTap: () => _useTerm(term))]),
            ),
          ],
          if (browsing) ...[
            const _Heading(title: 'Shop by department'),
            SliverToBoxAdapter(
              child: DepartmentTiles(onDepartment: ({gender, category}) => _apply(SearchFilters(gender: gender, category: category))),
            ),
            if (categories.isNotEmpty) ...[
              const _Heading(title: 'Categories'),
              SliverToBoxAdapter(
                child: _ChipRow(children: [for (final c in categories) KapsonChip(label: c, selected: false, onTap: () => _apply(SearchFilters(category: c)))]),
              ),
            ],
            if (shelf.brands.isNotEmpty) ...[
              const _Heading(title: 'Brands'),
              SliverToBoxAdapter(
                child: _ChipRow(
                  children: [
                    for (final b in shelf.brands)
                      KapsonChip(label: b.name, selected: false, onTap: () => _apply(SearchFilters(brand: b.slug, ownership: b.ownership))),
                  ],
                ),
              ),
            ],
          ],
          SliverPersistentHeader(
            pinned: true,
            delegate: _ToolbarDelegate(
              color: palette.canvas,
              line: palette.line,
              child: Row(
                children: [
                  _ToolButton(key: const Key('open-filters'), icon: Icons.tune, label: filters.activeCount == 0 ? 'Filter' : 'Filter · ${filters.activeCount}', onTap: _openFilters),
                  const SizedBox(width: 8),
                  Flexible(child: _ToolButton(key: const Key('open-sort'), icon: Icons.swap_vert, label: search.sort.label, onTap: _openSort)),
                  const SizedBox(width: 8),
                  Text('${items.length}', style: text.bodySmall?.copyWith(color: palette.muted, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
          if (!filters.isEmpty)
            SliverToBoxAdapter(
              child: _ChipRow(
                children: [
                  if (filters.query.isNotEmpty) _ActiveChip(label: '"${filters.query}"', onClear: () {
                    _query.clear();
                    _apply(filters.copyWith(query: ''));
                  }),
                  if (filters.gender != null) _ActiveChip(label: filters.gender!, onClear: () => _apply(filters.copyWith(clearGender: true))),
                  if (filters.category != null) _ActiveChip(label: filters.category!, onClear: () => _apply(filters.copyWith(clearCategory: true))),
                  if (filters.ownership != null)
                    _ActiveChip(label: filters.ownership == 'OwnBrand' ? 'House of Kapson' : 'Partner houses', onClear: () => _apply(filters.copyWith(clearOwnership: true))),
                  if (filters.brand != null) _ActiveChip(label: _brandName(shelf, filters.brand!), onClear: () => _apply(filters.copyWith(clearBrand: true))),
                  TextButton(onPressed: _clearAll, child: const Text('Clear all')),
                ],
              ),
            ),
          if (search.busy) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
          if (search.error != null)
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Text(search.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))),
          if (items.isEmpty && !search.busy)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off,
                title: 'No styles match',
                body: 'Try a broader word or remove a filter. Every published kapson.com style is searchable here.',
                action: 'Clear filters',
                onAction: _clearAll,
              ),
            )
          else
            ProductGridSliver(items: items, keyPrefix: 'cat', showHouseLabel: true, onItemTap: (item) => openProduct(context, item, heroTag: 'cat-${item.id}')),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  String _brandName(CatalogState shelf, String slug) {
    for (final brand in shelf.brands) {
      if (brand.slug == slug) return brand.name;
    }
    return slug;
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
              if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ),
        ),
      );
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) => children[index],
        ),
      );
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.label, required this.onClear});

  final String label;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return InputChip(
      label: Text(label),
      onDeleted: onClear,
      onPressed: onClear,
      backgroundColor: palette.studio,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      deleteIconColor: palette.ink,
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(color: context.kapson.line),
          foregroundColor: context.kapson.ink,
          visualDensity: VisualDensity.compact,
        ),
        icon: Icon(icon, size: 18),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

class _ToolbarDelegate extends SliverPersistentHeaderDelegate {
  _ToolbarDelegate({required this.child, required this.color, required this.line});

  final Widget child;
  final Color color;
  final Color line;

  @override
  double get minExtent => 56;

  @override
  double get maxExtent => 56;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => DecoratedBox(
        decoration: BoxDecoration(color: color, border: Border(bottom: BorderSide(color: overlapsContent || shrinkOffset > 0 ? line : Colors.transparent))),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: child),
      );

  @override
  bool shouldRebuild(_ToolbarDelegate oldDelegate) => oldDelegate.child != child || oldDelegate.color != color;
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.shelf});

  final SearchFilters initial;
  final CatalogState shelf;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SearchFilters _draft = widget.initial;

  Widget _group(String title, List<Widget> chips) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: chips),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final categories = widget.shelf.items.map((item) => item.category).where((c) => c.isNotEmpty).toSet().toList()..sort();
    final genders = {'Men', 'Women', 'Kids', ...widget.shelf.items.map((item) => item.gender).where((g) => g.isNotEmpty)}.toList();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(title: 'Filters', trailing: TextButton(onPressed: () => setState(() => _draft = const SearchFilters()), child: const Text('Reset'))),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                _group('Department', [
                  for (final g in genders)
                    KapsonChip(
                      label: g,
                      selected: _draft.gender == g,
                      onTap: () => setState(() => _draft = _draft.gender == g ? _draft.copyWith(clearGender: true) : _draft.copyWith(gender: g)),
                    ),
                ]),
                _group('House', [
                  KapsonChip(
                    label: 'Partner houses',
                    selected: _draft.ownership == 'ThirdParty',
                    onTap: () => setState(() => _draft = _draft.ownership == 'ThirdParty' ? _draft.copyWith(clearOwnership: true) : _draft.copyWith(ownership: 'ThirdParty')),
                  ),
                  KapsonChip(
                    label: 'House of Kapson',
                    selected: _draft.ownership == 'OwnBrand',
                    onTap: () => setState(() => _draft = _draft.ownership == 'OwnBrand' ? _draft.copyWith(clearOwnership: true) : _draft.copyWith(ownership: 'OwnBrand')),
                  ),
                ]),
                if (categories.isNotEmpty)
                  _group('Category', [
                    for (final c in categories)
                      KapsonChip(
                        label: c,
                        selected: _draft.category == c,
                        onTap: () => setState(() => _draft = _draft.category == c ? _draft.copyWith(clearCategory: true) : _draft.copyWith(category: c)),
                      ),
                  ]),
                if (widget.shelf.brands.isNotEmpty)
                  _group('Brand', [
                    for (final b in widget.shelf.brands)
                      KapsonChip(
                        label: b.name,
                        selected: _draft.brand == b.slug,
                        onTap: () => setState(() => _draft = _draft.brand == b.slug ? _draft.copyWith(clearBrand: true) : _draft.copyWith(brand: b.slug)),
                      ),
                  ]),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('apply-filters'),
                onPressed: () => Navigator.of(context).pop(_draft),
                child: Text(_draft.activeCount == 0 ? 'Show all styles' : 'Apply ${_draft.activeCount} filters'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.current});

  final SearchSort current;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHeader(title: 'Sort by'),
        for (final sort in SearchSort.values)
          ListTile(
            key: Key('sort-${sort.name}'),
            title: Text(sort.label, style: TextStyle(fontWeight: sort == current ? FontWeight.w700 : FontWeight.w500)),
            trailing: sort == current ? Icon(Icons.check, color: palette.ink) : null,
            onTap: () => Navigator.of(context).pop(sort),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
