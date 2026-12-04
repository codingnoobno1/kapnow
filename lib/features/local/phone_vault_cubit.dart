import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/shop_models.dart';

class SavedAddress extends Equatable {
  const SavedAddress({required this.label, required this.line1, required this.city, required this.pincode});

  final String label;
  final String line1;
  final String city;
  final String pincode;

  String get summary => '$line1, $city $pincode';

  Map<String, String> toJson() => {'label': label, 'line1': line1, 'city': city, 'pincode': pincode};

  factory SavedAddress.fromJson(Map<String, dynamic> json) => SavedAddress(
        label: json['label'] as String? ?? 'Home',
        line1: json['line1'] as String? ?? '',
        city: json['city'] as String? ?? '',
        pincode: json['pincode'] as String? ?? '',
      );

  @override
  List<Object?> get props => [label, line1, city, pincode];
}

class NotificationPrefs extends Equatable {
  const NotificationPrefs({this.orderUpdates = true, this.offers = false, this.deliveryEta = true});

  final bool orderUpdates;
  final bool offers;
  final bool deliveryEta;

  NotificationPrefs copyWith({bool? orderUpdates, bool? offers, bool? deliveryEta}) => NotificationPrefs(
        orderUpdates: orderUpdates ?? this.orderUpdates,
        offers: offers ?? this.offers,
        deliveryEta: deliveryEta ?? this.deliveryEta,
      );

  @override
  List<Object?> get props => [orderUpdates, offers, deliveryEta];
}

class PhoneVaultState extends Equatable {
  const PhoneVaultState({
    this.wishlistSkus = const {},
    this.recentSkus = const [],
    this.recentSearches = const [],
    this.addresses = const [],
    this.notifications = const NotificationPrefs(),
    this.seenOnboarding = false,
    this.lastPincode,
    this.loaded = false,
  });

  final Set<String> wishlistSkus;
  final List<String> recentSkus;
  final List<String> recentSearches;
  final List<SavedAddress> addresses;
  final NotificationPrefs notifications;
  final bool seenOnboarding;
  final String? lastPincode;
  final bool loaded;

  bool saved(String sku) => wishlistSkus.contains(sku);

  PhoneVaultState copyWith({
    Set<String>? wishlistSkus,
    List<String>? recentSkus,
    List<String>? recentSearches,
    List<SavedAddress>? addresses,
    NotificationPrefs? notifications,
    bool? seenOnboarding,
    String? lastPincode,
    bool? loaded,
  }) =>
      PhoneVaultState(
        wishlistSkus: wishlistSkus ?? this.wishlistSkus,
        recentSkus: recentSkus ?? this.recentSkus,
        recentSearches: recentSearches ?? this.recentSearches,
        addresses: addresses ?? this.addresses,
        notifications: notifications ?? this.notifications,
        seenOnboarding: seenOnboarding ?? this.seenOnboarding,
        lastPincode: lastPincode ?? this.lastPincode,
        loaded: loaded ?? this.loaded,
      );

  @override
  List<Object?> get props => [wishlistSkus, recentSkus, recentSearches, addresses, notifications, seenOnboarding, lastPincode, loaded];
}

/// Wishlist, recents, addresses, and preferences stay on the phone.
/// The customer store API has no routes for them.
class PhoneVaultCubit extends Cubit<PhoneVaultState> {
  PhoneVaultCubit({bool load = true}) : super(const PhoneVaultState()) {
    if (load) this.load();
  }

  static const _key = 'kapson_now.vault.v1';
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_key);
      if (raw == null) {
        emit(state.copyWith(loaded: true));
        return;
      }
      final json = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final notify = (json['notifications'] as Map?)?.cast<String, dynamic>() ?? const {};
      emit(PhoneVaultState(
        wishlistSkus: ((json['wishlist'] as List?) ?? const []).whereType<String>().toSet(),
        recentSkus: ((json['recent'] as List?) ?? const []).whereType<String>().toList(),
        recentSearches: ((json['searches'] as List?) ?? const []).whereType<String>().toList(),
        addresses: ((json['addresses'] as List?) ?? const []).whereType<Map>().map((a) => SavedAddress.fromJson(a.cast<String, dynamic>())).toList(),
        notifications: NotificationPrefs(
          orderUpdates: notify['orderUpdates'] as bool? ?? true,
          offers: notify['offers'] as bool? ?? false,
          deliveryEta: notify['deliveryEta'] as bool? ?? true,
        ),
        seenOnboarding: json['seenOnboarding'] == true,
        lastPincode: json['lastPincode'] as String?,
        loaded: true,
      ));
    } catch (_) {
      emit(state.copyWith(loaded: true));
    }
  }

  @override
  void emit(PhoneVaultState state) {
    super.emit(state);
    _save(state);
  }

  void _save(PhoneVaultState state) {
    final prefs = _prefs;
    if (prefs == null || !state.loaded) return;
    prefs
        .setString(
          _key,
          jsonEncode({
            'wishlist': state.wishlistSkus.toList(),
            'recent': state.recentSkus,
            'searches': state.recentSearches,
            'addresses': state.addresses.map((a) => a.toJson()).toList(),
            'notifications': {
              'orderUpdates': state.notifications.orderUpdates,
              'offers': state.notifications.offers,
              'deliveryEta': state.notifications.deliveryEta,
            },
            'seenOnboarding': state.seenOnboarding,
            'lastPincode': state.lastPincode,
          }),
        )
        .ignore();
  }

  void markOnboardingSeen() => emit(state.copyWith(seenOnboarding: true));

  void rememberPincode(String pincode) {
    if (pincode.isEmpty || pincode == state.lastPincode) return;
    emit(state.copyWith(lastPincode: pincode));
  }

  void toggleWishlist(String sku) {
    final next = {...state.wishlistSkus};
    if (!next.remove(sku)) next.add(sku);
    emit(state.copyWith(wishlistSkus: next));
  }

  void recordView(String sku) {
    if (state.recentSkus.isNotEmpty && state.recentSkus.first == sku) return;
    emit(state.copyWith(recentSkus: [sku, ...state.recentSkus.where((id) => id != sku)].take(24).toList()));
  }

  void recordSearch(String query) {
    final term = query.trim();
    if (term.isEmpty) return;
    emit(state.copyWith(recentSearches: [term, ...state.recentSearches.where((q) => q.toLowerCase() != term.toLowerCase())].take(8).toList()));
  }

  void clearSearches() => emit(state.copyWith(recentSearches: const []));

  void addAddress(SavedAddress address) => emit(state.copyWith(addresses: [...state.addresses, address]));

  void removeAddress(int index) {
    if (index < 0 || index >= state.addresses.length) return;
    emit(state.copyWith(addresses: [...state.addresses]..removeAt(index)));
  }

  void updateNotifications(NotificationPrefs prefs) => emit(state.copyWith(notifications: prefs));

  List<ShopItem> resolveItems(List<ShopItem> catalog, Iterable<String> skus) {
    final map = {for (final item in catalog) item.id: item};
    return [for (final sku in skus) if (map[sku] != null) map[sku]!];
  }
}
