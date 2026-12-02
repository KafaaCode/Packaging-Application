import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../notifications/notification_screens.dart';
import 'banner_carousel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final cats = ref.watch(categoriesProvider);
    final name = user?.fullName ?? '';

    return Scaffold(
      body: RefreshIndicator(
        edgeOffset: 120,
        onRefresh: () async {
          ref.invalidate(bannersProvider);
          ref.invalidate(categoriesProvider);
          await ref.read(categoriesProvider.future);
        },
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF7CC4C9), Color(0xFF3F9EA5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 48, height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.22), shape: BoxShape.circle, border: Border.all(color: Colors.white54, width: 1.5)),
                    child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('welcome_to_frip'.tr(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  const NotificationBell(),
                ]),
                const SizedBox(height: 20),
                SearchWithFilter(onSearch: (v) => setState(() => _search = v)),
              ]),
            ),
          ),
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.only(top: 18), child: BannerCarousel())),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text('product_categories'.tr(), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 19)),
            ),
          ),
          cats.when(
            loading: () => const SliverFillRemaining(hasScrollBody: false, child: SizedBox(height: 420, child: ShimmerLoader(grid: true, count: 4))),
            error: (e, _) => SliverFillRemaining(hasScrollBody: false, child: ErrorState(error: e, onRetry: () => ref.invalidate(categoriesProvider))),
            data: (list) {
              final shown = list.where((c) => c.name.toLowerCase().contains(_search.toLowerCase())).toList();
              if (shown.isEmpty) return const SliverFillRemaining(hasScrollBody: false, child: EmptyState());
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (c, i) => _CategoryTile(shown[i]),
                ),
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile(this.c);
  final Category c;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/category/${c.id}?name=${Uri.encodeComponent(c.name)}'),
        child: Container(
          height: 132,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: softShadow(context, strength: 1.3)),
          child: Stack(fit: StackFit.expand, children: [
            NetImage(c.image, radius: 0),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xE60F1E24), Color(0x660F1E24), Colors.transparent], begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd),
              ),
            ),
            PositionedDirectional(
              start: 20, end: 70, top: 0, bottom: 0,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.2)),
                if (c.startingPrice != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.22), borderRadius: BorderRadius.circular(20)),
                    child: Text('from_price'.tr(args: [money(c.startingPrice!)]), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
            ),
            PositionedDirectional(
              end: 16, top: 0, bottom: 0,
              child: Center(
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.9), shape: BoxShape.circle),
                  child: Icon(context.locale.languageCode == 'ar' ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, color: const Color(0xFF3F9EA5), size: 20),
                ),
              ),
            ),
          ]),
        ),
      );
}
