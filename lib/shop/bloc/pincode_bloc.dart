import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';

sealed class PincodeEvent extends Equatable {
  const PincodeEvent();

  @override
  List<Object?> get props => [];
}

class PincodeSubmitted extends PincodeEvent {
  const PincodeSubmitted(this.pincode);

  final String pincode;

  @override
  List<Object?> get props => [pincode];
}

class PincodeState extends Equatable {
  const PincodeState({this.result, this.error, this.checking = false});

  final PinCheck? result;
  final String? error;
  final bool checking;

  PincodeState copyWith({PinCheck? result, String? error, bool? checking, bool clearError = false}) => PincodeState(
        result: result ?? this.result,
        error: clearError ? null : (error ?? this.error),
        checking: checking ?? this.checking,
      );

  @override
  List<Object?> get props => [result, error, checking];
}

class PincodeBloc extends Bloc<PincodeEvent, PincodeState> {
  PincodeBloc(this.api) : super(const PincodeState()) {
    on<PincodeSubmitted>(_submit);
  }

  final StoreApi api;

  Future<void> _submit(PincodeSubmitted event, Emitter<PincodeState> emit) async {
    emit(state.copyWith(checking: true, clearError: true));
    try {
      emit(PincodeState(result: await api.checkPincode(event.pincode)));
    } on StoreException catch (error) {
      emit(state.copyWith(checking: false, error: error.message));
    } catch (_) {
      emit(state.copyWith(checking: false, error: 'The pincode check could not reach the store API.'));
    }
  }
}
