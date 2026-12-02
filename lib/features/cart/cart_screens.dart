import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../products/product_screens.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  Future<void> _run(BuildContext c, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (c.mounted) showSnack(c, errorText(e), error: true);
    }
  }

  Future<void> _remove(BuildContext c, CartNotifier n, CartItem it) async {
    final ok = await confirmDialog(c, 'remove_item_confirm'.tr(), title: 'remove_item_title'.tr(), confirmLabel: 'delete'.tr());
    if (ok && c.mounted) await _run(c, () => n.remove(it.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final dark = isDark(context);

    return Scaffold(
      appBar: AppBar(title: Text('cart_details'.tr())),
      body: AsyncView<Cart>(
        value: cart,
        onRetry: notifier.load,
        builder: (c) {
          if (c.items.isEmpty) {
            return EmptyState(
              message: 'cart_empty'.tr(),
              icon: Icons.shopping_cart_outlined,
              actionLabel: 'browse_products'.tr(),
              onAction: () => context.go('/home'),
            );
          }
          return Column(children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: notifier.load,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: c.items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text('cart_hint'.tr(), style: const TextStyle(color: AppColors.textGrey, fontSize: 13.5)),
                      );
                    }
                    final it = c.items[i - 1];
                    return SurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        NetImage(it.image, size: 92, radius: 16),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Expanded(child: Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                              InkWell(
                                onTap: () => _remove(ctx, notifier, it),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.delete_outline_rounded, color: AppColors.danger.withOpacity(.9), size: 22)),
                              ),
                            ]),
                            if (it.category != null) Text(it.category!, style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
                            const SizedBox(height: 4),
                            Row(children: [
                              if (it.discountPercent != null && it.originalPrice != null) ...[
                                Text(money(it.originalPrice!), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5, decoration: TextDecoration.lineThrough)),
                                const SizedBox(width: 6),
                              ],
                              Text('${money(it.unitPrice)} / ${'pieces'.tr()}', style: TextStyle(color: it.discountPercent != null ? AppColors.danger : AppColors.textGrey, fontWeight: it.discountPercent != null ? FontWeight.w700 : FontWeight.w400, fontSize: 12.5)),
                            ]),
                            const SizedBox(height: 10),
                            Row(children: [
                              QuantityStepper(compact: true, value: it.quantity, min: it.minOrder, step: it.minOrder, onChanged: (v) => _run(ctx, () => notifier.setQuantity(it.id, v))),
                              const Spacer(),
                              Text(money(it.quantity * it.unitPrice), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primaryDark)),
                            ]),
                          ]),
                        ),
                      ]),
                    );
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              decoration: BoxDecoration(
                color: dark ? AppColors.dark2 : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .3 : .08), blurRadius: 22, offset: const Offset(0, -6))],
              ),
              child: SafeArea(
                top: false,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Text('sub_total'.tr(), style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(money(c.totals.subtotal), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                  ]),
                  const SizedBox(height: 4),
                  Align(alignment: AlignmentDirectional.centerStart, child: Text('tax_note'.tr(), style: const TextStyle(color: AppColors.textGrey, fontSize: 12))),
                  const SizedBox(height: 14),
                  PrimaryButton(label: 'pay'.tr(), icon: Icons.lock_outline_rounded, onPressed: () => context.push('/checkout')),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// Mock payment screen: nothing is charged; confirming only creates the order.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _method = 'invoice';
  bool _loading = false;
  final _note = TextEditingController();

  Future<void> _confirm() async {
    setState(() => _loading = true);
    try {
      final d = await ref.read(apiClientProvider).call((d) => d.post('/orders/checkout', data: {'payment_method': 'mock', 'note': _note.text.trim()}));
      final order = Order.fromJson(Map<String, dynamic>.from(d));
      await ref.read(cartProvider.notifier).load();
      if (mounted) context.go('/checkout/success/${order.number}');
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _row(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(k, style: TextStyle(color: bold ? null : AppColors.textGrey, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 16 : 14)),
          const Spacer(),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 20 : 14, color: bold ? AppColors.primaryDark : null)),
        ]),
      );

  Widget _methodTile(String value, IconData icon, String label) {
    final sel = _method == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _method = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: sel ? AppColors.primary.withOpacity(.1) : (isDark(context) ? AppColors.dark2 : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? AppColors.primary : (isDark(context) ? AppColors.dark3 : AppColors.borderLight), width: sel ? 1.8 : 1),
          ),
          child: Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(.14), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppColors.primaryDark),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
            Icon(sel ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: sel ? AppColors.primary : AppColors.textGrey),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).value;
    final t = cart?.totals ?? Totals();
    final dark = isDark(context);

    return Scaffold(
      appBar: AppBar(title: Text('checkout'.tr())),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
            SectionTitle('order_summary'.tr()),
            SurfaceCard(
              child: Column(children: [
                _row('sub_total'.tr(), money(t.subtotal)),
                _row('${'tax'.tr()} ${t.taxRate.toStringAsFixed(t.taxRate % 1 == 0 ? 0 : 1)}%', money(t.tax)),
                _row('insurance'.tr(), money(t.insurance)),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
                _row('grand_total'.tr(), money(t.grand), bold: true),
              ]),
            ),
            const SizedBox(height: 22),
            SectionTitle('payment_method'.tr()),
            _methodTile('invoice', Icons.receipt_long_rounded, 'pay_invoice'.tr()),
            _methodTile('bank', Icons.account_balance_rounded, 'pay_bank'.tr()),
            const SizedBox(height: 16),
            AppTextField(controller: _note, hint: 'order_note'.tr(), maxLines: 3),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(dark ? .16 : .1), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.shield_outlined, color: AppColors.primaryDark),
                const SizedBox(width: 10),
                Expanded(child: Text('no_charge_note'.tr(), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
              ]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          decoration: BoxDecoration(
            color: dark ? AppColors.dark2 : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .3 : .08), blurRadius: 22, offset: const Offset(0, -6))],
          ),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('total'.tr(), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
                Text(money(t.grand), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 21)),
              ]),
              const SizedBox(width: 20),
              Expanded(child: PrimaryButton(label: 'confirm_order'.tr(), icon: Icons.check_circle_outline_rounded, loading: _loading, onPressed: (cart?.items.isEmpty ?? true) ? null : _confirm)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.number});
  final String number;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go('/home');
        },
        child: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 132, height: 132,
                      decoration: BoxDecoration(color: AppColors.primary.withOpacity(.14), shape: BoxShape.circle),
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: AppColors.gradPrimary, begin: Alignment.topLeft, end: Alignment.bottomRight),
                        ),
                        child: const Icon(Icons.check_rounded, size: 62, color: Colors.white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Text('order_placed'.tr(), textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 22),
                SurfaceCard(
                  child: Column(children: [
                    Text('order_number'.tr(), style: const TextStyle(color: AppColors.textGrey)),
                    const SizedBox(height: 6),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(child: SelectableText(number, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: .5))),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: number));
                          showToast(context, number, type: ToastType.success);
                        },
                        icon: const Icon(Icons.copy_rounded, size: 19, color: AppColors.primaryDark),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 32),
                PrimaryButton(label: 'view_orders'.tr(), icon: Icons.receipt_long_rounded, onPressed: () => context.go('/orders')),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: () => context.go('/home'), child: Text('back_home'.tr())),
              ]),
            ),
          ),
        ),
      );
}
