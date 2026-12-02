import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key, required this.categoryId, required this.title});
  final int categoryId;
  final String title;

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _search = '';
  String _sort = 'newest';

  Future<void> _filter() async {
    final r = await showOptionSheet<String>(
      context,
      title: 'sort_by'.tr(),
      selected: _sort,
      options: [
        SheetOption('newest', 'sort_newest'.tr(), icon: Icons.schedule_rounded),
        SheetOption('price_asc', 'sort_price_asc'.tr(), icon: Icons.trending_up_rounded),
        SheetOption('price_desc', 'sort_price_desc'.tr(), icon: Icons.trending_down_rounded),
      ],
    );
    if (r != null) setState(() => _sort = r);
  }

  @override
  Widget build(BuildContext context) {
    final query = PagedQuery('/categories/${widget.categoryId}/products', {'search': _search, 'sort': _sort});
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SearchWithFilter(onSearch: (v) => setState(() => _search = v), onFilter: _filter, filterActive: _sort != 'newest'),
        ),
        Expanded(
          child: PagedListView(
            key: ValueKey(query),
            query: query,
            grid: true,
            aspectRatio: .7,
            itemBuilder: (c, j) => _ProductTile(Product.fromJson(j)),
          ),
        ),
      ]),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile(this.p);
  final Product p;

  @override
  Widget build(BuildContext context) => SurfaceCard(
        padding: EdgeInsets.zero,
        radius: 22,
        onTap: () => context.push('/product/${p.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              NetImage(p.mainImage, radius: 0),
              PositionedDirectional(
                start: 10, top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.55), borderRadius: BorderRadius.circular(20)),
                  child: Text('min_short'.tr(args: ['${p.minOrder}']), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
              if (p.hasDiscount) PositionedDirectional(end: 10, top: 10, child: DiscountBadge(p.discountPercent!)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              if (p.shortTitle != null) Text(p.shortTitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: PriceTag(price: p.price, finalPrice: p.finalPrice, size: 16)),
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                ),
              ]),
            ]),
          ),
        ]),
      );
}

