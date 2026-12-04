import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_now/core/routing/kapson_screen_id.dart';
import 'package:kapson_now/features/screens/presentation/kapson_screen_builder.dart';

void main() {
  test('the app ships more than fifty customer screens', () {
    expect(KapsonScreenId.values.length, greaterThanOrEqualTo(50));
    expect(buildKapsonScreen, isNotNull);
  });
}