import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../network/api_client.dart';
import '../theme/app_colors.dart';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Brand logo. The artwork has dark text, so in dark mode it sits on a white rounded card.
class FripLogo extends StatelessWidget {
  const FripLogo({super.key, this.width = 220});
  final double width;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset('assets/images/logo.png', width: width, fit: BoxFit.contain);
    if (!isDark(context)) return img;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: img,
    );
  }
}

/// Turns any error into a localized message.
String errorText(Object e) {
  if (e is ApiException) {
    if (e.message == 'network_error' || e.message == 'unknown_error') return e.message.tr();
    return e.message;
  }
  return 'unknown_error'.tr();
}

String money(num v) => NumberFormat.currency(symbol: '€', decimalDigits: 2).format(v);

List<BoxShadow> softShadow(BuildContext c, {double strength = 1}) => isDark(c)
    ? const []
    : [BoxShadow(color: const Color(0xFF1D3A4A).withOpacity(.07 * strength), blurRadius: 22, offset: const Offset(0, 8))];

// ───────────────────────── Toasts ─────────────────────────

enum ToastType { success, error, info }

OverlayEntry? _activeToast;

/// Back-compat helper used across the app: green on success, red on error.
void showSnack(BuildContext c, String msg, {bool error = false}) => showToast(c, msg, type: error ? ToastType.error : ToastType.success);

void showToast(BuildContext c, String msg, {ToastType type = ToastType.info}) {
  final overlay = Overlay.maybeOf(c, rootOverlay: true);
  if (overlay == null) return;
  _activeToast?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: msg,
      type: type,
      onClosed: () {
        entry.remove();
        if (_activeToast == entry) _activeToast = null;
      },
    ),
  );
  _activeToast = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.type, required this.onClosed});
  final String message;
  final ToastType type;
  final VoidCallback onClosed;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), reverseDuration: const Duration(milliseconds: 220));
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl.forward();
    _timer = Timer(const Duration(milliseconds: 3200), _close);
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    await _ctrl.reverse();
    widget.onClosed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final (icon, color) = switch (widget.type) {
      ToastType.success => (Icons.check_rounded, AppColors.success),
      ToastType.error => (Icons.error_outline_rounded, AppColors.danger),
      ToastType.info => (Icons.info_outline_rounded, AppColors.primaryDark),
    };
    final curve = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);

    return Positioned(
      top: 0, left: 0, right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.4), end: Offset.zero).animate(curve),
            child: FadeTransition(
              opacity: _ctrl,
              child: GestureDetector(
                onTap: _close,
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) < 0) _close();
                },
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                    decoration: BoxDecoration(
                      color: dark ? AppColors.dark3 : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: color.withOpacity(.35)),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .4 : .14), blurRadius: 24, offset: const Offset(0, 10))],
                    ),
                    child: Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(color: color.withOpacity(.14), shape: BoxShape.circle),
                        child: Icon(icon, color: color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(widget.message, maxLines: 3, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: dark ? AppColors.lightAlt : AppColors.textDark, fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.3)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Dialogs & sheets ─────────────────────────

/// Confirmation dialog with an icon, title and two clear actions.
Future<bool> confirmDialog(
  BuildContext context,
  String message, {
  String? title,
  String? confirmLabel,
  IconData icon = Icons.delete_outline_rounded,
  bool destructive = true,
}) async {
  final color = destructive ? AppColors.danger : AppColors.primaryDark;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: color.withOpacity(.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 34),
          ),
          const SizedBox(height: 18),
          if (title != null) ...[
            Text(title, textAlign: TextAlign.center, style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 19)),
            const SizedBox(height: 8),
          ],
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey, fontSize: 14.5, height: 1.45)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => Navigator.pop(c, false), child: Text('cancel'.tr()))),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: color, minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.pop(c, true),
                child: Text(confirmLabel ?? 'confirm'.tr()),
              ),
            ),
          ]),
        ]),
      ),
    ),
  );
  return r ?? false;
}

