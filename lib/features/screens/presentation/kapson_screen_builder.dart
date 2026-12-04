import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/routing/kapson_screen_args.dart';
import '../../../core/routing/kapson_screen_id.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/kapson_article_screen.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../account/presentation/account_page.dart';
import '../../account/presentation/orders_page.dart';
import '../../account/presentation/saved_addresses_page.dart';
import '../../bag/presentation/bag_page.dart';
import '../../catalog/presentation/catalog_page.dart';
import '../../checkout/presentation/checkout_flow.dart';
import '../../onboarding/welcome_page.dart';
import '../../product/presentation/product_gallery_page.dart';
import '../../product/presentation/product_page.dart';
import '../../shop/presentation/shop_page.dart';
import '../../stores/presentation/store_detail_page.dart';
import '../../stores/presentation/stores_page.dart';
import '../../tracking/presentation/delivery_stage_page.dart';
import '../../tracking/presentation/pickup_pass_page.dart';
import '../../tracking/presentation/tracking_page.dart';
import 'discovery_catalog_screen.dart';
import 'kapson_flow_screens.dart';
import 'kapson_screen_context.dart';
import 'screen_registry_page.dart';

Widget buildKapsonScreen(BuildContext context, KapsonScreenId screen, KapsonScreenArgs args) {
  Widget stage(DeliveryStep step) => DeliveryStagePage(order: kapsonOrder(context, args) ?? _fallbackOrder(context), step: step, now: DateTime.now());
  return switch (screen) {
    KapsonScreenId.welcomeCarousel => const WelcomePage(),
    KapsonScreenId.locationPermission => locationPermissionScreen(context),
    KapsonScreenId.pincodeEntry => pincodeEntryScreen(context),
    KapsonScreenId.pincodeThirtyMinute => pincodeStatusScreen(context, expectNow: true),
    KapsonScreenId.pincodeClickCollect => pincodeStatusScreen(context, expectNow: false),
    KapsonScreenId.shopHome => const ShopPage(),
    KapsonScreenId.departmentMen => const CatalogPage(initialGender: 'Men', title: 'Menswear'),
    KapsonScreenId.departmentWomen => const CatalogPage(initialGender: 'Women', title: 'Womenswear'),
    KapsonScreenId.departmentKids => const CatalogPage(initialGender: 'Kids', title: 'Kids'),
    KapsonScreenId.departmentFootwear => const CatalogPage(initialCategory: 'Footwear', title: 'Footwear'),
    KapsonScreenId.partnerHouses => const CatalogPage(initialOwnership: 'ThirdParty', title: 'Partner houses'),
    KapsonScreenId.houseLabels => const CatalogPage(initialOwnership: 'OwnBrand', title: 'House of Kapson'),
    KapsonScreenId.brandStorefront => brandStorefrontScreen(context, args),
    KapsonScreenId.newArrivals => DiscoveryCatalogScreen.fromShelf(context, title: 'New arrivals', pick: (items) => [...items.where((i) => i.isNew), ...items.where((i) => !i.isNew)]),
    KapsonScreenId.featuredEdit => DiscoveryCatalogScreen.fromShelf(context, title: 'Featured edit', kicker: 'Editorial', pick: featured),
    KapsonScreenId.offersUnderMrp => DiscoveryCatalogScreen.fromShelf(context, title: 'Offers', kicker: 'Under MRP', pick: discounted),
    KapsonScreenId.editorialLookbook => DiscoveryCatalogScreen.fromShelf(context, title: 'Lookbook', kicker: 'AW26', pick: featured),
    KapsonScreenId.searchHome => const CatalogPage(title: 'Search'),
    KapsonScreenId.searchResults => CatalogPage(
        initialBrand: args.brandSlug,
        initialOwnership: args.ownership,
        initialGender: args.gender,
        initialCategory: args.category,
        initialQuery: args.query,
        title: 'Results',
      ),
    KapsonScreenId.filterSheet => const CatalogPage(title: 'Filter styles'),
    KapsonScreenId.sortSheet => const CatalogPage(title: 'Sort styles'),
    KapsonScreenId.searchEmpty => searchEmptyScreen(context),
    KapsonScreenId.categoryBrowse => categoryBrowseScreen(context),
    KapsonScreenId.categoryStyles => categoryStylesScreen(context, args),
    KapsonScreenId.catalogBrowse => const CatalogPage(),
    KapsonScreenId.productDetail => ProductPage(item: kapsonItem(context, args)),
    KapsonScreenId.imageGallery => ProductGalleryPage(item: kapsonItem(context, args)),
    KapsonScreenId.sizePickerSheet => sizePickerScreen(context, args),
    KapsonScreenId.sizeGuide => sizeGuideScreen(context),
    KapsonScreenId.fabricCare => fabricCareScreen(context, args),
    KapsonScreenId.hubPriceStock => hubPriceScreen(context, args),
    KapsonScreenId.storeAvailability => storeAvailabilityScreen(context),
    KapsonScreenId.moreFromBrand => moreFromBrandScreen(context, args),
    KapsonScreenId.shoppingBag => const BagPage(),
    KapsonScreenId.bagEmpty => bagEmptyScreen(context),
    KapsonScreenId.fulfillmentChoice => checkoutStep(context, const DeliveryModePage()),
    KapsonScreenId.deliveryAddress => checkoutStep(context, const AddressPage()),
    KapsonScreenId.pickupStorePicker => checkoutStep(context, const PickupStorePage()),
    KapsonScreenId.orderReview => checkoutStep(context, const ReviewPage()),
    KapsonScreenId.orderPlacing => orderPlacingScreen(context),
    KapsonScreenId.orderConfirmed => kapsonOrder(context, args) == null
        ? const KapsonArticleScreen(title: 'Order confirmed', body: 'Place an order from the bag to see its confirmation.')
        : OrderConfirmedPage(order: kapsonOrder(context, args)!),
    KapsonScreenId.orderFailed => const OrderFailedPage(message: 'The store did not accept the order.'),
    KapsonScreenId.ordersList => const OrdersPage(),
    KapsonScreenId.orderDetail => orderDetailScreen(context, args),
    KapsonScreenId.deliveryTracking => TrackingPage(order: kapsonOrder(context, args) ?? _fallbackOrder(context)),
    KapsonScreenId.pickupPass => PickupPassPage(order: kapsonOrder(context, args) ?? _fallbackOrder(context)),
    KapsonScreenId.orderHelp => orderHelpScreen(context),
    KapsonScreenId.storesList => const StoresPage(),
    KapsonScreenId.storeDetail => kapsonStore(context, args) == null
        ? const KapsonArticleScreen(title: 'Store', body: 'No store selected.')
        : StoreDetailPage(store: kapsonStore(context, args)!),
    KapsonScreenId.hubCoverage => hubCoverageScreen(context),
    KapsonScreenId.storeMap => storeMapScreen(context),
    KapsonScreenId.preferredStore => const StoresPage(pickPreferred: true),
    KapsonScreenId.accountHub => const AccountPage(),
    KapsonScreenId.profile => const AccountPage(),
    KapsonScreenId.savedAddresses => const SavedAddressesPage(),
    KapsonScreenId.wishlist => wishlistScreen(context),
    KapsonScreenId.recentlyViewed => recentlyViewedScreen(context),
    KapsonScreenId.notificationSettings => notificationSettingsScreen(context),
    KapsonScreenId.appearance => appearanceScreen(context),
    KapsonScreenId.aboutKapson => aboutKapsonScreen(context),
    KapsonScreenId.helpLegal => helpLegalScreen(context),
    KapsonScreenId.deliverySlot => deliverySlotScreen(context),
    KapsonScreenId.hubAssignment => stage(DeliveryStep.hubAssignment),
    KapsonScreenId.pickingPacking => stage(DeliveryStep.picking),
    KapsonScreenId.riderAssigned => stage(DeliveryStep.rider),
    KapsonScreenId.riderLiveMap => stage(DeliveryStep.liveMap),
    KapsonScreenId.deliveryHandover => stage(DeliveryStep.handover),
    KapsonScreenId.deliveryReceipt => stage(DeliveryStep.receipt),
    KapsonScreenId.rateDelivery => stage(DeliveryStep.rate),
    KapsonScreenId.missedDelivery => stage(DeliveryStep.missed),
    KapsonScreenId.screenRegistry => const ScreenRegistryPage(),
  };
}

ShopOrder _fallbackOrder(BuildContext context) {
  final bag = context.read<BagBloc>().state;
  if (bag.order != null) return bag.order!;
  final lines = bag.lines;
  return ShopOrder(
    number: 'KN-preview',
    placedAt: DateTime.now(),
    lines: lines.isEmpty ? [BagLine(item: catalog.first, size: 'M')] : lines,
    hub: 'Kapsons — Elante Mall',
    pincode: '160002',
  );
}
