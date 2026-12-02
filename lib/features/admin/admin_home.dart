import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../notifications/notification_screens.dart';

final adminDashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/admin/dashboard'));
  return Map<String, dynamic>.from(d);
});

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final dash = ref.watch(adminDashboardProvider);

    return Scaffold(
      body: SafeArea(
        child: AsyncView<Map<String, dynamic>>(
          value: dash,
          onRetry: () => ref.invalidate(adminDashboardProvider),
          builder: (d) {
            final counts = Map<String, dynamic>.from(d['counts']);
            final orders = (d['last_orders'] as List).map((e) => Order.fromJson(Map<String, dynamic>.from(e))).where((o) => o.number.toLowerCase().contains(_search.toLowerCase())).toList();
            return RefreshIndicator(
              onRefresh: () async => ref.refresh(adminDashboardProvider.future),
              child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF7CC4C9), Color(0xFF3F9EA5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('welcome_to_frip'.tr(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          Text(user?.fullName ?? '', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                      const NotificationBell(),
                    ]),
                    const SizedBox(height: 18),
                    SearchWithFilter(onSearch: (v) => setState(() => _search = v)),
                  ]),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 150,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                    StatCard(title: 'categories'.tr(), count: counts['categories'], colors: AppColors.gradCategories, onTap: () => context.push('/admin/manage/categories')),
                    const SizedBox(width: 12),
                    StatCard(title: 'products'.tr(), count: counts['products'], colors: AppColors.gradProducts, onTap: () => context.push('/admin/manage/products')),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Row(children: [
                    Text('last_orders'.tr(), style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    TextButton(onPressed: () => context.go('/admin/orders'), child: Text('see_all'.tr())),
                  ]),
                ),
                if (orders.isEmpty) const SizedBox(height: 160, child: EmptyState()),
                for (final o in orders)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: OrderCard(
                      number: o.number, date: o.createdAt, status: o.status, subtitle: o.customer?.companyName,
                      total: o.totals.grand, itemsCount: o.itemsCount > 0 ? o.itemsCount : o.items.length,
                      onDetails: () => context.push('/admin/orders/${o.id}'),
                    ),
                  ),
              ]),
            );
          },
        ),
      ),
    );
  }
}
