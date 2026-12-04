import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class ShopItem extends Equatable {
  const ShopItem({
    required this.id,
    required this.brand,
    required this.name,
    required this.price,
    required this.mrp,
    required this.category,
    required this.sizes,
    required this.swatch,
    required this.note,
    this.brandSlug = '',
    this.colourName = '',
    this.imageUrl = '',
    this.gender = '',
    this.ownership = '',
    this.secondaryImageUrl = '',
    this.care = '',
    this.badge = '',
    this.fit = '',
    this.isNew = false,
  });

  final String id;
  final String brand;
  final String name;
  final int price;
  final int mrp;
  final String category;
  final List<String> sizes;
  final Color swatch;
  final String note;
  final String brandSlug;
  final String colourName;
  final String imageUrl;
  final String gender;
  final String ownership;
  final String secondaryImageUrl;
  final String care;
  final String badge;
  final String fit;
  final bool isNew;

  bool get isPartner => ownership == 'ThirdParty';
  bool get isHouseLabel => ownership == 'OwnBrand';
  int get discountPercent => mrp > price && mrp > 0 ? ((mrp - price) * 100 / mrp).round() : 0;
  List<String> get photos => [imageUrl, secondaryImageUrl].where((url) => url.isNotEmpty).toList();

  ShopItem priced({int? price, int? mrp, String? note}) => ShopItem(
        id: id,
        brand: brand,
        name: name,
        price: price ?? this.price,
        mrp: mrp ?? this.mrp,
        category: category,
        sizes: sizes,
        swatch: swatch,
        note: note ?? this.note,
        brandSlug: brandSlug,
        colourName: colourName,
        imageUrl: imageUrl,
        gender: gender,
        ownership: ownership,
        secondaryImageUrl: secondaryImageUrl,
        care: care,
        badge: badge,
        fit: fit,
        isNew: isNew,
      );

  @override
  List<Object?> get props => [id, brand, name, price, mrp, category, sizes, swatch, note, brandSlug, colourName, imageUrl, gender, ownership, secondaryImageUrl, care, badge, fit, isNew];
}

class BagLine extends Equatable {
  const BagLine({required this.item, required this.size, this.qty = 1});

  final ShopItem item;
  final String size;
  final int qty;

  int get lineTotal => item.price * qty;

  BagLine copyWith({int? qty}) => BagLine(item: item, size: size, qty: qty ?? this.qty);

  @override
  List<Object?> get props => [item, size, qty];
}

class ShopOrder extends Equatable {
  const ShopOrder({
    required this.number,
    required this.placedAt,
    required this.lines,
    required this.hub,
    required this.pincode,
    this.fulfillment = 'KapsonsNow',
  });

  final String number;
  final DateTime placedAt;
  final List<BagLine> lines;
  final String hub;
  final String pincode;
  final String fulfillment;

  int get total => lines.fold(0, (sum, line) => sum + line.lineTotal);
  int get pieces => lines.fold(0, (sum, line) => sum + line.qty);

  @override
  List<Object?> get props => [number, placedAt, lines, hub, pincode, fulfillment];
}

class TrackingStage extends Equatable {
  const TrackingStage({required this.title, required this.detail, required this.done, required this.current});

  final String title;
  final String detail;
  final bool done;
  final bool current;

  @override
  List<Object?> get props => [title, detail, done, current];
}

abstract final class DeliveryTrack {
  static const labels = [
    ('Order confirmed', 'The hub has accepted the order.'),
    ('Packed', 'Folded and sealed at the dark store.'),
    ('Out for delivery', 'A rider has left the hub.'),
    ('Nearby', 'A few minutes from the address.'),
    ('Delivered', 'Handed over.'),
  ];

  static int indexFor(Duration age) {
    final minutes = age.inMinutes;
    if (minutes >= 28) return 4;
    if (minutes >= 18) return 3;
    if (minutes >= 10) return 2;
    if (minutes >= 3) return 1;
    return 0;
  }

  static List<TrackingStage> stages(Duration age) {
    final current = indexFor(age);
    return [
      for (var i = 0; i < labels.length; i++)
        TrackingStage(
          title: labels[i].$1,
          detail: labels[i].$2,
          done: i <= current,
          current: i == current,
        ),
    ];
  }
}

const catalog = [
  ShopItem(
    id: 'coat',
    brand: 'Calvin Klein',
    brandSlug: 'calvin-klein',
    name: 'Wool Overcoat',
    price: 18999,
    mrp: 24999,
    category: 'Outerwear',
    gender: 'Men',
    ownership: 'ThirdParty',
    sizes: ['S', 'M', 'L', 'XL'],
    swatch: Color(0xFF1C2430),
    note: 'Belted wool coat. Hub stock at Elante for 30-minute delivery.',
    colourName: 'Midnight Navy',
    care: '80% wool, 20% polyamide. Dry clean only.',
    fit: 'Tailored Fit',
    badge: 'AW26',
  ),
  ShopItem(
    id: 'shirt',
    brand: 'Kap Men',
    brandSlug: 'kap-men',
    name: 'Urban Oxford Shirt',
    price: 4999,
    mrp: 6999,
    category: 'Shirts',
    gender: 'Men',
    ownership: 'OwnBrand',
    sizes: ['S', 'M', 'L'],
    swatch: Color(0xFFF4F1EA),
    note: 'House of Kapson. Packed flat so it arrives ready to wear.',
    colourName: 'Chalk White',
    care: '100% cotton oxford. Machine wash cold.',
    fit: 'Regular Fit',
    isNew: true,
  ),
  ShopItem(
    id: 'denim',
    brand: "Levi's",
    brandSlug: 'levis',
    name: '501 Straight Jean',
    price: 6499,
    mrp: 7999,
    category: 'Denim',
    gender: 'Men',
    ownership: 'ThirdParty',
    sizes: ['30', '32', '34', '36'],
    swatch: Color(0xFF2C3E66),
    note: 'Straight leg. The size you pick is the size the hub picks.',
  ),
  ShopItem(
    id: 'sneaker',
    brand: 'Puma',
    brandSlug: 'puma',
    name: 'Court Sneaker',
    price: 5699,
    mrp: 6499,
    category: 'Footwear',
    gender: 'Unisex',
    ownership: 'ThirdParty',
    sizes: ['7', '8', '9', '10'],
    swatch: Color(0xFF111111),
    note: 'South Delhi hub price. Delivered in the shoe box.',
  ),
];