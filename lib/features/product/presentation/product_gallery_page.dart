import 'package:flutter/material.dart';

import '../../../domain/models/shop_models.dart';
import '../../../shared/widgets/product_image.dart';

/// Full-screen photographs with pinch zoom.
class ProductGalleryPage extends StatefulWidget {
  const ProductGalleryPage({super.key, required this.item, this.initialPage = 0});

  final ShopItem item;
  final int initialPage;

  @override
  State<ProductGalleryPage> createState() => _ProductGalleryPageState();
}

class _ProductGalleryPageState extends State<ProductGalleryPage> {
  late final _pages = PageController(initialPage: widget.initialPage);
  late int _index = widget.initialPage;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.item.photos;
    final count = photos.isEmpty ? 1 : photos.length;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / $count', style: const TextStyle(color: Colors.white, fontSize: 16)),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: count,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: ProductImage(item: widget.item, large: true, fit: BoxFit.contain, url: photos.isEmpty ? null : photos[index]),
            ),
          ),
        ),
      ),
    );
  }
}
