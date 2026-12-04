import '../data/store_api.dart';
import 'models/shop_models.dart';

List<HouseBrand> partnerBrands(List<HouseBrand> brands) =>
    brands.where((brand) => brand.ownership == 'ThirdParty').toList(growable: false);

List<HouseBrand> houseBrands(List<HouseBrand> brands) =>
    brands.where((brand) => brand.ownership == 'OwnBrand').toList(growable: false);

List<ShopItem> itemsByOwnership(List<ShopItem> items, String ownership, {String? brandSlug}) {
  return items.where((item) {
    if (item.ownership != ownership) return false;
    if (brandSlug != null && brandSlug.isNotEmpty && item.brandSlug != brandSlug) return false;
    return true;
  }).toList(growable: false);
}

List<ShopItem> itemsByGender(List<ShopItem> items, String gender) =>
    items.where((item) => item.gender == gender || item.gender == 'Unisex').toList(growable: false);

List<ShopItem> itemsByCategory(List<ShopItem> items, String category) =>
    items.where((item) => item.category == category).toList(growable: false);