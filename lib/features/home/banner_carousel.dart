import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Image-only promo carousel: peeking neighbours, auto-advance, animated dots.
class BannerCarousel extends ConsumerStatefulWidget {
  const BannerCarousel({super.key});

  @override
  ConsumerState<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<BannerCarousel> {
  final _controller = PageController(viewportFraction: .88);
  Timer? _timer;
  int _page = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _count < 2 || !_controller.hasClients) return;
      _controller.animateToPage((_page + 1) % _count, duration: const Duration(milliseconds: 550), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = ref.watch(bannersProvider).value ?? const <String>[];
    _count = banners.length;
    if (banners.isEmpty) return const SizedBox.shrink();

    return Column(children: [
      AspectRatio(
        aspectRatio: 16 / 8.2,
        child: PageView.builder(
          controller: _controller,
          itemCount: banners.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              var t = 0.0;
              if (_controller.position.haveDimensions) t = ((_controller.page ?? _page.toDouble()) - i).abs().clamp(0.0, 1.0);
              return Transform.scale(scale: 1 - t * .06, child: child);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: softShadow(context, strength: 1.4)),
                child: NetImage(banners[i], radius: 0),
              ),
            ),
          ),
        ),
      ),
      if (banners.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < banners.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 22 : 7, height: 7,
                decoration: BoxDecoration(color: i == _page ? AppColors.primary : AppColors.textGrey.withOpacity(.35), borderRadius: BorderRadius.circular(8)),
              ),
          ]),
        ),
    ]);
  }
}
