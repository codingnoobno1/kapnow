import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/store_api.dart';

/// Website editorial paths under `_content/Vispl_Kapson.UI/images/...`
abstract final class EditorialAssets {
  static const houseHero = 'editorial/house-kapson.jpg';
  static const deptMen = 'editorial/dept-men.jpg';
  static const deptWomen = 'editorial/dept-women.jpg';
  static const deptKids = 'editorial/dept-kids.jpg';
  static const storeInterior = 'editorial/store-interior.jpg';
  static const footwear = 'products/puma-runner-black.jpg';

  static String url(BuildContext context, String relativePath) {
    final api = context.read<StoreApi>();
    final base = api is HttpStoreApi ? api.baseUrl : '';
    return resolveImage(base.isEmpty ? null : base, '_content/Vispl_Kapson.UI/images/$relativePath');
  }
}