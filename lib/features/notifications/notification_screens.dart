import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

class AppNotice {
  AppNotice.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        type = j['type']?.toString() ?? '',
        title = j['title']?.toString() ?? '',
        body = j['body']?.toString() ?? '',
        orderId = j['order_id'] as int?,
        supportId = j['support_id'] as int?,
        read = j['read'] == true,
        createdAt = DateTime.tryParse(j['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now();
  final String id, type, title, body;
  final int? orderId, supportId;
  final bool read;
  final DateTime createdAt;
}

typedef NoticeList = ({List<AppNotice> items, int unread});

Future<NoticeList> _fetch(Ref ref) async {
  final r = await ref.read(apiClientProvider).callPaged((d) => d.get('/notifications'));
  return (
    items: (r.data as List).map((e) => AppNotice.fromJson(Map<String, dynamic>.from(e))).toList(),
    unread: (r.meta['unread'] as num?)?.toInt() ?? 0,
  );
}

final notificationsProvider = FutureProvider.autoDispose<NoticeList>((ref) => _fetch(ref));

/// Unread counter that polls the inbox while the app is open (no push service is configured yet).
class UnreadState {
  const UnreadState({this.count = 0, this.newest, this.fresh = false});
  final int count;
  final String? newest;

  /// True when this refresh brought something new, so the UI can pop a toast once.
  final bool fresh;
}

class UnreadNotifier extends StateNotifier<UnreadState> {
  UnreadNotifier(this.ref, bool active) : super(const UnreadState()) {
    if (!active) return;
    refresh(initial: true);
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => refresh());
  }
  final Ref ref;
  Timer? _timer;

  Future<void> refresh({bool initial = false}) async {
    try {
      final r = await _fetch(ref);
      if (!mounted) return;
      final firstUnread = r.items.where((n) => !n.read).firstOrNull;
      state = UnreadState(count: r.unread, newest: firstUnread?.title, fresh: !initial && r.unread > state.count);
    } catch (_) {
      // Offline or expired token: keep the last known count.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final unreadProvider = StateNotifierProvider<UnreadNotifier, UnreadState>((ref) {
  final user = ref.watch(authProvider.select((s) => s.user?.id));
  return UnreadNotifier(ref, user != null);
});

/// Bell with unread badge; pops a toast when a new notification arrives.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.light = true});
  final bool light;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<UnreadState>(unreadProvider, (_, next) {
      if (next.fresh && next.newest != null) showToast(context, next.newest!, type: ToastType.info);
    });
    final count = ref.watch(unreadProvider).count;

    return InkWell(
      onTap: () async {
        await context.push('/notifications');
        ref.read(unreadProvider.notifier).refresh(initial: true);
      },
      customBorder: const CircleBorder(),
      child: Container(
        width: 46, height: 46,
        decoration: BoxDecoration(color: light ? Colors.white.withOpacity(.22) : AppColors.primary.withOpacity(.12), shape: BoxShape.circle),
        child: Center(
          child: Badge(
            isLabelVisible: count > 0,
            label: Text(count > 99 ? '99+' : '$count'),
            backgroundColor: AppColors.danger,
            child: Icon(count > 0 ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, color: light ? Colors.white : AppColors.primaryDark),
          ),
        ),
      ),
    );
  }
}

