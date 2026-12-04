import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../domain/models/shop_models.dart';

class StoreException implements Exception {
  const StoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class HouseBrand extends Equatable {
  const HouseBrand({required this.slug, required this.name, required this.ownership, required this.count});

  final String slug;
  final String name;
  final String ownership;
  final int count;

  @override
  List<Object?> get props => [slug, name, ownership, count];
}

class StoreStop extends Equatable {
  const StoreStop({
    required this.code,
    required this.name,
    required this.city,
    required this.state,
    required this.pincode,
    required this.address,
    required this.hours,
    required this.phone,
    required this.clickAndCollect,
    required this.isHub,
  });

  final String code;
  final String name;
  final String city;
  final String state;
  final String pincode;
  final String address;
  final String hours;
  final String phone;
  final bool clickAndCollect;
  final bool isHub;

  @override
  List<Object?> get props => [code, name, city, state, pincode, address, hours, phone, clickAndCollect, isHub];
}

class HubStop extends Equatable {
  const HubStop({required this.code, required this.name, required this.cutoff, required this.pincode});

  final String code;
  final String name;
  final String cutoff;
  final String pincode;

  @override
  List<Object?> get props => [code, name, cutoff, pincode];
}

class PinCheck extends Equatable {
  const PinCheck({
    required this.pincode,
    required this.serviceable,
    required this.withinCutoff,
    required this.hubs,
    required this.message,
  });

  final String pincode;
  final bool serviceable;
  final bool withinCutoff;
  final List<HubStop> hubs;
  final String message;

  bool get offersNow => serviceable && withinCutoff && hubs.isNotEmpty;
  HubStop? get hub => hubs.isEmpty ? null : hubs.first;

  @override
  List<Object?> get props => [pincode, serviceable, withinCutoff, hubs, message];
}

class HubQuote extends Equatable {
  const HubQuote({required this.sku, required this.price, required this.mrp, required this.qty, required this.source});

  final String sku;
  final int price;
  final int mrp;
  final int qty;
  final String source;

  @override
  List<Object?> get props => [sku, price, mrp, qty, source];
}

class CustomerSession extends Equatable {
  const CustomerSession({required this.id, required this.name, required this.email, required this.phone, this.token, this.preferredStore});

  final String id;
  final String name;
  final String email;
  final String phone;
  final String? token;
  final String? preferredStore;

  @override
  List<Object?> get props => [id, name, email, phone, token, preferredStore];
}

class PlacedOrder extends Equatable {
  const PlacedOrder({
    required this.number,
    required this.fulfillment,
    required this.status,
    required this.total,
    required this.hub,
    required this.pincode,
  });

  final String number;
  final String fulfillment;
  final String status;
  final int total;
  final String hub;
  final String pincode;

  @override
  List<Object?> get props => [number, fulfillment, status, total, hub, pincode];
}

class HomeShelf {
  const HomeShelf({required this.items, required this.stores, required this.brands});

  final List<ShopItem> items;
  final List<StoreStop> stores;
  final List<HouseBrand> brands;
}

abstract class StoreApi {
  bool get remote;

  Future<HomeShelf> loadHome();
  Future<List<ShopItem>> search({String? query, String? brand, String? ownership, String? gender, String? category});
  Future<PinCheck> checkPincode(String pincode);
  Future<HubQuote?> hubQuote(String storeCode, String sku);
  Future<CustomerSession?> signIn(String identifier, String password);
  Future<String?> register({required String name, required String email, required String phone, required String password});
  Future<List<PlacedOrder>> orders();
  Future<PlacedOrder> placeOrder({
    required String fulfillment,
    required String? pickupStoreCode,
    required String pincode,
    required String address,
    required String city,
    required List<BagLine> lines,
  });

