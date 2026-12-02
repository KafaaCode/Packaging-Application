import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';
import 'admin_home.dart';

/// List screen shared by categories and products.
class AdminManageScreen extends ConsumerStatefulWidget {
  const AdminManageScreen({super.key, required this.type});
  final String type;

  @override
  ConsumerState<AdminManageScreen> createState() => _AdminManageScreenState();
}

class _AdminManageScreenState extends ConsumerState<AdminManageScreen> {
  String _search = '';

  Future<void> _delete(Map<String, dynamic> j) async {
    if (!await confirmDialog(context, 'delete_confirm'.tr())) return;
    try {
      await ref.read(apiClientProvider).call((d) => d.delete('/admin/${widget.type}/${j['id']}'));
      ref.invalidate(pagedProvider);
      ref.invalidate(adminDashboardProvider);
      ref.invalidate(categoriesProvider);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = PagedQuery('/admin/${widget.type}', {'search': _search});
    return Scaffold(
      appBar: AppBar(title: Text(widget.type.tr())),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await context.push('/admin/form/${widget.type}');
          ref.invalidate(pagedProvider);
        },
        child: const Icon(Icons.add),
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: SearchWithFilter(onSearch: (v) => setState(() => _search = v))),
        Expanded(
          child: PagedListView(
            key: ValueKey(query),
            query: query,
            itemBuilder: (c, j) => Card(
              child: ListTile(
                leading: (j['main_image'] ?? j['image']) != null ? NetImage(j['main_image'] ?? j['image'], size: 48) : null,
                title: Text('${j['name']}'),
                subtitle: Text(_subtitle(j), style: const TextStyle(color: AppColors.textGrey)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                    onPressed: () async {
                      await context.push('/admin/form/${widget.type}?id=${j['id']}');
                      ref.invalidate(pagedProvider);
                    },
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: () => _delete(j)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  String _subtitle(Map<String, dynamic> j) => switch (widget.type) {
        'products' => '${money(j['price'] ?? 0)} · ${j['category']?['name'] ?? ''}',
        'categories' => '${'min_order'.tr()}: ${j['min_order_quantity']} · ${j['products_count'] ?? 0} ${'products'.tr()}',
        _ => '',
      };
}
