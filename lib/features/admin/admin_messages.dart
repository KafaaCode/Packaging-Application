import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/paged_list.dart';

class AdminMessagesScreen extends StatelessWidget {
  const AdminMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('all_messages'.tr())),
        body: PagedListView(
          query: const PagedQuery('/admin/messages'),
          itemBuilder: (c, j) {
            final t = Ticket.fromJson(j);
            final name = t.user?.fullName ?? '';
            return Card(
              child: ListTile(
                onTap: () => context.push('/admin/messages/${t.id}'),
                leading: CircleAvatar(backgroundColor: AppColors.primary, backgroundImage: t.user?.avatar == null ? null : NetworkImage(t.user!.avatar!), child: t.user?.avatar == null ? Text(name.isEmpty ? '?' : name[0], style: const TextStyle(color: Colors.white)) : null),
                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(t.lastReply ?? t.content, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  StatusBadge(t.status),
                  if (t.updatedAt != null) Text(DateFormat('d MMM', context.locale.toString()).format(t.updatedAt!), style: const TextStyle(color: AppColors.textGrey, fontSize: 11)),
                ]),
              ),
            );
          },
        ),
      );
}

class AdminThreadScreen extends ConsumerStatefulWidget {
  const AdminThreadScreen({super.key, required this.id});
  final int id;

  @override
  ConsumerState<AdminThreadScreen> createState() => _AdminThreadScreenState();
}

class _AdminThreadScreenState extends ConsumerState<AdminThreadScreen> {
  final _reply = TextEditingController();
  late Future<dynamic> _future = _load();
  bool _sending = false;

  Future<dynamic> _load() => ref.read(apiClientProvider).call((d) => d.get('/admin/messages/${widget.id}'));

  Future<void> _send() async {
    if (_reply.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(apiClientProvider).call((d) => d.post('/admin/messages/${widget.id}/reply', data: {'body': _reply.text.trim()}));
      _reply.clear();
      ref.invalidate(pagedProvider);
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _bubble(String text, bool mine, DateTime? at) => Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
          decoration: BoxDecoration(color: mine ? AppColors.primary : (isDark(context) ? AppColors.dark3 : AppColors.surfaceLight), borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: TextStyle(color: mine ? Colors.white : null)),
            if (at != null) Text(DateFormat('d MMM, HH:mm').format(at), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : AppColors.textGrey)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: FutureBuilder(future: _future, builder: (c, s) => Text(s.hasData ? Ticket.fromJson(Map<String, dynamic>.from(s.data)).user?.fullName ?? '' : ''))),
        body: FutureBuilder(
          future: _future,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done && !snap.hasData) return const ShimmerLoader();
            if (snap.hasError) return ErrorState(error: snap.error!, onRetry: () => setState(() => _future = _load()));
            final t = Ticket.fromJson(Map<String, dynamic>.from(snap.data));
            return Column(children: [
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  Text(t.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _bubble(t.content, false, null),
                  for (final r in t.replies) _bubble(r.body, r.isAdmin, r.at),
                ]),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Expanded(child: TextField(controller: _reply, decoration: InputDecoration(hintText: 'write_reply'.tr()))),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      );
}
