import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../shop_models.dart';

sealed class TrackingEvent extends Equatable {
  const TrackingEvent();

  @override
  List<Object?> get props => [];
}

class TrackingRefreshRequested extends TrackingEvent {
  const TrackingRefreshRequested();
}

class TrackingState extends Equatable {
  const TrackingState({required this.order, required this.stages, required this.now});

  final ShopOrder order;
  final List<TrackingStage> stages;
  final DateTime now;

  TrackingStage get current => stages.firstWhere((stage) => stage.current);

  @override
  List<Object?> get props => [order, stages, now];
}

class TrackingBloc extends Bloc<TrackingEvent, TrackingState> {
  TrackingBloc(ShopOrder order, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(_read(order, clock ?? DateTime.now)) {
    on<TrackingRefreshRequested>((event, emit) => emit(_read(state.order, _clock)));
  }

  final DateTime Function() _clock;

  static TrackingState _read(ShopOrder order, DateTime Function() clock) {
    final now = clock();
    return TrackingState(order: order, now: now, stages: DeliveryTrack.stages(now.difference(order.placedAt)));
  }
}
