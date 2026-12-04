import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_now/api/store_api.dart';

void main() {
  test('catalog json keeps the website sku, price, and photograph', () {
    final item = itemFromCatalog({
      'skuCode': 'PM-CRT-WHT-UK8',
      'productName': 'Smash V2 Leather Court Sneaker',
      'brandName': 'Puma',
      'brandSlug': 'puma',
      'sellingPrice': 6999.00,
      'mrp': 8499.00,
      'category': 'Footwear',
      'colourName': 'Optic White',
      'colourHex': '#F4F1EA',
      'availableSizes': 'UK7,UK8,UK9',
      'imageUrl': '_content/Vispl_Kapson.UI/images/products/puma-runner-black.jpg',
      'description': 'Court sneaker',
      'ownershipType': 'ThirdParty',
    }, imageBase: 'http://localhost:7100');

    expect(item.id, 'PM-CRT-WHT-UK8');
    expect(item.price, 6999);
    expect(item.mrp, 8499);
    expect(item.sizes, ['UK7', 'UK8', 'UK9']);
    expect(item.imageUrl, 'http://localhost:7100/_content/Vispl_Kapson.UI/images/products/puma-runner-black.jpg');
  });

  test('an unmatched pincode is not a 30-minute hub', () {
    final pin = pinFromJson({
      'pincode': '160017',
      'serviceable': false,
      'withinCutoff': false,
      'hubs': [],
    });

    expect(pin.offersNow, isFalse);
    expect(pin.message, contains('not available'));
  });

  test('a Delhi pin names the dark store and the cutoff', () {
    final pin = pinFromJson({
      'pincode': '110048',
      'serviceable': true,
      'withinCutoff': true,
      'hubs': [
        {
          'storeCode': 'STR-DEL-DS1',
          'name': 'KAPSONS NOW Dark Store — South Delhi',
          'cutoffTime': '22:30',
          'pincode': '110017',
        },
      ],
    });

    expect(pin.offersNow, isTrue);
    expect(pin.hub?.code, 'STR-DEL-DS1');
    expect(pin.message, contains('22:30'));
  });
}
