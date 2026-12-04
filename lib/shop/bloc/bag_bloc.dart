import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../shop_models.dart';

sealed class BagEvent extends Equatable {
  const BagEvent();

  @override
  List<Object?> get props => [];
}

class BagItemAdded extends BagEvent {
  const BagItemAdded(this.item, this.size);

  final ShopItem item;
  final String size;

  @override
  List<Object?> get props => [item, size];
}

class BagQuantityChanged extends BagEvent {
  const BagQuantityChanged(this.line, this.delta);

  final BagLine line;
  final int delta;

  @override
  List<Object?> get props => [line, delta];
}

class BagPreviewPlaced extends BagEvent {
  const BagPreviewPlaced();
}

class BagOrderRecorded extends BagEvent {
  const BagOrderRecorded(this.order);

  final ShopOrder order;

  @override
  List<Object?> get props => [order];
}

class BagState extends Equatable {
  const BagState({this.lines = const [], this.order});

  final List<BagLine> lines;
  final ShopOrder? order;

  int get count => lines.fold(0, (sum, line) => sum + line.qty);
  int get total => lines.fold(0, (sum, line) => sum + line.lineTotal);

  BagState copyWith({List<BagLine>? lines, ShopOrder? order, bool clearOrder = false}) => BagState(
        lines: lines ?? this.lines,
        order: clearOrder ? null : (order ?? this.order),
      );

  @override
  List<Object?> get props => [lines, order];
}

class BagBloc extends Bloc<BagEvent, BagState> {
  BagBloc({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const BagState()) {
    on<BagItemAdded>(_add);
    on<BagQuantityChanged>(_changeQty);
    on<BagPreviewPlaced>(_preview);
    on<BagOrderRecorded>(_record);
  }

  final DateTime Function() _clock;
  var _seq = 1000;

  void _add(BagItemAdded event, Emitter<BagState> emit) {
    final lines = [...state.lines];
    final index = lines.indexWhere((line) => line.item.id == event.item.id && line.size == event.size);
    if (index >= 0) {
      lines[index] = lines[index].copyWith(qty: lines[index].qty + 1);
    } else {
      lines.add(BagLine(item: event.item, size: event.size));
    }
    emit(state.copyWith(lines: lines, clearOrder: true));
  }

  void _changeQty(BagQuantityChanged event, Emitter<BagState> emit) {
    final lines = <BagLine>[];
    for (final current in state.lines) {
      if (current.item.id == event.line.item.id && current.size == event.line.size) {
        final next = current.qty + event.delta;
        if (next > 0) lines.add(current.copyWith(qty: next));
      } else {
        lines.add(current);
      }
    }
    emit(state.copyWith(lines: lines));
  }

  void _preview(BagPreviewPlaced event, Emitter<BagState> emit) {
    if (state.lines.isEmpty) return;
    emit(BagState(order: _order(number: 'KN-${_seq++}')));
  }

  void _record(BagOrderRecorded event, Emitter<BagState> emit) => emit(BagState(order: event.order));

  ShopOrder _order({required String number, String hub = 'Kapsons — Elante Mall', String pincode = '160002'}) => ShopOrder(
        number: number,
        placedAt: _clock(),
        lines: state.lines,
        hub: hub,
        pincode: pincode,
      );
}