class SheetOption<T> {
  const SheetOption(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Bottom-sheet single-choice picker (sorting, filters, status…). Returns null when dismissed.
Future<T?> showOptionSheet<T>(BuildContext context, {required String title, required List<SheetOption<T>> options, T? selected}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(title, style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pop(c, o.value),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: o.value == selected ? AppColors.primary.withOpacity(.12) : null,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: o.value == selected ? AppColors.primary : (isDark(c) ? AppColors.dark3 : AppColors.borderLight)),
                  ),
                  child: Row(children: [
                    if (o.icon != null) ...[Icon(o.icon, size: 20, color: o.value == selected ? AppColors.primaryDark : AppColors.textGrey), const SizedBox(width: 12)],
                    Expanded(child: Text(o.label, style: TextStyle(fontWeight: FontWeight.w600, color: o.value == selected ? AppColors.primaryDark : null))),
                    if (o.value == selected) const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    ),
  );
}

// ───────────────────────── Building blocks ─────────────────────────

/// Rounded surface with a soft shadow; the base for most cards.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.radius = 20, this.margin, this.color});
  final Color? color;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? (dark ? AppColors.dark2 : Colors.white),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: dark ? AppColors.dark3 : AppColors.borderLight),
        boxShadow: softShadow(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 18))),
          if (trailing != null) trailing!,
        ]),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, this.onPressed, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ]),
      );
}

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key, required this.controller, required this.hint, this.obscure = false, this.icon, this.error,
    this.keyboard, this.maxLines = 1, this.validator, this.readOnly = false,
  });
  final TextEditingController controller;
  final String hint;
  final bool obscure, readOnly;
  final IconData? icon;
  final String? error;
  final TextInputType? keyboard;
  final int maxLines;
  final String? Function(String?)? validator;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboard,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          readOnly: widget.readOnly,
          validator: widget.validator,
          decoration: InputDecoration(
            hintText: widget.hint,
            errorText: widget.error,
            prefixIcon: widget.icon != null ? Icon(widget.icon, color: AppColors.textGrey, size: 22) : null,
            suffixIcon: widget.obscure
                ? IconButton(icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.textGrey), onPressed: () => setState(() => _hidden = !_hidden))
                : null,
          ),
        ),
      );
}

/// Dropdown styled like the input fields.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({super.key, required this.hint, required this.items, required this.value, required this.onChanged, this.error});
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<T>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textGrey),
          items: items,
          onChanged: onChanged,
          hint: Text(hint, style: const TextStyle(color: AppColors.textGrey)),
          decoration: InputDecoration(errorText: error),
        ),
      );
}

class SearchWithFilter extends StatefulWidget {
  const SearchWithFilter({super.key, required this.onSearch, this.onFilter, this.filterActive = false});
  final ValueChanged<String> onSearch;
  final VoidCallback? onFilter;
  final bool filterActive;

  @override
  State<SearchWithFilter> createState() => _SearchWithFilterState();
}

class _SearchWithFilterState extends State<SearchWithFilter> {
  final _c = TextEditingController();
  DateTime _last = DateTime.now();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), boxShadow: softShadow(context, strength: .7)),
            child: TextField(
              controller: _c,
              onChanged: (v) {
                // Debounce typing so we don't hit the API on every keystroke.
                final t = _last = DateTime.now();
                Future.delayed(const Duration(milliseconds: 450), () {
                  if (t == _last && mounted) widget.onSearch(v.trim());
                });
              },
              decoration: InputDecoration(hintText: 'search'.tr(), prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textGrey)),
            ),
          ),
        ),
        if (widget.onFilter != null) ...[
          const SizedBox(width: 10),
          InkWell(
            onTap: widget.onFilter,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 54, width: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.gradPrimary, begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(.35), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Stack(alignment: Alignment.center, children: [
                const Icon(Icons.tune_rounded, color: Colors.white),
                if (widget.filterActive) Positioned(top: 12, right: 12, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.primaryDark, width: 1.5)))),
              ]),
            ),
          ),
        ],
      ]);
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.status(status);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text('status_$status'.tr(), style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.title, required this.count, required this.colors, required this.onTap});
  final String title;
  final int count;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        width: 170,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: colors.last.withOpacity(.35), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Stack(children: [
          Positioned(right: -24, top: -24, child: Container(width: 90, height: 90, decoration: BoxDecoration(color: Colors.white.withOpacity(.14), shape: BoxShape.circle))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('$count', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(height: 10),
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text('see_all'.tr(), style: TextStyle(color: colors.last, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ]),
      );
}

class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.radius = 8, this.size});
  final String? url;
  final BoxFit fit;
  final double radius;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size, height: size,
      color: isDark(context) ? AppColors.dark3 : const Color(0xFFEEF3F6),
      child: Icon(Icons.inventory_2_outlined, color: AppColors.textGrey.withOpacity(.7), size: size == null ? 32 : size! * .4),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? placeholder
          : CachedNetworkImage(imageUrl: url!, fit: fit, width: size, height: size, fadeInDuration: const Duration(milliseconds: 220), placeholder: (_, __) => placeholder, errorWidget: (_, __, ___) => placeholder),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.message, this.icon = Icons.inbox_outlined, this.actionLabel, this.onAction});
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 112, height: 112,
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(.12), shape: BoxShape.circle),
              child: Container(
                margin: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(.16), shape: BoxShape.circle),
                child: Icon(icon, size: 44, color: AppColors.primaryDark),
              ),
            ),
            const SizedBox(height: 20),
            Text(message ?? 'nothing_here'.tr(), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.textGrey, fontWeight: FontWeight.w600, fontSize: 16), textAlign: TextAlign.center),
            if (onAction != null) ...[
              const SizedBox(height: 20),
              SizedBox(width: 220, child: PrimaryButton(label: actionLabel ?? 'retry'.tr(), onPressed: onAction)),
            ],
          ]),
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 96, height: 96,
              decoration: BoxDecoration(color: AppColors.danger.withOpacity(.1), shape: BoxShape.circle),
              child: const Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.danger),
            ),
            const SizedBox(height: 18),
            Text(errorText(error), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey, fontSize: 15)),
            const SizedBox(height: 18),
            SizedBox(width: 180, child: PrimaryButton(label: 'retry'.tr(), icon: Icons.refresh_rounded, onPressed: onRetry)),
          ]),
        ),
      );
}

