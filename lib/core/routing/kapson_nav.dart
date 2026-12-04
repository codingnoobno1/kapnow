import 'package:flutter/material.dart';

import '../../features/screens/presentation/kapson_screen_builder.dart';
import '../navigation/kapson_route.dart';
import 'kapson_screen_args.dart';
import 'kapson_screen_id.dart';

void openKapsonScreen(BuildContext context, KapsonScreenId screen, {KapsonScreenArgs args = const KapsonScreenArgs()}) {
  Navigator.of(context).push(kapsonSlide(buildKapsonScreen(context, screen, args)));
}

void replaceKapsonScreen(BuildContext context, KapsonScreenId screen, {KapsonScreenArgs args = const KapsonScreenArgs()}) {
  Navigator.of(context).pushReplacement(kapsonSlide(buildKapsonScreen(context, screen, args)));
}