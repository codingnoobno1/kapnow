import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/routing/kapson_screen_args.dart';
import '../../../data/store_api.dart';
import '../../../domain/models/shop_models.dart';
import '../../../shop/bloc/bag_bloc.dart';
import '../../../shop/bloc/catalog_bloc.dart';

ShopItem kapsonItem(BuildContext context, KapsonScreenArgs args) =>
    args.item ?? (context.read<CatalogBloc>().state.items.isNotEmpty ? context.read<CatalogBloc>().state.items.first : catalog.first);

ShopOrder? kapsonOrder(BuildContext context, KapsonScreenArgs args) => args.order ?? context.read<BagBloc>().state.order;

StoreStop? kapsonStore(BuildContext context, KapsonScreenArgs args) =>
    args.store ?? (context.read<CatalogBloc>().state.stores.isNotEmpty ? context.read<CatalogBloc>().state.stores.first : null);