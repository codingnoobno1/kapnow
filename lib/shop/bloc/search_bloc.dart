import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';
import '../shop_models.dart';

enum SearchSort { featured, priceLow, priceHigh, discount, newest }

extension SearchSortLabel on SearchSort {
  String get label => switch (this) {
        SearchSort.featured => 'Featured',
        SearchSort.priceLow => 'Price: low to high',
        SearchSort.priceHigh => 'Price: high to low',
        SearchSort.discount => 'Biggest saving',
        SearchSort.newest => 'New arrivals first',
      };
}

class SearchFilters extends Equatable {
  const SearchFilters({this.query = '', this.brand, this.ownership, this.gender, this.category});

  final String query;
  final String? brand;
  final String? ownership;
  final String? gender;
  final String? category;

  bool get isEmpty => query.trim().isEmpty && brand == null && ownership == null && gender == null && category == null;
  int get activeCount => [brand, ownership, gender, category].where((v) => v != null).length;

  SearchFilters copyWith({
    String? query,
    String? brand,
    String? ownership,
    String? gender,
    String? category,
    bool clearBrand = false,
    bool clearOwnership = false,
    bool clearGender = false,
    bool clearCategory = false,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        brand: clearBrand ? null : (brand ?? this.brand),
        ownership: clearOwnership ? null : (ownership ?? this.ownership),
        gender: clearGender ? null : (gender ?? this.gender),
        category: clearCategory ? null : (category ?? this.category),
      );

  @override
  List<Object?> get props => [query, brand, ownership, gender, category];
}

sealed class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object?> get props => [];
}

class SearchRequested extends SearchEvent {
  const SearchRequested({this.query, this.brand, this.ownership, this.gender, this.category});

  final String? query;
  final String? brand;
  final String? ownership;
  final String? gender;
  final String? category;

  @override
  List<Object?> get props => [query, brand, ownership, gender, category];
}

class SearchFiltersApplied extends SearchEvent {
  const SearchFiltersApplied(this.filters);

  final SearchFilters filters;

  @override
  List<Object?> get props => [filters];
}

class SearchSortChanged extends SearchEvent {
  const SearchSortChanged(this.sort);

  final SearchSort sort;

  @override
  List<Object?> get props => [sort];
}

class SearchState extends Equatable {
  const SearchState({
    this.items = const [],
    this.busy = false,
    this.error,
    this.filters = const SearchFilters(),
    this.sort = SearchSort.featured,
    this.searched = false,
  });

  final List<ShopItem> items;
  final bool busy;
  final String? error;
  final SearchFilters filters;
  final SearchSort sort;
  final bool searched;

  List<ShopItem> get sorted {
    final list = [...items];
    switch (sort) {
      case SearchSort.featured:
        break;
      case SearchSort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case SearchSort.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SearchSort.discount:
        list.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
      case SearchSort.newest:
        list.sort((a, b) => (b.isNew ? 1 : 0).compareTo(a.isNew ? 1 : 0));
    }
    return list;
  }

  SearchState copyWith({
    List<ShopItem>? items,
    bool? busy,
    String? error,
    SearchFilters? filters,
    SearchSort? sort,
    bool? searched,
    bool clearError = false,
  }) =>
      SearchState(
        items: items ?? this.items,
        busy: busy ?? this.busy,
        error: clearError ? null : (error ?? this.error),
        filters: filters ?? this.filters,
        sort: sort ?? this.sort,
        searched: searched ?? this.searched,
      );

  @override
  List<Object?> get props => [items, busy, error, filters, sort, searched];
}

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this.api, {List<ShopItem> seed = const [], SearchFilters filters = const SearchFilters()})
      : super(SearchState(items: seed, filters: filters)) {
    on<SearchRequested>(
      (event, emit) => _run(
        SearchFilters(query: event.query ?? '', brand: event.brand, ownership: event.ownership, gender: event.gender, category: event.category),
        emit,
      ),
    );
    on<SearchFiltersApplied>((event, emit) => _run(event.filters, emit));
    on<SearchSortChanged>((event, emit) => emit(state.copyWith(sort: event.sort)));
  }

  final StoreApi api;

  Future<void> _run(SearchFilters filters, Emitter<SearchState> emit) async {
    emit(state.copyWith(busy: true, filters: filters, clearError: true));
    try {
      final items = await api.search(
        query: filters.query,
        brand: filters.brand,
        ownership: filters.ownership,
        gender: filters.gender,
        category: filters.category,
      );
      emit(state.copyWith(items: items, busy: false, searched: true));
    } on StoreException catch (error) {
      emit(state.copyWith(busy: false, error: error.message, searched: true));
    } catch (_) {
      emit(state.copyWith(busy: false, error: 'The catalog could not be reached.', searched: true));
    }
  }
}