class ShimmerLoader extends StatelessWidget {
  const ShimmerLoader({super.key, this.count = 6, this.height = 96, this.grid = false});
  final int count;
  final double height;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final box = Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)));
    return Shimmer.fromColors(
      baseColor: dark ? AppColors.dark2 : const Color(0xFFE6EBF0),
      highlightColor: dark ? AppColors.dark3 : const Color(0xFFF7F9FB),
      child: grid
          ? GridView.count(crossAxisCount: 2, padding: const EdgeInsets.all(16), mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: .8, physics: const NeverScrollableScrollPhysics(), children: List.generate(count, (_) => box))
          : ListView.separated(padding: const EdgeInsets.all(16), physics: const NeverScrollableScrollPhysics(), itemCount: count, separatorBuilder: (_, __) => const SizedBox(height: 14), itemBuilder: (_, __) => SizedBox(height: height, child: box)),
    );
  }
}

/// Renders an AsyncValue with shimmer / error-with-retry / data.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.onRetry, required this.builder, this.grid = false});
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final bool grid;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => ShimmerLoader(grid: grid),
        error: (e, _) => ErrorState(error: e, onRetry: onRetry),
      );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.number, required this.date, required this.status, required this.onDetails, this.onDelete, this.subtitle, this.total, this.itemsCount});
  final String number, status;
  final String? subtitle;
  final DateTime? date;
  final double? total;
  final int? itemsCount;
  final VoidCallback onDetails;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.status(status);
    final dateText = date == null ? '' : DateFormat('d MMM y · h:mm a', context.locale.toString()).format(date!);
    return SurfaceCard(
      onTap: onDetails,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.receipt_long_rounded, color: fg, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(number, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 3),
              Text(dateText, style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
            ]),
          ),
          StatusBadge(status),
        ]),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.storefront_outlined, size: 17, color: AppColors.textGrey),
            const SizedBox(width: 6),
            Expanded(child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall)),
          ]),
        ],
        const SizedBox(height: 14),
        Divider(color: isDark(context) ? AppColors.dark3 : AppColors.borderLight),
        const SizedBox(height: 12),
        Row(children: [
          if (itemsCount != null && itemsCount! > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.inventory_2_outlined, size: 15, color: AppColors.primaryDark),
                const SizedBox(width: 5),
                Text('items_count'.tr(args: ['$itemsCount']), style: const TextStyle(color: AppColors.primaryDark, fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
            ),
          if (total != null) ...[
            const SizedBox(width: 12),
            Text(money(total!), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 16)),
          ],
          const Spacer(),
          if (onDelete != null)
            IconButton(visualDensity: VisualDensity.compact, onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger))
          else
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('view_details'.tr(), style: const TextStyle(color: AppColors.primaryDark, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(width: 2),
              Icon(context.locale.languageCode == 'ar' ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: AppColors.primaryDark),
            ]),
        ]),
      ]),
    );
  }
}


/// Red "-15%" pill shown on discounted products.
class DiscountBadge extends StatelessWidget {
  const DiscountBadge(this.percent, {super.key});
  final double percent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFE5383B)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('off'.tr(args: [percent.toStringAsFixed(percent % 1 == 0 ? 0 : 1)]), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

/// Unit price; when discounted shows the new price with the old one struck through.
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.price, required this.finalPrice, this.size = 16});
  final double price, finalPrice;
  final double size;

  @override
  Widget build(BuildContext context) {
    final discounted = finalPrice < price;
    final main = Text(money(finalPrice), style: TextStyle(color: discounted ? AppColors.danger : AppColors.primaryDark, fontWeight: FontWeight.w800, fontSize: size, height: 1.1));
    if (!discounted) return main;
    return Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 6, children: [
      main,
      Text(money(price), style: TextStyle(color: AppColors.textGrey, fontSize: size * .68, decoration: TextDecoration.lineThrough, height: 1.1)),
    ]);
  }
}