  /// `PATCH /api/store/v1/mobile/me` on a real launch.
  Future<CustomerSession?> updatePreferredStore(CustomerSession session, String storeCode);
  void signOut();
}

String apiBase() {
  const fromEnv = String.fromEnvironment('KAPSON_API');
  if (fromEnv.isNotEmpty) return fromEnv;
  if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:7100';
  return 'http://localhost:7100';
}

Color colourFromHex(String? hex) {
  var raw = (hex == null || hex.isEmpty) ? '111111' : hex.replaceAll('#', '');
  if (raw.length == 6) raw = 'FF$raw';
  final value = int.tryParse(raw, radix: 16);
  return Color(value ?? 0xFF111111);
}

ShopItem itemFromCatalog(Map<String, dynamic> json, {String? imageBase}) {
  final sizes = (json['availableSizes'] as String? ?? 'M')
      .split(',')
      .map((size) => size.trim())
      .where((size) => size.isNotEmpty)
      .toList();
  return ShopItem(
    id: json['skuCode'] as String? ?? '',
    brand: json['brandName'] as String? ?? '',
    brandSlug: json['brandSlug'] as String? ?? '',
    name: json['productName'] as String? ?? '',
    price: (json['sellingPrice'] as num? ?? 0).round(),
    mrp: (json['mrp'] as num? ?? 0).round(),
    category: json['category'] as String? ?? '',
    sizes: sizes.isEmpty ? const ['M'] : sizes,
    swatch: colourFromHex(json['colourHex'] as String?),
    note: json['description'] as String? ?? '',
    colourName: json['colourName'] as String? ?? '',
    imageUrl: resolveImage(imageBase, json['imageUrl'] as String?),
    gender: json['gender'] as String? ?? '',
    ownership: json['ownershipType'] as String? ?? '',
    secondaryImageUrl: resolveImage(imageBase, json['secondaryImageUrl'] as String?),
    care: json['fabricCare'] as String? ?? '',
    badge: json['badgeText'] as String? ?? '',
    fit: json['fit'] as String? ?? '',
    isNew: json['isNewArrival'] == true,
  );
}

String resolveImage(String? base, String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  if (base == null || base.isEmpty) return url;
  final path = url.startsWith('/') ? url : '/$url';
  return '${base.replaceAll(RegExp(r'/+$'), '')}$path';
}

PinCheck pinFromJson(Map<String, dynamic> json) {
  final hubs = ((json['hubs'] as List?) ?? const [])
      .whereType<Map>()
      .map((hub) => HubStop(
            code: hub['storeCode'] as String? ?? '',
            name: hub['name'] as String? ?? '',
            cutoff: hub['cutoffTime'] as String? ?? '',
            pincode: hub['pincode'] as String? ?? '',
          ))
      .toList();
  final pin = json['pincode'] as String? ?? '';
  final serviceable = json['serviceable'] == true && hubs.isNotEmpty;
  final within = json['withinCutoff'] == true;
  return PinCheck(
    pincode: pin,
    serviceable: serviceable,
    withinCutoff: within,
    hubs: hubs,
    message: _pinMessage(pin, serviceable, within, hubs),
  );
}

String _pinMessage(String pin, bool serviceable, bool within, List<HubStop> hubs) {
  if (!serviceable || hubs.isEmpty) {
    return '30-minute delivery is not available for $pin. Checkout is Click & Collect.';
  }
  final hub = hubs.first;
  if (!within) {
    return '${hub.name} delivers $pin in 30 minutes until ${hub.cutoff} IST. That window has closed, so checkout is Click & Collect.';
  }
  return 'KAPSONS NOW delivers $pin in 30 minutes from ${hub.name}. Order by ${hub.cutoff} IST.';
}

class MemoryStoreApi implements StoreApi {
  MemoryStoreApi({List<ShopItem>? items, List<StoreStop>? stores})
      : _items = items ?? catalog,
        _stores = stores ?? demoStores;

  final List<ShopItem> _items;
  final List<StoreStop> _stores;
  var _seq = 1000;

  @override
  bool get remote => false;

  @override
  Future<HomeShelf> loadHome() async => HomeShelf(items: _items, stores: _stores, brands: demoBrands);

