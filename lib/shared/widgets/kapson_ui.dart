import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format/rupee.dart';
import '../../domain/models/shop_models.dart';
import '../../features/local/phone_vault_cubit.dart';
import '../../theme/kapson_theme.dart';

const kapsonRadius = 14.0;
const kapsonCardRadius = BorderRadius.all(Radius.circular(kapsonRadius));

/// Rounded, bordered surface with a ripple. The base of every tappable card.
class KapsonCard extends StatelessWidget {
  const KapsonCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderColor,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Color? borderColor;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Padding(
      padding: margin,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: kapsonCardRadius,
          border: Border.all(color: selected ? palette.ink : (borderColor ?? palette.line), width: selected ? 1.6 : 1),
        ),
        child: Material(
          color: color ?? palette.canvas,
          borderRadius: kapsonCardRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

/// Price, the struck MRP, and the saving in gold.
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.item, this.large = false, this.compact = false});

  final ShopItem item;
  final bool large;

  /// One line for narrow cards: price and struck MRP. The saving sits on the photo badge.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final text = Theme.of(context).textTheme;
    final saving = item.discountPercent;
    if (compact) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: formatRupee(item.price), style: text.titleSmall?.copyWith(color: palette.ink, fontWeight: FontWeight.w700)),
            if (saving > 0) ...[
              const TextSpan(text: '  '),
              TextSpan(text: formatRupee(item.mrp), style: text.bodySmall?.copyWith(color: palette.muted, decoration: TextDecoration.lineThrough)),
            ],
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 6,
      children: [
        Text(
          formatRupee(item.price),
          style: (large ? text.headlineSmall : text.titleSmall)?.copyWith(color: palette.ink, fontWeight: FontWeight.w700),
        ),
        if (saving > 0) ...[
          Text(
            formatRupee(item.mrp),
            style: (large ? text.bodyLarge : text.bodySmall)?.copyWith(color: palette.muted, decoration: TextDecoration.lineThrough),
          ),
          Text('$saving% off', style: (large ? text.bodyLarge : text.bodySmall)?.copyWith(color: palette.gold, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}

/// Heart that saves a style to the wishlist on this phone.
class WishlistHeart extends StatelessWidget {
  const WishlistHeart({super.key, required this.itemId, this.size = 34, this.filled = true});

  final String itemId;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final saved = context.select<PhoneVaultCubit, bool>((vault) => vault.state.saved(itemId));
    return SizedBox.square(
      dimension: size,
      child: Material(
        color: filled ? palette.canvas.withValues(alpha: 0.92) : Colors.transparent,
        shape: const CircleBorder(),
        child: InkResponse(
          key: Key('wish-$itemId'),
          radius: size * 0.7,
          onTap: () => context.read<PhoneVaultCubit>().toggleWishlist(itemId),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: Icon(
              saved ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(saved),
              size: size * 0.55,
              color: saved ? const Color(0xFFB3261E) : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class KapsonBadge extends StatelessWidget {
  const KapsonBadge({super.key, required this.label, this.gold = false, this.light = false});

  final String label;
  final bool gold;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final background = gold ? palette.gold : (light ? palette.canvas : palette.ink);
    final foreground = gold ? Colors.white : (light ? palette.ink : palette.onInk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(color: foreground, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
    );
  }
}

/// Icon in a soft tinted circle, used on info and menu cards.
class IconDisc extends StatelessWidget {
  const IconDisc({super.key, required this.icon, this.size = 40, this.inverted = false});

  final IconData icon;
  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: inverted ? palette.ink : palette.studio, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: inverted ? palette.onInk : palette.ink),
    );
  }
}

/// A card row: icon, title, subtitle, chevron.
class NavCard extends StatelessWidget {
  const NavCard({super.key, required this.icon, required this.title, this.subtitle, this.onTap, this.trailing, this.margin = const EdgeInsets.only(bottom: 10)});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return KapsonCard(
      onTap: onTap,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IconDisc(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.muted)),
                ],
              ],
            ),
          ),
          trailing ?? Icon(Icons.chevron_right, color: palette.muted),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: palette.studio, shape: BoxShape.circle),
            child: Icon(icon, size: 38, color: palette.gold),
          ),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          if (action != null) ...[
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}

/// Grabber and title for bottom sheets.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(width: 40, height: 4, decoration: BoxDecoration(color: palette.line, borderRadius: BorderRadius.circular(2))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
          child: Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ],
    );
  }
}

Future<T?> showKapsonSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: context.kapson.canvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: SafeArea(top: false, child: builder(sheetContext)),
      ),
    );

/// Selectable pill used for filters, sizes, and cities.
class KapsonChip extends StatelessWidget {
  const KapsonChip({super.key, required this.label, required this.selected, required this.onTap, this.icon, this.enabled = true});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Material(
      color: selected ? palette.ink : palette.canvas,
      shape: StadiumBorder(side: BorderSide(color: selected ? palette.ink : palette.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: selected ? palette.onInk : palette.ink), const SizedBox(width: 6)],
              Text(
                label,
                style: TextStyle(
                  color: !enabled ? palette.muted : (selected ? palette.onInk : palette.ink),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  decoration: enabled ? null : TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Labelled amount row for price breakdowns.
class AmountRow extends StatelessWidget {
  const AmountRow({super.key, required this.label, required this.value, this.strong = false, this.accent = false});

  final String label;
  final String value;
  final bool strong;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    final style = strong
        ? Theme.of(context).textTheme.titleMedium?.copyWith(color: palette.ink)
        : Theme.of(context).textTheme.bodyMedium?.copyWith(color: accent ? palette.gold : palette.inkSoft);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}

/// Bottom action bar that sits above the safe area with a hairline.
class StickyActionBar extends StatelessWidget {
  const StickyActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.canvas, border: Border(top: BorderSide(color: palette.line))),
      child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), child: child)),
    );
  }
}
