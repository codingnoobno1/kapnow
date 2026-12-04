import 'package:flutter/material.dart';

import 'data/store_api.dart';
import 'app.dart';

void main() => runApp(KapsonNowApp(store: HttpStoreApi()));