  @override
  Future<List<ShopItem>> search({String? query, String? brand, String? ownership, String? gender, String? category}) async {
    return _items.where((item) {
      if (brand != null && brand.isNotEmpty && item.brandSlug != brand && item.brand != brand) return false;
      if (ownership != null && ownership.isNotEmpty && item.ownership != ownership) return false;
      if (gender != null && gender.isNotEmpty && item.gender != gender) return false;
      if (category != null && category.isNotEmpty && item.category != category) return false;
      if (query != null && query.trim().isNotEmpty) {
        final term = query.trim().toLowerCase();
        final hay = '${item.brand} ${item.name} ${item.category} ${item.colourName}'.toLowerCase();
        if (!hay.contains(term)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<PinCheck> checkPincode(String pincode) async {
    final digits = pincode.replaceAll(RegExp(r'\D'), '');
    StoreStop? hub;
    for (final store in _stores) {
      if (store.isHub && (store.pincode == digits || _served(store).contains(digits))) {
        hub = store;
        break;
      }
    }
    if (hub == null) {
      return PinCheck(pincode: digits, serviceable: false, withinCutoff: false, hubs: const [], message: _pinMessage(digits, false, false, const []));
    }
    final stop = HubStop(code: hub.code, name: hub.name, cutoff: hub.code == 'STR-DEL-DS1' ? '22:30' : '21:30', pincode: hub.pincode);
    return PinCheck(pincode: digits, serviceable: true, withinCutoff: true, hubs: [stop], message: _pinMessage(digits, true, true, [stop]));
  }

  static Set<String> _served(StoreStop store) => store.code == 'STR-DEL-DS1'
      ? {'110048', '110017', '110019', '110024'}
      : {'160002', '160003', '160020', '160036'};

  @override
  Future<HubQuote?> hubQuote(String storeCode, String sku) async => null;

  @override
  Future<CustomerSession?> signIn(String identifier, String password) async => CustomerSession(
        id: 'preview',
        name: 'Asha Kapoor',
        email: identifier,
        phone: '+919876543210',
        token: 'preview',
      );

  @override
  Future<String?> register({required String name, required String email, required String phone, required String password}) async => null;

  @override
  Future<List<PlacedOrder>> orders() async => const [];

  @override
  Future<PlacedOrder> placeOrder({
    required String fulfillment,
    required String? pickupStoreCode,
    required String pincode,
    required String address,
    required String city,
    required List<BagLine> lines,
  }) async {
    final total = lines.fold<int>(0, (sum, line) => sum + line.lineTotal);
    var hub = 'Kapsons — Elante Mall';
    for (final store in _stores) {
      if (store.code == pickupStoreCode) hub = store.name;
    }
    return PlacedOrder(
      number: 'KN-${_seq++}',
      fulfillment: fulfillment,
      status: fulfillment == 'StorePickup' ? 'Ready for Store Pickup' : 'Confirmed',
      total: total,
      hub: hub,
      pincode: pincode,
    );
  }

  @override
  Future<CustomerSession?> updatePreferredStore(CustomerSession session, String storeCode) async => CustomerSession(
        id: session.id,
        name: session.name,
        email: session.email,
        phone: session.phone,
        token: session.token,
        preferredStore: storeCode,
      );

  @override
  void signOut() {}
}

const demoBrands = [
  HouseBrand(slug: 'tommy-hilfiger', name: 'Tommy Hilfiger', ownership: 'ThirdParty', count: 3),
  HouseBrand(slug: 'calvin-klein', name: 'Calvin Klein', ownership: 'ThirdParty', count: 3),
  HouseBrand(slug: 'puma', name: 'Puma', ownership: 'ThirdParty', count: 3),
  HouseBrand(slug: 'kap-men', name: 'Kap Men', ownership: 'OwnBrand', count: 3),
];

const demoStores = [
  StoreStop(
    code: 'STR-CHD-02',
    name: 'Kapsons — Elante Mall',
    city: 'Chandigarh',
    state: 'Chandigarh',
    pincode: '160002',
    address: 'Nexus Elante Mall',
    hours: '11:00 AM – 10:00 PM',
    phone: '+91 172 400 1700',
    clickAndCollect: true,
    isHub: true,
  ),
  StoreStop(
    code: 'STR-CHD-01',
    name: 'Kapsons Flagship — Sector 17',
    city: 'Chandigarh',
    state: 'Chandigarh',
    pincode: '160017',
    address: 'SCO 45-47, Sector 17E',
    hours: '10:30 AM – 9:30 PM',
    phone: '+91 172 270 4040',
    clickAndCollect: true,
    isHub: false,
  ),
  StoreStop(
    code: 'STR-DEL-DS1',
    name: 'KAPSONS NOW Dark Store — South Delhi',
    city: 'New Delhi',
    state: 'Delhi',
    pincode: '110017',
    address: 'Saket Express Hub',
    hours: '08:00 AM – 11:30 PM',
    phone: '+91 11 4000 3030',
    clickAndCollect: false,
    isHub: true,
  ),
];

class HttpStoreApi implements StoreApi {
  HttpStoreApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = (baseUrl ?? apiBase()).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String baseUrl;
  String? token;

  @override
  bool get remote => true;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  @override
  Future<HomeShelf> loadHome() async {
    final items = await search();
    final storeJson = await _getList('/api/store/v1/stores/nearby');
    final brandJson = await _getList('/api/store/v1/brands');
    final pins = storeJson.map((store) => store['pincode'] as String? ?? '').where((pin) => pin.isNotEmpty).toSet();
    final gates = await Future.wait(pins.map(checkPincode));
    final hubCodes = <String>{
      for (final gate in gates)
        if (gate.serviceable)
          for (final hub in gate.hubs) hub.code,
    };
    final stores = storeJson
        .map((store) => StoreStop(
              code: store['storeCode'] as String? ?? '',
              name: store['name'] as String? ?? '',
              city: store['city'] as String? ?? '',
              state: store['state'] as String? ?? '',
              pincode: store['pincode'] as String? ?? '',
              address: store['address'] as String? ?? '',
              hours: store['openingHours'] as String? ?? '',
              phone: store['phone'] as String? ?? '',
              clickAndCollect: store['clickAndCollectEnabled'] == true,
              isHub: hubCodes.contains(store['storeCode']),
            ))
        .toList();
    final brands = brandJson
        .where((brand) => brand['isDefaultFlagship'] != true)
        .map((brand) => HouseBrand(
              slug: brand['slug'] as String? ?? '',
              name: brand['brandName'] as String? ?? '',
              ownership: brand['ownershipType'] as String? ?? '',
              count: (brand['productCount'] as num? ?? 0).round(),
            ))
        .toList();
    return HomeShelf(items: items, stores: stores, brands: brands);
  }

  @override
  Future<List<ShopItem>> search({String? query, String? brand, String? ownership, String? gender, String? category}) async {
    final params = <String, String>{'sort': 'featured'};
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
    if (brand != null && brand.isNotEmpty) params['brand'] = brand;
    if (ownership != null && ownership.isNotEmpty) params['ownership'] = ownership;
    if (gender != null && gender.isNotEmpty) params['gender'] = gender;
    if (category != null && category.isNotEmpty) params['category'] = category;
    final rows = await _getList('/api/store/v1/catalog', params);
    return rows.map((row) => itemFromCatalog(row, imageBase: baseUrl)).toList();
  }

  @override
  Future<PinCheck> checkPincode(String pincode) async {
    final digits = pincode.replaceAll(RegExp(r'\D'), '');
    final json = await _getObject('/api/store/v1/kapsons-now/serviceability', {'pincode': digits});
    return pinFromJson(json ?? {'pincode': digits, 'serviceable': false, 'withinCutoff': false, 'hubs': []});
  }

  @override
  Future<HubQuote?> hubQuote(String storeCode, String sku) async {
    final price = await _getObject('/api/store/v1/kapsons-now/hubs/${Uri.encodeComponent(storeCode)}/price', {'sku': sku}, true);
    if (price == null) return null;
    return HubQuote(
      sku: price['skuCode'] as String? ?? sku,
      price: (price['sellingPrice'] as num? ?? 0).round(),
      mrp: (price['mrp'] as num? ?? 0).round(),
      qty: (price['availableQty'] as num? ?? 0).round(),
      source: price['priceSource'] as String? ?? 'FinSys MRP',
    );
  }

  @override
  Future<CustomerSession?> signIn(String identifier, String password) async {
    final json = await _post('/api/store/v1/mobile/auth/token', {'identifier': identifier, 'password': password, 'deviceId': 'kapson-now'});
    final profile = json['profile'] as Map<String, dynamic>? ?? {};
    token = json['accessToken'] as String?;
    return CustomerSession(
      id: profile['id'] as String? ?? '',
      name: profile['fullName'] as String? ?? '',
      email: profile['email'] as String? ?? identifier,
      phone: profile['phoneNumber'] as String? ?? '',
      token: token,
      preferredStore: profile['preferredStoreCode'] as String?,
    );
  }

  @override
  Future<String?> register({required String name, required String email, required String phone, required String password}) async {
    try {
      await _post('/api/store/v1/mobile/auth/register', {
        'fullName': name,
        'email': email,
        'phoneNumber': phone,
        'password': password,
        'marketingConsent': false,
      });
      return null;
    } on StoreException catch (error) {
      return error.message;
    }
  }

  @override
  Future<List<PlacedOrder>> orders() async {
    final rows = await _getList('/api/store/v1/mobile/orders');
    return rows.map(_order).toList();
  }

  @override
  Future<PlacedOrder> placeOrder({
    required String fulfillment,
    required String? pickupStoreCode,
    required String pincode,
    required String address,
    required String city,
    required List<BagLine> lines,
  }) async {
    final json = await _post('/api/store/v1/mobile/orders', {
      'fulfillmentType': fulfillment,
      'pickupStoreCode': pickupStoreCode,
      'shippingAddress': address,
      'city': city,
      'pincode': pincode,
      'items': [
        for (final line in lines)
          {
            'skuCode': line.item.id,
            'productName': line.item.name,
            'brandName': line.item.brand,
            'brandSlug': line.item.brandSlug,
            'imageUrl': line.item.imageUrl,
            'colourName': line.item.colourName,
            'selectedSize': line.size,
            'unitPrice': line.item.price,
            'mrp': line.item.mrp,
            'quantity': line.qty,
          },
      ],
    });
    return _order(json);
  }

  @override
  Future<CustomerSession?> updatePreferredStore(CustomerSession session, String storeCode) async {
    final response = await _client.patch(
      _uri('/api/store/v1/mobile/me'),
      headers: {..._headers, 'Content-Type': 'application/json'},
      body: jsonEncode({'preferredStoreCode': storeCode}),
    );
    _throwIfNeeded(response);
    final profile = (jsonDecode(response.body) as Map).cast<String, dynamic>();
    return CustomerSession(
      id: profile['id'] as String? ?? session.id,
      name: profile['fullName'] as String? ?? session.name,
      email: profile['email'] as String? ?? session.email,
      phone: profile['phoneNumber'] as String? ?? session.phone,
      token: token,
      preferredStore: profile['preferredStoreCode'] as String? ?? storeCode,
    );
  }

  @override
  void signOut() => token = null;

  PlacedOrder _order(Map<String, dynamic> json) => PlacedOrder(
        number: json['orderNumber'] as String? ?? '',
        fulfillment: json['fulfillmentType'] as String? ?? '',
        status: json['status'] as String? ?? 'Confirmed',
        total: (json['totalAmount'] as num? ?? 0).round(),
        hub: json['pickupStoreName'] as String? ?? json['pickupStoreCode'] as String? ?? '',
        pincode: '',
      );

  Future<List<Map<String, dynamic>>> _getList(String path, [Map<String, String>? query]) async {
    final response = await _client.get(_uri(path, query), headers: _headers);
    _throwIfNeeded(response);
    final body = jsonDecode(response.body);
    if (body is! List) return const [];
    return body.whereType<Map>().map((row) => row.cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>?> _getObject(String path, [Map<String, String>? query, bool allowMissing = false]) async {
    final response = await _client.get(_uri(path, query), headers: _headers);
    if (allowMissing && response.statusCode == 404) return null;
    _throwIfNeeded(response);
    final body = jsonDecode(response.body);
    return body is Map<String, dynamic> ? body : (body as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final response = await _client.post(
      _uri(path),
      headers: {..._headers, 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    _throwIfNeeded(response);
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> ? decoded : (decoded as Map).cast<String, dynamic>();
  }

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl$path').replace(queryParameters: query);

  void _throwIfNeeded(http.Response response) {
    if (response.statusCode < 400) return;
    throw StoreException(_message(response));
  }

  String _message(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['message'] is String && (body['message'] as String).isNotEmpty) {
        return body['message'] as String;
      }
    } catch (_) {}
    return 'The store API returned ${response.statusCode}.';
  }
}