({IconData icon, Color color}) _style(String type) => switch (type) {
      'order_placed' => (icon: Icons.receipt_long_rounded, color: AppColors.primaryDark),
      'new_order' => (icon: Icons.shopping_bag_rounded, color: AppColors.primaryDark),
      'order_status' => (icon: Icons.local_shipping_rounded, color: const Color(0xFF6C63FF)),
      'order_paid' => (icon: Icons.payments_rounded, color: AppColors.success),
      'support_reply' || 'new_support' => (icon: Icons.support_agent_rounded, color: const Color(0xFFE08A00)),
      'broadcast' => (icon: Icons.campaign_rounded, color: const Color(0xFFE5383B)),
      _ => (icon: Icons.notifications_rounded, color: AppColors.primaryDark),
    };

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just_now'.tr();
  if (d.inHours < 1) return 'min_ago'.tr(args: ['${d.inMinutes}']);
  if (d.inDays < 1) return 'h_ago'.tr(args: ['${d.inHours}']);
  if (d.inDays < 7) return 'd_ago'.tr(args: ['${d.inDays}']);
  return DateFormat.yMMMd().format(t);
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, AppNotice n, bool admin) async {
    if (!n.read) {
      await ref.read(apiClientProvider).call((d) => d.post('/notifications/${n.id}/read')).catchError((_) => null);
      ref.invalidate(notificationsProvider);
    }
    if (!context.mounted) return;
    if (n.orderId != null) {
      context.push(admin ? '/admin/orders/${n.orderId}' : '/orders/${n.orderId}');
    } else if (n.supportId != null) {
      context.push(admin ? '/admin/messages/${n.supportId}' : '/support');
    }
  }

  Future<void> _readAll(WidgetRef ref) async {
    await ref.read(apiClientProvider).call((d) => d.post('/notifications/read-all'));
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(authProvider).user?.isAdmin ?? false;
    final data = ref.watch(notificationsProvider);
    final dark = isDark(context);
    final hasUnread = (data.value?.unread ?? 0) > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('notifications'.tr()),
        actions: [
          if (hasUnread) TextButton.icon(onPressed: () => _readAll(ref), icon: const Icon(Icons.done_all_rounded, size: 20), label: Text('mark_all_read'.tr())),
        ],
      ),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () async {
                if (await context.push<bool>('/admin/broadcast') == true) ref.invalidate(notificationsProvider);
              },
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.campaign_rounded),
              label: Text('send_to_all'.tr()),
            )
          : null,
      body: AsyncView<NoticeList>(
        value: data,
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (r) {
          if (r.items.isEmpty) {
            return EmptyState(message: 'no_notifications'.tr(), icon: Icons.notifications_off_outlined);
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsProvider);
              await ref.read(notificationsProvider.future);
            },
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(16, 8, 16, admin ? 90 : 24),
              itemCount: r.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (c, i) {
                final n = r.items[i];
                final s = _style(n.type);
                return SurfaceCard(
                  onTap: () => _open(c, ref, n, admin),
                  color: !n.read ? Color.alphaBlend(AppColors.primary.withOpacity(dark ? .16 : .09), dark ? AppColors.dark2 : Colors.white) : null,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(color: s.color.withOpacity(.14), borderRadius: BorderRadius.circular(14)),
                      child: Icon(s.icon, color: s.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w800, fontSize: 15))),
                          if (!n.read) Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle)),
                        ]),
                        if (n.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(n.body, style: const TextStyle(color: AppColors.textGrey, fontSize: 13.5, height: 1.4))),
                        const SizedBox(height: 6),
                        Text(_ago(n.createdAt), style: TextStyle(color: AppColors.textGrey.withOpacity(.8), fontSize: 12)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Admin: send a general notification to every customer.
class AdminBroadcastScreen extends ConsumerStatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  ConsumerState<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends ConsumerState<AdminBroadcastScreen> {
  final _titleEn = TextEditingController(), _titleAr = TextEditingController();
  final _bodyEn = TextEditingController(), _bodyAr = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    if (_titleEn.text.trim().isEmpty || _bodyEn.text.trim().isEmpty) {
      showSnack(context, 'broadcast_required'.tr(), error: true);
      return;
    }
    if (!await confirmDialog(context, 'broadcast_confirm'.tr(), title: 'send_to_all'.tr(), confirmLabel: 'send'.tr(), icon: Icons.campaign_rounded)) return;
    setState(() => _sending = true);
    try {
      final d = await ref.read(apiClientProvider).call((d) => d.post('/admin/notifications/broadcast', data: {
            'title': {'en': _titleEn.text.trim(), 'ar': _titleAr.text.trim()},
            'body': {'en': _bodyEn.text.trim(), 'ar': _bodyAr.text.trim()},
          }));
      if (!mounted) return;
      showSnack(context, 'broadcast_sent'.tr(args: ['${d['sent_count']}']));
      context.pop(true);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('send_to_all'.tr())),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SectionTitle('English'),
          AppTextField(controller: _titleEn, hint: 'notif_title'.tr(), icon: Icons.title_rounded),
          AppTextField(controller: _bodyEn, hint: 'notif_message'.tr(), maxLines: 4),
          const SizedBox(height: 8),
          SectionTitle('العربية'),
          AppTextField(controller: _titleAr, hint: 'notif_title'.tr(), icon: Icons.title_rounded),
          AppTextField(controller: _bodyAr, hint: 'notif_message'.tr(), maxLines: 4),
          const SizedBox(height: 8),
          Text('broadcast_hint'.tr(), style: const TextStyle(color: AppColors.textGrey, fontSize: 12.5)),
          const SizedBox(height: 16),
          PrimaryButton(label: 'send'.tr(), icon: Icons.send_rounded, loading: _sending, onPressed: _send),
        ]),
      );
}
