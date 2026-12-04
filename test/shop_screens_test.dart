import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_now/app.dart';
import 'package:kapson_now/shop/shop_models.dart';
import 'package:kapson_now/shop/shop_pages.dart';
import 'package:kapson_now/theme/kapson_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> phone(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> checkPin(WidgetTester tester, String pin) async {
    await tester.enterText(find.byKey(const Key('pincode')), pin);
    await tap(tester, find.byKey(const Key('pincode-check')));
  }

  Future<void> addCoatAndOpenBag(WidgetTester tester) async {
    await tap(tester, find.byKey(const Key('item-coat')));
    expect(find.text('Add M to bag'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-to-bag')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('review-bag')));
    expect(find.text('Checkout · ₹18,999'), findsOneWidget);
  }

  testWidgets('a hub pincode runs the whole 30-minute checkout on a phone', (tester) async {
    await phone(tester, const KapsonNowApp(showSplash: false));

    expect(find.text('KAPSONS NOW'), findsOneWidget);
    expect(find.text('Wool Overcoat'), findsWidgets);
    expect(tester.takeException(), isNull);

    await checkPin(tester, '160002');
    await addCoatAndOpenBag(tester);

    await tap(tester, find.byKey(const Key('place-order')));
    expect(find.text('How would you like it?'), findsOneWidget);
    await tap(tester, find.byKey(const Key('checkout-continue')));

    await tester.enterText(find.byKey(const Key('address-line')), 'House 12, Sector 5');
    await tester.enterText(find.byKey(const Key('address-city')), 'Chandigarh');
    await tap(tester, find.byKey(const Key('address-save')));
    expect(find.text('Review order'), findsOneWidget);
    expect(find.text('Place order · ₹18,999'), findsOneWidget);

    await tap(tester, find.byKey(const Key('place-order-confirm')));
    expect(find.text('Order confirmed'), findsWidgets);
    expect(find.text('KN-1000'), findsOneWidget);

    await tap(tester, find.byKey(const Key('track-order')));
    expect(find.text('Track order'), findsOneWidget);
    expect(find.text('Journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pincode outside the hubs only offers Click & Collect', (tester) async {
    await phone(tester, const KapsonNowApp(showSplash: false));

    await checkPin(tester, '160017');
    await addCoatAndOpenBag(tester);
    await tap(tester, find.byKey(const Key('place-order')));

    expect(find.text('Not open for 160017 right now.'), findsOneWidget);
    expect(find.text('Choose a pickup store'), findsOneWidget);

    await tap(tester, find.byKey(const Key('checkout-continue')));
    await tap(tester, find.byKey(const Key('pickup-STR-CHD-01')));
    await tap(tester, find.byKey(const Key('pickup-continue')));
    await tap(tester, find.byKey(const Key('place-order-confirm')));

    expect(find.text('Order confirmed'), findsWidgets);
    await tap(tester, find.byKey(const Key('track-order')));
    expect(find.text('Pickup pass'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabs keep their own stacks and the search tab filters and sorts', (tester) async {
    await phone(tester, const KapsonNowApp(showSplash: false));

    await tap(tester, find.byKey(const Key('item-coat')));
    expect(find.text('Add M to bag'), findsOneWidget);

    await tap(tester, find.byKey(const Key('tab-catalog')));
    expect(find.byKey(const Key('search-field')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('search-field')), 'sneaker');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cat-sneaker')), findsOneWidget);
    expect(find.byKey(const Key('cat-coat')), findsNothing);

    await tap(tester, find.byKey(const Key('open-sort')));
    await tap(tester, find.byKey(const Key('sort-priceLow')));
    expect(find.text('Price: low to high'), findsOneWidget);

    await tap(tester, find.byKey(const Key('tab-shop')));
    expect(find.text('Add M to bag'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a store card opens its detail page', (tester) async {
    await phone(tester, const KapsonNowApp(showSplash: false));

    await tap(tester, find.byKey(const Key('tab-stores')));
    await tap(tester, find.byKey(const Key('store-STR-CHD-02')));
    expect(find.byKey(const Key('store-check-pin')), findsOneWidget);
    await tap(tester, find.byKey(const Key('store-check-pin')));
    expect(find.textContaining('30-minute delivery from'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('night palette and a mid-route delivery stay readable', (tester) async {
    await phone(
      tester,
      MaterialApp(
        theme: KapsonTheme.of(KapsonPalette.night),
        home: TrackingPage(
          order: ShopOrder(
            number: 'KN-20',
            placedAt: DateTime(2026, 12, 3, 18, 0),
            lines: [BagLine(item: catalog.first, size: 'M')],
            hub: 'Kapsons — Elante Mall',
            pincode: '160002',
          ),
          clock: () => DateTime(2026, 12, 3, 18, 12),
        ),
      ),
    );

    expect(find.text('Out for delivery'), findsWidgets);
    expect(find.text('Packed'), findsOneWidget);

    await tester.tap(find.text('Packed'));
    await tester.pumpAndSettle();
    expect(find.text('Picking & packing'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stage-next')));
    await tester.pumpAndSettle();
    expect(find.text('Rider on the way'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('first launch shows the welcome, then the shop', (tester) async {
    await phone(tester, const KapsonNowApp());

    expect(find.byKey(const Key('splash')), findsOneWidget);
    expect(find.text('Wool Overcoat'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.text('Door to global fashion'), findsOneWidget);

    await tester.tap(find.byKey(const Key('welcome-skip')));
    await tester.pumpAndSettle();
    expect(find.text('Wool Overcoat'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('delivery steps move with the minutes since the order', () {
    expect(DeliveryTrack.indexFor(const Duration(minutes: 1)), 0);
    expect(DeliveryTrack.indexFor(const Duration(minutes: 10)), 2);
    expect(DeliveryTrack.indexFor(const Duration(minutes: 28)), 4);
  });

  test('the handover code is four stable digits', () {
    expect(handoverCode('KN-1000'), hasLength(4));
    expect(handoverCode('KN-1000'), handoverCode('KN-1000'));
  });
}
