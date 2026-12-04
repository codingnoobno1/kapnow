import 'package:flutter/material.dart';

import '../../core/media/editorial_assets.dart';
import '../../theme/kapson_theme.dart';

class DepartmentTiles extends StatelessWidget {
  const DepartmentTiles({super.key, required this.onDepartment});

  final void Function({String? gender, String? category}) onDepartment;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final tiles = [
      _Dept('Menswear', 'Tailoring & casual', EditorialAssets.deptMen, () => onDepartment(gender: 'Men')),
      _Dept('Womenswear', 'Outerwear & drape', EditorialAssets.deptWomen, () => onDepartment(gender: 'Women')),
      _Dept('Junior & Kids', 'Ages 2 – 14', EditorialAssets.deptKids, () => onDepartment(gender: 'Kids')),
      _Dept('Footwear', 'Court & movement', EditorialAssets.footwear, () => onDepartment(category: 'Footwear')),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
        children: [
          for (final tile in tiles)
            _Tile(dept: tile, palette: palette, imageUrl: EditorialAssets.url(context, tile.asset)),
        ],
      ),
    );
  }
}

class _Dept {
  const _Dept(this.title, this.subtitle, this.asset, this.onTap);

  final String title;
  final String subtitle;
  final String asset;
  final VoidCallback onTap;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.dept, required this.palette, required this.imageUrl});

  final _Dept dept;
  final KapsonPalette palette;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.stone,
      child: InkWell(
        onTap: dept.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.startsWith('http'))
              Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: palette.studio))
            else
              ColoredBox(color: palette.studio),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black.withValues(alpha: 0.62), Colors.transparent],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dept.subtitle, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: palette.gold)),
                    Text(dept.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: 18)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}