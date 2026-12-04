import '../../data/store_api.dart';
import '../../domain/models/shop_models.dart';

class KapsonScreenArgs {
  const KapsonScreenArgs({
    this.item,
    this.order,
    this.store,
    this.brandSlug,
    this.brandName,
    this.query,
    this.gender,
    this.category,
    this.ownership,
    this.categoryLabel,
  });

  final ShopItem? item;
  final ShopOrder? order;
  final StoreStop? store;
  final String? brandSlug;
  final String? brandName;
  final String? query;
  final String? gender;
  final String? category;
  final String? ownership;
  final String? categoryLabel;
}