import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';

const orderStatuses = ['pending', 'processing', 'delivered', 'completed', 'cancelled'];

/// Status picker used by filters. Returns '' for "all" and null when dismissed.
Future<String?> pickStatus(BuildContext context, String? current) => showOptionSheet<String>(
      context,
      title: 'filter_status'.tr(),
      selected: current ?? '',
      options: [
        SheetOption('', 'all'.tr(), icon: Icons.all_inclusive_rounded),
        for (final s in orderStatuses) SheetOption(s, 'status_$s'.tr(), icon: _statusIcon(s)),
      ],
    );

IconData _statusIcon(String s) => switch (s) {
      'pending' => Icons.schedule_rounded,
      'processing' => Icons.autorenew_rounded,
      'delivered' => Icons.local_shipping_outlined,
      'completed' => Icons.verified_outlined,
      'cancelled' => Icons.cancel_outlined,
      _ => Icons.circle_outlined,
    };

class MyOrdersScreen extends ConsumerStatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen> {
  String _search = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    final query = PagedQuery('/orders', {'search': _search, if (_status != null) 'status': _status});
    return Scaffold(
      appBar: AppBar(title: Text('my_orders'.tr())),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SearchWithFilter(onSearch: (v) => setState(() => _search = v)),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final s in [null, ...orderStatuses])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(s == null ? 'all'.tr() : 'status_$s'.tr()),
                    selected: _status == s,
                    labelStyle: TextStyle(color: _status == s ? Colors.white : null, fontWeight: FontWeight.w700, fontSize: 13),
                    onSelected: (_) => setState(() => _status = s),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: PagedListView(
            key: ValueKey(query),
            query: query,
            emptyMessage: 'no_orders'.tr(),
            itemBuilder: (c, j) {
              final o = Order.fromJson(j);
              return OrderCard(
                number: o.number, date: o.createdAt, status: o.status, total: o.totals.grand,
                itemsCount: o.itemsCount > 0 ? o.itemsCount : o.items.length,
                onDetails: () => context.push('/orders/${o.id}'),
              );
            },
          ),
        ),
      ]),
    );
  }
}

final orderDetailProvider = FutureProvider.autoDispose.family<Order, int>((ref, id) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/orders/$id'));
  return Order.fromJson(Map<String, dynamic>.from(d));
});

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: Text('order_details'.tr())),
        body: AsyncView<Order>(
          value: ref.watch(orderDetailProvider(id)),
          onRetry: () => ref.invalidate(orderDetailProvider(id)),
          builder: (o) => OrderBody(order: o),
        ),
      );
}

const _progress = ['pending', 'processing', 'delivered', 'completed'];

/// Shared order summary (hero, progress, items, totals, status timeline).
class OrderBody extends StatelessWidget {
  const OrderBody({super.key, required this.order, this.children = const []});
  final Order order;
  final List<Widget> children;

