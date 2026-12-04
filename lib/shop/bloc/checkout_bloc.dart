import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';
import '../../features/local/phone_vault_cubit.dart';
import '../shop_models.dart';

enum FulfillmentMode { kapsonsNow, clickAndCollect }

extension FulfillmentModeApi on FulfillmentMode {
  String get apiValue => this == FulfillmentMode.kapsonsNow ? 'KapsonsNow' : 'StorePickup';
  String get label => this == FulfillmentMode.kapsonsNow ? '30-minute delivery' : 'Click & Collect';
}

/// Same rule as the store API: 199, and 0 for Click & Collect or a subtotal of 4999 and above.
int estimatedShipping(FulfillmentMode mode, int subtotal) => mode == FulfillmentMode.clickAndCollect || subtotal >= 4999 ? 0 : 199;

sealed class CheckoutEvent extends Equatable {
  const CheckoutEvent();

  @override
  List<Object?> get props => [];
}

class CheckoutStarted extends CheckoutEvent {
  const CheckoutStarted(this.pin);

  final PinCheck? pin;

  @override
  List<Object?> get props => [pin];
}

class CheckoutModeChosen extends CheckoutEvent {
  const CheckoutModeChosen(this.mode);

  final FulfillmentMode mode;

  @override
  List<Object?> get props => [mode];
}

class CheckoutAddressChosen extends CheckoutEvent {
  const CheckoutAddressChosen(this.address);

  final SavedAddress address;

  @override
  List<Object?> get props => [address];
}

class CheckoutPickupChosen extends CheckoutEvent {
  const CheckoutPickupChosen(this.store);

  final StoreStop store;

  @override
  List<Object?> get props => [store];
}

class CheckoutSubmitted extends CheckoutEvent {
  const CheckoutSubmitted({required this.signedIn, required this.pin, required this.lines});

  final bool signedIn;
  final PinCheck? pin;
  final List<BagLine> lines;

  @override
  List<Object?> get props => [signedIn, pin, lines];
}

class CheckoutState extends Equatable {
  const CheckoutState({
    this.mode = FulfillmentMode.clickAndCollect,
    this.address,
    this.pickupStore,
    this.busy = false,
    this.needsAccount = false,
    this.error,
    this.order,
    this.attempt = 0,
  });

  final FulfillmentMode mode;
  final SavedAddress? address;
  final StoreStop? pickupStore;
  final bool busy;
  final bool needsAccount;
  final String? error;
  final ShopOrder? order;

  /// Bumps on every submit so listeners see repeated failures.
  final int attempt;

  bool get destinationReady => mode == FulfillmentMode.kapsonsNow ? address != null : pickupStore != null;

  CheckoutState copyWith({
    FulfillmentMode? mode,
    SavedAddress? address,
    StoreStop? pickupStore,
    bool? busy,
    bool? needsAccount,
    String? error,
    ShopOrder? order,
    int? attempt,
    bool clearError = false,
  }) =>
      CheckoutState(
        mode: mode ?? this.mode,
        address: address ?? this.address,
        pickupStore: pickupStore ?? this.pickupStore,
        busy: busy ?? this.busy,
        needsAccount: needsAccount ?? false,
        error: clearError ? null : (error ?? this.error),
        order: order ?? this.order,
        attempt: attempt ?? this.attempt,
      );

  @override
  List<Object?> get props => [mode, address, pickupStore, busy, needsAccount, error, order, attempt];
}

class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(this.api, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const CheckoutState()) {
    on<CheckoutStarted>((event, emit) => emit(CheckoutState(mode: event.pin?.offersNow == true ? FulfillmentMode.kapsonsNow : FulfillmentMode.clickAndCollect)));
    on<CheckoutModeChosen>((event, emit) => emit(state.copyWith(mode: event.mode, clearError: true)));
    on<CheckoutAddressChosen>((event, emit) => emit(state.copyWith(address: event.address, clearError: true)));
    on<CheckoutPickupChosen>((event, emit) => emit(state.copyWith(pickupStore: event.store, clearError: true)));
    on<CheckoutSubmitted>(_submit);
  }

  final StoreApi api;
  final DateTime Function() _clock;

  Future<void> _submit(CheckoutSubmitted event, Emitter<CheckoutState> emit) async {
    final attempt = state.attempt + 1;
    if (api.remote && !event.signedIn) {
      emit(state.copyWith(needsAccount: true, attempt: attempt, clearError: true));
      return;
    }
    if (event.lines.isEmpty) {
      emit(state.copyWith(error: 'Your shopping bag is empty.', attempt: attempt));
      return;
    }
    final now = state.mode == FulfillmentMode.kapsonsNow;
    if (now && event.pin?.offersNow != true) {
      emit(state.copyWith(error: '30-minute delivery is not open for this pincode. Choose Click & Collect.', attempt: attempt));
      return;
    }
    if (!state.destinationReady) {
      emit(state.copyWith(error: now ? 'Choose a delivery address.' : 'Choose a pickup store.', attempt: attempt));
      return;
    }
    emit(state.copyWith(busy: true, attempt: attempt, clearError: true));
    try {
      final hub = event.pin?.hub;
      final pickup = now ? hub?.code : state.pickupStore!.code;
      final pincode = now ? (event.pin?.pincode ?? '') : state.pickupStore!.pincode;
      final placed = await api.placeOrder(
        fulfillment: state.mode.apiValue,
        pickupStoreCode: pickup,
        pincode: pincode,
        address: now ? state.address!.line1 : '',
        city: now ? state.address!.city : state.pickupStore!.city,
        lines: event.lines,
      );
      final fallbackHub = now ? (hub?.name ?? 'KAPSONS NOW hub') : state.pickupStore!.name;
      emit(state.copyWith(
        busy: false,
        order: ShopOrder(
          number: placed.number,
          placedAt: _clock(),
          lines: event.lines,
          hub: placed.hub.isEmpty ? fallbackHub : placed.hub,
          pincode: pincode,
          fulfillment: placed.fulfillment.isEmpty ? state.mode.apiValue : placed.fulfillment,
        ),
      ));
    } on StoreException catch (error) {
      emit(state.copyWith(busy: false, error: error.message));
    } catch (_) {
      emit(state.copyWith(busy: false, error: 'The store API could not be reached. Your bag is still here.'));
    }
  }
}
