import 'package:flutter/material.dart';

import '../../domain/models/shop_models.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.item, this.large = false, this.url, this.fit = BoxFit.cover});

  final ShopItem item;
  final bool large;

  /// Overrides the primary photograph, e.g. the second gallery frame.
  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final source = url ?? item.imageUrl;
    if (source.isNotEmpty) {
      return Image.network(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _SwatchMark(item: item, large: large),
      );
    }
    return _SwatchMark(item: item, large: large);
  }
}

class SwatchMark extends StatelessWidget {
  const SwatchMark({super.key, required this.item, this.large = false});

  final ShopItem item;
  final bool large;

  @override
  Widget build(BuildContext context) => _SwatchMark(item: item, large: large);
}

class _SwatchMark extends StatelessWidget {
  const _SwatchMark({required this.item, required this.large});

  final ShopItem item;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final ink = item.swatch.computeLuminance() > 0.6 ? const Color(0xFF111111) : Colors.white;
    final mark = item.brand.isEmpty ? 'K' : item.brand.characters.first;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [item.swatch, Color.lerp(item.swatch, ink, 0.12)!],
        ),
      ),
      child: Center(
        child: Text(mark, style: TextStyle(color: ink, fontFamily: 'Georgia', fontSize: large ? 96 : 34, fontWeight: FontWeight.w500)),
      ),
    );
  }
}