  Widget _row(BuildContext context, String k, String v, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(k, style: TextStyle(color: bold ? null : AppColors.textGrey, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 16 : 14)),
          const Spacer(),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 18 : 14, color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final t = order.totals;
    final fmt = DateFormat('d MMM y · h:mm a', context.locale.toString());
    final totalQty = order.items.fold<int>(0, (a, b) => a + b.quantity);
    final paid = order.paymentStatus == 'paid';

    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
      // Hero
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.gradPrimary, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(.35), blurRadius: 22, offset: const Offset(0, 10))],
        ),
        child: Stack(children: [
          Positioned(right: -30, top: -30, child: Container(width: 130, height: 130, decoration: BoxDecoration(color: Colors.white.withOpacity(.13), shape: BoxShape.circle))),
          Positioned(left: -20, bottom: -40, child: Container(width: 110, height: 110, decoration: BoxDecoration(color: Colors.white.withOpacity(.1), shape: BoxShape.circle))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(order.number, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: .3))),
                StatusBadge(order.status),
              ]),
              const SizedBox(height: 4),
              Text(order.createdAt == null ? '' : fmt.format(order.createdAt!), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 18),
              Text('grand_total'.tr(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              Text(money(t.grand), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(children: [
                _heroChip(paid ? Icons.check_circle_rounded : Icons.hourglass_bottom_rounded, 'status_${order.paymentStatus}'.tr()),
                const SizedBox(width: 8),
                _heroChip(Icons.inventory_2_outlined, '$totalQty ${'pieces'.tr()}'),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 18),

      // Progress or cancelled banner
      if (order.status == 'cancelled')
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.danger.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.cancel_rounded, color: AppColors.danger),
            const SizedBox(width: 10),
            Expanded(child: Text('order_cancelled_note'.tr(), style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700))),
          ]),
        )
      else
        SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('order_progress'.tr(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 16),
          _ProgressTracker(status: order.status),
        ])),
      const SizedBox(height: 22),

      // Items
      SectionTitle('items'.tr()),
      for (final i in order.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SurfaceCard(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              NetImage(i.image, size: 64, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('${i.quantity} × ${money(i.unitPrice)}', style: const TextStyle(color: AppColors.textGrey, fontSize: 13)),
                ]),
              ),
              Text(money(i.lineTotal), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primaryDark)),
            ]),
          ),
        ),
      const SizedBox(height: 12),

      // Summary
      SectionTitle('order_summary'.tr()),
      SurfaceCard(
        child: Column(children: [
          _row(context, 'total_items'.tr(), '$totalQty'),
          _row(context, 'sub_total'.tr(), money(t.subtotal)),
          _row(context, '${'tax'.tr()} ${t.taxRate.toStringAsFixed(t.taxRate % 1 == 0 ? 0 : 1)}%', money(t.tax)),
          _row(context, 'insurance'.tr(), money(t.insurance)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
          _row(context, 'grand_total'.tr(), money(t.grand), bold: true, color: AppColors.primaryDark),
        ]),
      ),
      const SizedBox(height: 12),
      SurfaceCard(
        child: Column(children: [
          _infoRow(Icons.payments_outlined, 'payment'.tr(), 'status_${order.paymentStatus}'.tr(), valueColor: paid ? AppColors.success : const Color(0xFFB7791F)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
          _infoRow(Icons.local_shipping_outlined, 'delivery_time'.tr(), order.deliveryTime?.isNotEmpty == true ? order.deliveryTime! : '—'),
          if (order.customerNote?.isNotEmpty == true) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
            _infoRow(Icons.sticky_note_2_outlined, 'order_notes'.tr(), order.customerNote!),
          ],
        ]),
      ),

      // Timeline
      if (order.history.isNotEmpty) ...[
        const SizedBox(height: 22),
        SectionTitle('status_history'.tr()),
        SurfaceCard(
          child: Column(children: [
            for (var n = 0; n < order.history.length; n++)
              _TimelineTile(
                step: order.history[n],
                first: n == 0,
                last: n == order.history.length - 1,
                // History is oldest-first, so the newest entry is the active one.
                active: n == order.history.length - 1,
                fmt: fmt,
              ),
          ]),
        ),
      ],
      ...children,
    ]);
  }

  Widget _heroChip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _infoRow(IconData icon, String label, String value, {Color? valueColor}) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(.12), borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, size: 19, color: AppColors.primaryDark),
        ),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w500)),
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w700, color: valueColor))),
      ]);
}

class _ProgressTracker extends StatelessWidget {
  const _ProgressTracker({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final cur = _progress.indexOf(status).clamp(0, _progress.length - 1);
    final border = isDark(context) ? AppColors.dark3 : AppColors.borderLight;

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < _progress.length; i++)
        Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: Container(height: 3, color: i == 0 ? Colors.transparent : (i <= cur ? AppColors.primary : border))),
              Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                  color: i <= cur ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: i <= cur ? AppColors.primary : border, width: 2),
                  boxShadow: i == cur ? [BoxShadow(color: AppColors.primary.withOpacity(.4), blurRadius: 10, spreadRadius: 1)] : null,
                ),
                child: i < cur
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : i == cur
                        ? Container(margin: const EdgeInsets.all(9), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
                        : null,
              ),
              Expanded(child: Container(height: 3, color: i == _progress.length - 1 ? Colors.transparent : (i < cur ? AppColors.primary : border))),
            ]),
            const SizedBox(height: 8),
            Text('status_${_progress[i]}'.tr(), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: i <= cur ? FontWeight.w800 : FontWeight.w500, color: i <= cur ? null : AppColors.textGrey)),
          ]),
        ),
    ]);
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({required this.step, required this.first, required this.last, required this.active, required this.fmt});
  final StatusStep step;
  final bool first, last, active;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context) {
    final border = isDark(context) ? AppColors.dark3 : AppColors.borderLight;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 22,
          child: Column(children: [
            Container(width: 2, height: 6, color: first ? Colors.transparent : border),
            Container(
              width: 14, height: 14,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: active ? AppColors.primary : AppColors.textGrey.withOpacity(.5), width: 2),
              ),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : border)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14, top: 2),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('status_${step.status}'.tr(), style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w600, fontSize: 14.5)),
              if (step.at != null) Text(fmt.format(step.at!), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
              if (step.note?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 3), child: Text(step.note!, style: const TextStyle(fontSize: 13))),
            ]),
          ),
        ),
      ]),
    );
  }
}
