import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'common.dart';

/// Paginated list/grid with shimmer, pull-to-refresh, infinite scroll, empty and error states.
class PagedListView extends ConsumerStatefulWidget {
  const PagedListView({
    super.key, required this.query, required this.itemBuilder, this.grid = false,
    this.emptyMessage, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 16), this.aspectRatio = .78,
  });
  final PagedQuery query;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;
  final bool grid;
  final String? emptyMessage;
  final EdgeInsets padding;
  final double aspectRatio;

  @override
  ConsumerState<PagedListView> createState() => _PagedListViewState();
}

class _PagedListViewState extends ConsumerState<PagedListView> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        ref.read(pagedProvider(widget.query).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pagedProvider(widget.query));
    final notifier = ref.read(pagedProvider(widget.query).notifier);

    if (state.items.isEmpty) {
      if (state.loading) return ShimmerLoader(grid: widget.grid);
      if (state.error != null) return ErrorState(error: state.error!, onRetry: notifier.refresh);
      return RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(children: [SizedBox(height: 300, child: EmptyState(message: widget.emptyMessage))]),
      );
    }

    final footer = state.loading ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())) : const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: widget.grid
          ? CustomScrollView(controller: _scroll, physics: const AlwaysScrollableScrollPhysics(), slivers: [
              SliverPadding(
                padding: widget.padding,
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: widget.aspectRatio),
                  delegate: SliverChildBuilderDelegate((c, i) => widget.itemBuilder(c, state.items[i]), childCount: state.items.length),
                ),
              ),
              SliverToBoxAdapter(child: footer),
            ])
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: widget.padding,
              itemCount: state.items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (c, i) => i == state.items.length ? footer : widget.itemBuilder(c, state.items[i]),
            ),
    );
  }
}
