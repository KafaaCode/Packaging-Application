import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import '../orders/order_screens.dart';
import 'admin_home.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  String _search = '';
  String? _status;

  Future<void> _delete(Order o) async {
    if (!await confirmDialog(context, 'delete_order_confirm'.tr(), title: 'delete_order_title'.tr(), confirmLabel: 'delete'.tr())) return;
    try {
      await ref.read(apiClientProvider).call((d) => d.delete('/admin/orders/${o.id}'));
      ref.invalidate(pagedProvider);
      ref.invalidate(adminDashboardProvider);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = PagedQuery('/admin/orders', {'search': _search, if (_status != null) 'status': _status});
    return Scaffold(
      appBar: AppBar(title: Text('all_orders'.tr())),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SearchWithFilter(
            onSearch: (v) => setState(() => _search = v),
            filterActive: _status != null,
            onFilter: () async {
              final r = await pickStatus(context, _status);
              if (r != null) setState(() => _status = r.isEmpty ? null : r);
            },
          ),
        ),
        Expanded(
          child: PagedListView(
            key: ValueKey(query),
            query: query,
            itemBuilder: (c, j) {
              final o = Order.fromJson(j);
              return OrderCard(
                number: o.number, date: o.createdAt, status: o.status, subtitle: o.customer?.companyName,
                total: o.totals.grand, itemsCount: o.itemsCount > 0 ? o.itemsCount : o.items.length,
                onDetails: () => context.push('/admin/orders/${o.id}'),
                onDelete: () => _delete(o),
              );
            },
          ),
        ),
      ]),
    );
  }
}

final adminOrderProvider = FutureProvider.autoDispose.family<Order, int>((ref, id) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/admin/orders/$id'));
  return Order.fromJson(Map<String, dynamic>.from(d));
});

class AdminOrderDetailScreen extends ConsumerWidget {
  const AdminOrderDetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: Text('user_order'.tr()), actions: [
          Builder(builder: (c) {
            final o = ref.watch(adminOrderProvider(id)).value;
            if (o?.customer == null) return const SizedBox.shrink();
            return TextButton(onPressed: () => context.push('/admin/customers/${o!.customer!.id}'), child: Text('see_user_details'.tr()));
          }),
        ]),
        body: AsyncView<Order>(
          value: ref.watch(adminOrderProvider(id)),
          onRetry: () => ref.invalidate(adminOrderProvider(id)),
          builder: (o) => OrderBody(order: o, children: [
            const SizedBox(height: 16),
            if (o.customer != null) _CustomerCard(o),
            const SizedBox(height: 16),
            _OrderForm(key: ValueKey('${o.id}-${o.status}-${o.deliveryTime}-${o.paymentStatus}'), order: o),
          ]),
        ),
      );
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard(this.o);
  final Order o;

  @override
  Widget build(BuildContext context) {
    final u = o.customer!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        CircleAvatar(radius: 28, backgroundColor: Colors.white24, backgroundImage: u.avatar == null ? null : NetworkImage(u.avatar!), child: u.avatar == null ? Text(u.fullName.isEmpty ? '?' : u.fullName[0], style: const TextStyle(color: Colors.white, fontSize: 22)) : null),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(u.fullName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
            Text(u.email, style: const TextStyle(color: Colors.white70)),
            Text(u.companyName, style: const TextStyle(color: Colors.white70)),
          ]),
        ),
        Text(money(o.totals.grand), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _OrderForm extends ConsumerStatefulWidget {
  const _OrderForm({super.key, required this.order});
  final Order order;

  @override
  ConsumerState<_OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends ConsumerState<_OrderForm> {
  late final _delivery = TextEditingController(text: widget.order.deliveryTime);
  late final _note = TextEditingController(text: widget.order.adminNote);
  late String _status = widget.order.status;
  late String _payment = widget.order.paymentStatus;
  bool _loading = false;

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await ref.read(apiClientProvider).call((d) => d.patch('/admin/orders/${widget.order.id}', data: {
            'status': _status, 'delivery_time': _delivery.text.trim(), 'payment_status': _payment, 'admin_note': _note.text.trim(),
          }));
      ref.invalidate(adminOrderProvider(widget.order.id));
      ref.invalidate(pagedProvider);
      ref.invalidate(adminDashboardProvider);
      if (mounted) showSnack(context, 'saved'.tr());
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AppTextField(controller: _delivery, hint: 'delivery_time'.tr(), icon: Icons.local_shipping_outlined),
        AppDropdown<String>(hint: 'change_status'.tr(), value: _status, items: [for (final s in orderStatuses) DropdownMenuItem(value: s, child: Text('status_$s'.tr()))], onChanged: (v) => setState(() => _status = v!)),
        AppDropdown<String>(hint: 'payment'.tr(), value: _payment, items: [for (final s in ['unpaid', 'paid']) DropdownMenuItem(value: s, child: Text('status_$s'.tr()))], onChanged: (v) => setState(() => _payment = v!)),
        AppTextField(controller: _note, hint: 'admin_note'.tr(), maxLines: 3),
        PrimaryButton(label: 'save_changes'.tr(), loading: _loading, onPressed: _save),
      ]);
}

class AdminCustomerScreen extends ConsumerStatefulWidget {
  const AdminCustomerScreen({super.key, required this.id});
  final int id;

  @override
  ConsumerState<AdminCustomerScreen> createState() => _AdminCustomerScreenState();
}

class _AdminCustomerScreenState extends ConsumerState<AdminCustomerScreen> {
  late Future<dynamic> _future = _load();
  Future<dynamic> _load() => ref.read(apiClientProvider).call((d) => d.get('/admin/users/${widget.id}'));

  Future<void> _toggle() async {
    try {
      await ref.read(apiClientProvider).call((d) => d.patch('/admin/users/${widget.id}/toggle-active'));
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('customer'.tr())),
        body: FutureBuilder(
          future: _future,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) return const ShimmerLoader();
            if (snap.hasError) return ErrorState(error: snap.error!, onRetry: () => setState(() => _future = _load()));
            final u = AppUser.fromJson(Map<String, dynamic>.from(snap.data['user']));
            final orders = (snap.data['orders'] as List).map((e) => Order.fromJson(Map<String, dynamic>.from(e))).toList();
            return ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.fullName, style: Theme.of(context).textTheme.titleLarge),
                    Text(u.companyName),
                    Text(u.email, style: const TextStyle(color: AppColors.textGrey)),
                    const SizedBox(height: 12),
                    PrimaryButton(label: u.isActive ? 'deactivate'.tr() : 'activate'.tr(), onPressed: _toggle),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              for (final o in orders)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: OrderCard(number: o.number, date: o.createdAt, status: o.status, onDetails: () => context.push('/admin/orders/${o.id}'))),
            ]);
          },
        ),
      );
}
