import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/store_api.dart';

sealed class SessionEvent extends Equatable {
  const SessionEvent();

  @override
  List<Object?> get props => [];
}

class SessionSignInRequested extends SessionEvent {
  const SessionSignInRequested({required this.identifier, required this.password});

  final String identifier;
  final String password;

  @override
  List<Object?> get props => [identifier, password];
}

class SessionRegisterRequested extends SessionEvent {
  const SessionRegisterRequested({required this.name, required this.email, required this.phone, required this.password});

  final String name;
  final String email;
  final String phone;
  final String password;

  @override
  List<Object?> get props => [name, email, phone, password];
}

class SessionOrdersRefreshed extends SessionEvent {
  const SessionOrdersRefreshed();
}

class SessionPreferredStoreChanged extends SessionEvent {
  const SessionPreferredStoreChanged(this.storeCode);

  final String storeCode;

  @override
  List<Object?> get props => [storeCode];
}

class SessionSignedOut extends SessionEvent {
  const SessionSignedOut();
}

class SessionState extends Equatable {
  const SessionState({this.session, this.orders = const [], this.busy = false, this.message, this.registered = false});

  final CustomerSession? session;
  final List<PlacedOrder> orders;
  final bool busy;
  final String? message;

  /// True right after a successful register, so the form can switch to sign-in.
  final bool registered;

  bool get signedIn => session != null;

  SessionState copyWith({
    CustomerSession? session,
    List<PlacedOrder>? orders,
    bool? busy,
    String? message,
    bool? registered,
    bool clearMessage = false,
  }) =>
      SessionState(
        session: session ?? this.session,
        orders: orders ?? this.orders,
        busy: busy ?? this.busy,
        message: clearMessage ? null : (message ?? this.message),
        registered: registered ?? false,
      );

  @override
  List<Object?> get props => [session, orders, busy, message, registered];
}

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc(this.api) : super(const SessionState()) {
    on<SessionSignInRequested>(_signIn);
    on<SessionRegisterRequested>(_register);
    on<SessionOrdersRefreshed>(_refresh);
    on<SessionPreferredStoreChanged>(_preferred);
    on<SessionSignedOut>(_signOut);
  }

  final StoreApi api;

  Future<void> _signIn(SessionSignInRequested event, Emitter<SessionState> emit) async {
    if (event.identifier.trim().isEmpty || event.password.isEmpty) {
      emit(state.copyWith(message: 'Enter your email and password.'));
      return;
    }
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      final session = await api.signIn(event.identifier, event.password);
      if (session == null) {
        emit(state.copyWith(busy: false, message: 'Sign-in failed.'));
        return;
      }
      final orders = await api.orders();
      emit(state.copyWith(busy: false, session: session, orders: orders, message: 'Signed in as ${session.name}.'));
    } on StoreException catch (error) {
      emit(state.copyWith(busy: false, message: error.message));
    } catch (_) {
      emit(state.copyWith(busy: false, message: 'The store API could not be reached.'));
    }
  }

  Future<void> _register(SessionRegisterRequested event, Emitter<SessionState> emit) async {
    if (event.name.trim().length < 2 || !event.email.contains('@') || event.phone.trim().length < 8 || event.password.length < 8) {
      emit(state.copyWith(message: 'Enter a name, an email, a phone of 8+ digits, and a password of 8+ characters.'));
      return;
    }
    emit(state.copyWith(busy: true, clearMessage: true));
    final error = await api.register(name: event.name, email: event.email, phone: event.phone, password: event.password);
    emit(state.copyWith(busy: false, message: error ?? 'Account created. Sign in to place an order.', registered: error == null));
  }

  Future<void> _refresh(SessionOrdersRefreshed event, Emitter<SessionState> emit) async {
    if (state.session == null) return;
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      emit(state.copyWith(busy: false, orders: await api.orders()));
    } on StoreException catch (error) {
      emit(state.copyWith(busy: false, message: error.message));
    } catch (_) {
      emit(state.copyWith(busy: false, message: 'Orders could not be loaded.'));
    }
  }

  Future<void> _preferred(SessionPreferredStoreChanged event, Emitter<SessionState> emit) async {
    final session = state.session;
    if (session == null) {
      emit(state.copyWith(message: 'Sign in to save a preferred store.'));
      return;
    }
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      final updated = await api.updatePreferredStore(session, event.storeCode);
      emit(state.copyWith(busy: false, session: updated, message: 'Preferred store saved.'));
    } on StoreException catch (error) {
      emit(state.copyWith(busy: false, message: error.message));
    } catch (_) {
      emit(state.copyWith(busy: false, message: 'The preferred store could not be saved.'));
    }
  }

  void _signOut(SessionSignedOut event, Emitter<SessionState> emit) {
    api.signOut();
    emit(const SessionState(message: 'Signed out.'));
  }
}
