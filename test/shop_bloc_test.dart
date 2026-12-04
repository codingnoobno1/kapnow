import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_now/api/store_api.dart';
import 'package:kapson_now/features/local/phone_vault_cubit.dart';
import 'package:kapson_now/shop/bloc/bag_bloc.dart';
import 'package:kapson_now/shop/bloc/catalog_bloc.dart';
import 'package:kapson_now/shop/bloc/checkout_bloc.dart';
import 'package:kapson_now/shop/bloc/pincode_bloc.dart';
import 'package:kapson_now/shop/bloc/search_bloc.dart';
import 'package:kapson_now/shop/bloc/session_bloc.dart';
import 'package:kapson_now/shop/shop_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bag bloc keeps a local order number until the store API answers', () async {
    final bag = BagBloc(clock: () => DateTime(2026, 12, 4, 18));
    addTearDown(bag.close);

    final added = bag.stream.firstWhere((state) => state.count == 1);
    bag.add(BagItemAdded(catalog.first, 'M'));
    await added;

    final doubled = bag.stream.firstWhere((state) => state.count == 2);
    bag.add(BagQuantityChanged(BagLine(item: catalog.first, size: 'M'), 1));
    expect((await doubled).total, 37998);

    final placed = bag.stream.firstWhere((state) => state.order != null);
    bag.add(const BagPreviewPlaced());
    final order = (await placed).order!;
    expect(order.number, 'KN-1000');
    expect(order.hub, 'Kapsons — Elante Mall');
    expect(order.lines, hasLength(1));
    expect(bag.state.lines, isEmpty);
  });

  test('the pincode bloc refuses 30-minute delivery for an unmatched pin', () async {
    final pin = PincodeBloc(MemoryStoreApi());
    addTearDown(pin.close);

    final done = pin.stream.firstWhere((state) => !state.checking && (state.result != null || state.error != null));
    pin.add(const PincodeSubmitted('160017'));
    final state = await done;

    expect(state.result!.offersNow, isFalse);
    expect(state.result!.message, contains('not available'));
  });

  test('the catalog bloc loads styles and stores from the store client', () async {
    final shelf = CatalogBloc(MemoryStoreApi());
    addTearDown(shelf.close);
    final ready = await shelf.stream.firstWhere((state) => state.ready);

    expect(ready.items.map((item) => item.name), contains('Wool Overcoat'));
    expect(ready.stores.length, greaterThan(1));
  });

  test('checkout refuses 30-minute delivery outside a hub pincode', () async {
    final api = MemoryStoreApi();
    final outside = await api.checkPincode('160017');
    final checkout = CheckoutBloc(api);
    addTearDown(checkout.close);

    checkout.add(CheckoutStarted(outside));
    checkout.add(const CheckoutModeChosen(FulfillmentMode.kapsonsNow));
    checkout.add(const CheckoutAddressChosen(SavedAddress(label: 'Home', line1: 'SCO 1', city: 'Chandigarh', pincode: '160017')));
    final refused = checkout.stream.firstWhere((state) => state.attempt == 1);
    checkout.add(CheckoutSubmitted(signedIn: true, pin: outside, lines: [BagLine(item: catalog.first, size: 'M')]));

    final state = await refused;
    expect(state.order, isNull);
    expect(state.error, contains('Click & Collect'));
  });

  test('checkout places Click & Collect at the chosen store', () async {
    final api = MemoryStoreApi();
    final checkout = CheckoutBloc(api);
    addTearDown(checkout.close);

    checkout.add(const CheckoutStarted(null));
    checkout.add(CheckoutPickupChosen(demoStores[1]));
    final placed = checkout.stream.firstWhere((state) => state.order != null);
    checkout.add(CheckoutSubmitted(signedIn: false, pin: null, lines: [BagLine(item: catalog[1], size: 'M')]));

    final order = (await placed).order!;
    expect(order.number, 'KN-1000');
    expect(order.fulfillment, 'StorePickup');
    expect(order.hub, demoStores[1].name);
    expect(estimatedShipping(FulfillmentMode.clickAndCollect, 100), 0);
    expect(estimatedShipping(FulfillmentMode.kapsonsNow, 4998), 199);
    expect(estimatedShipping(FulfillmentMode.kapsonsNow, 4999), 0);
  });

  test('search sorts by price and keeps the filters', () async {
    final search = SearchBloc(MemoryStoreApi());
    addTearDown(search.close);

    final done = search.stream.firstWhere((state) => state.searched && !state.busy);
    search.add(const SearchFiltersApplied(SearchFilters(gender: 'Men')));
    await done;
    search.add(const SearchSortChanged(SearchSort.priceLow));
    final sorted = await search.stream.firstWhere((state) => state.sort == SearchSort.priceLow);

    expect(sorted.filters.gender, 'Men');
    final prices = sorted.sorted.map((item) => item.price).toList();
    expect(prices, [...prices]..sort());
  });

  test('a preferred store needs a session and then saves through the API', () async {
    final session = SessionBloc(MemoryStoreApi());
    addTearDown(session.close);

    final refused = session.stream.firstWhere((state) => state.message != null);
    session.add(const SessionPreferredStoreChanged('STR-CHD-01'));
    expect((await refused).message, contains('Sign in'));

    final signedIn = session.stream.firstWhere((state) => state.signedIn);
    session.add(const SessionSignInRequested(identifier: 'asha@kapson.com', password: 'secret123'));
    await signedIn;

    final saved = session.stream.firstWhere((state) => state.session?.preferredStore == 'STR-CHD-01');
    session.add(const SessionPreferredStoreChanged('STR-CHD-01'));
    expect((await saved).message, 'Preferred store saved.');
  });

  test('the phone vault keeps the wishlist and pincode across launches', () async {
    SharedPreferences.setMockInitialValues({});
    final first = PhoneVaultCubit(load: false);
    await first.load();
    first
      ..toggleWishlist('coat')
      ..rememberPincode('160002')
      ..recordSearch('overcoat')
      ..markOnboardingSeen();
    await Future<void>.delayed(Duration.zero);
    await first.close();

    final second = PhoneVaultCubit(load: false);
    addTearDown(second.close);
    await second.load();
    expect(second.state.saved('coat'), isTrue);
    expect(second.state.lastPincode, '160002');
    expect(second.state.recentSearches, ['overcoat']);
    expect(second.state.seenOnboarding, isTrue);
  });
}
