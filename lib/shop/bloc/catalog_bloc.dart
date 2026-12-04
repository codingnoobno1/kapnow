import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';
import '../shop_models.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => [];
}

class CatalogRequested extends CatalogEvent {
  const CatalogRequested();
}

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.loading,
    this.items = const [],
    this.stores = const [],
    this.brands = const [],
    this.error,
  });

  final CatalogStatus status;
  final List<ShopItem> items;
  final List<StoreStop> stores;
  final List<HouseBrand> brands;
  final String? error;

  bool get ready => status != CatalogStatus.loading;

  CatalogState copyWith({
    CatalogStatus? status,
    List<ShopItem>? items,
    List<StoreStop>? stores,
    List<HouseBrand>? brands,
    String? error,
    bool clearError = false,
  }) =>
      CatalogState(
        status: status ?? this.status,
        items: items ?? this.items,
        stores: stores ?? this.stores,
        brands: brands ?? this.brands,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [status, items, stores, brands, error];
}

enum CatalogStatus { loading, ready, failure }

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(this.api) : super(const CatalogState()) {
    on<CatalogRequested>(_load);
    add(const CatalogRequested());
  }

  final StoreApi api;

  Future<void> _load(CatalogRequested event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(status: CatalogStatus.loading, clearError: true));
    try {
      final shelf = await api.loadHome();
      emit(CatalogState(status: CatalogStatus.ready, items: shelf.items, stores: shelf.stores, brands: shelf.brands));
    } on StoreException catch (error) {
      emit(state.copyWith(status: CatalogStatus.failure, error: error.message));
    } catch (error) {
      emit(state.copyWith(status: CatalogStatus.failure, error: 'The kapson.com catalog could not be reached. $error'));
    }
  }
}