final _productProvider = FutureProvider.autoDispose.family<Product, int>((ref, id) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/products/$id'));
  return Product.fromJson(Map<String, dynamic>.from(d));
});

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.id});
  final int id;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int? _qty;
  int _page = 0;
  bool _expanded = false, _adding = false;

  Future<void> _add(Product p, int qty) async {
    setState(() => _adding = true);
    try {
      await ref.read(cartProvider.notifier).add(p.id, qty);
      if (mounted) showSnack(context, 'added_to_cart'.tr());
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_productProvider(widget.id));
    final cartCount = ref.watch(cartProvider).value?.items.length ?? 0;
    final dark = isDark(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16),
          child: _RoundIcon(icon: Icons.arrow_back_rounded, onTap: () => context.pop()),
        ),
      ),
      body: AsyncView<Product>(
        value: async,
        onRetry: () => ref.invalidate(_productProvider(widget.id)),
        builder: (p) {
          final step = p.minOrder < 1 ? 1 : p.minOrder;
          final qty = _qty ?? step;
          final images = p.gallery;
          final desc = p.description ?? '';

          return Column(children: [
            Expanded(
              child: ListView(padding: EdgeInsets.zero, children: [
                // Gallery
                Container(
                  height: 380,
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
                  child: Stack(fit: StackFit.expand, children: [
                    images.isEmpty
                        ? const NetImage(null, radius: 0)
                        : PageView(onPageChanged: (i) => setState(() => _page = i), children: [for (final u in images) NetImage(u, radius: 0)]),
                    if (images.length > 1)
                      Positioned(
                        bottom: 16, left: 0, right: 0,
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (var i = 0; i < images.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _page ? 22 : 7, height: 7,
                              decoration: BoxDecoration(color: i == _page ? Colors.white : Colors.white60, borderRadius: BorderRadius.circular(4)),
                            ),
                        ]),
                      ),
                  ]),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if (p.categoryName != null) _chip(Icons.category_outlined, p.categoryName!),
                      _chip(Icons.inventory_2_outlined, 'min_short'.tr(args: ['${p.minOrder}'])),
                    ]),
                    const SizedBox(height: 14),
                    Text(p.name, style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 24)),
                    if (p.shortTitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.shortTitle!, style: const TextStyle(color: AppColors.textGrey, fontSize: 15))),
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      PriceTag(price: p.price, finalPrice: p.finalPrice, size: 28),
                      const SizedBox(width: 6),
                      Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('/ ${'pieces'.tr()}', style: const TextStyle(color: AppColors.textGrey, fontSize: 14))),
                      if (p.hasDiscount) ...[const SizedBox(width: 10), Padding(padding: const EdgeInsets.only(bottom: 2), child: DiscountBadge(p.discountPercent!))],
                    ]),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(desc, maxLines: _expanded ? null : 4, overflow: _expanded ? null : TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55)),
                      if (desc.length > 120)
                        GestureDetector(
                          onTap: () => setState(() => _expanded = !_expanded),
                          child: Padding(padding: const EdgeInsets.only(top: 6), child: Text(_expanded ? 'read_less'.tr() : 'read_more'.tr(), style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700))),
                        ),
                    ],
                    const SizedBox(height: 20),
                    SurfaceCard(
                      child: Column(children: [
                        Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('quantity'.tr(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              const SizedBox(height: 2),
                              Text('qty_step_hint'.tr(args: ['$step']), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
                            ]),
                          ),
                          QuantityStepper(value: qty, min: step, step: step, onChanged: (v) => setState(() => _qty = v)),
                        ]),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
                        Row(children: [
                          Text('total'.tr(), style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text(money(qty * p.finalPrice), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.primary.withOpacity(dark ? .16 : .1), borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        const Icon(Icons.info_outline_rounded, color: AppColors.primaryDark),
                        const SizedBox(width: 10),
                        Expanded(child: Text('min_order_notice'.tr(args: ['${p.minOrder}']), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
                      ]),
                    ),
                  ]),
                ),
              ]),
            ),

            // Bottom action bar: go to cart + add to cart
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: dark ? AppColors.dark2 : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .3 : .08), blurRadius: 20, offset: const Offset(0, -6))],
              ),
              child: SafeArea(
                top: false,
                child: Row(children: [
                  InkWell(
                    onTap: () => context.go('/cart'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 58, height: 58,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withOpacity(.5), width: 1.4),
                      ),
                      child: Center(
                        child: Tooltip(
                          message: 'go_to_cart'.tr(),
                          child: Badge(
                            isLabelVisible: cartCount > 0,
                            label: Text('$cartCount'),
                            child: const Icon(Icons.shopping_cart_outlined, color: AppColors.primaryDark, size: 26),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: PrimaryButton(label: 'add_to_cart'.tr(), icon: Icons.add_shopping_cart_rounded, loading: _adding, onPressed: () => _add(p, qty))),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(color: AppColors.primary.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: AppColors.primaryDark, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(.14), blurRadius: 10, offset: const Offset(0, 3))]),
          child: Icon(icon, color: AppColors.textDark),
        ),
      );
}

/// +/- stepper. Quantity moves in steps of [step] (the product's minimum order) and never goes below [min].
/// Typing a quantity rounds it up to the next valid step.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.value, required this.min, required this.onChanged, this.step = 1, this.compact = false});
  final int value, min, step;
  final bool compact;
  final ValueChanged<int> onChanged;

  int _snap(int v) {
    final s = step < 1 ? 1 : step;
    final snapped = ((v + s - 1) ~/ s) * s;
    return snapped < min ? min : snapped;
  }

  Future<void> _edit(BuildContext context) async {
    final c = TextEditingController(text: '$value');
    final v = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('quantity'.tr()),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: c, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration()),
          const SizedBox(height: 8),
          Text('qty_step_hint'.tr(args: ['$step']), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text('cancel'.tr())),
          TextButton(onPressed: () => Navigator.pop(d, int.tryParse(c.text)), child: Text('ok'.tr())),
        ],
      ),
    );
    if (v != null) onChanged(_snap(v));
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final size = compact ? 34.0 : 42.0;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: dark ? AppColors.dark3 : const Color(0xFFF0F4F7), borderRadius: BorderRadius.circular(16)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(Icons.remove_rounded, value - step >= min ? () => onChanged(value - step) : null, size),
        InkWell(
          onTap: () => _edit(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: BoxConstraints(minWidth: compact ? 38 : 52),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            alignment: Alignment.center,
            child: Text('$value', style: TextStyle(fontWeight: FontWeight.w800, fontSize: compact ? 15 : 17)),
          ),
        ),
        _btn(Icons.add_rounded, () => onChanged(value + step), size),
      ]),
    );
  }

  Widget _btn(IconData i, VoidCallback? f, double size) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: size, height: size,
          decoration: BoxDecoration(color: f == null ? AppColors.textGrey.withOpacity(.25) : AppColors.primary, borderRadius: BorderRadius.circular(12)),
          child: Icon(i, color: Colors.white, size: 22),
        ),
      );
}
