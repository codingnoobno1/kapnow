import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';
import '../shop_models.dart';

sealed class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

class ProductOpened extends ProductEvent {
  const ProductOpened();
}

class ProductState extends Equatable {
  const ProductState({required this.item, this.busy = false});

  final ShopItem item;
  final bool busy;

  ProductState copyWith({ShopItem? item, bool? busy}) => ProductState(item: item ?? this.item, busy: busy ?? this.busy);

  @override
  List<Object?> get props => [item, busy];
}

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc(this.api, ShopItem item, {this.hubCode}) : super(ProductState(item: item)) {
    on<ProductOpened>(_open);
  }

  final StoreApi api;
  final String? hubCode;

  Future<void> _open(ProductOpened event, Emitter<ProductState> emit) async {
    final hub = hubCode;
    if (!api.remote || hub == null || hub.isEmpty) return;
    emit(state.copyWith(busy: true));
    final quote = await api.hubQuote(hub, state.item.id);
    if (quote == null) {
      emit(state.copyWith(busy: false));
      return;
    }
    emit(ProductState(
      item: state.item.priced(
        price: quote.price,
        mrp: quote.mrp,
        note: '${quote.source} · Hub stock ${quote.qty}. ${state.item.note}',
      ),
    ));
  }
}
