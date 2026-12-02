import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  bool _loading = false;
  int _reload = 0;

  Future<void> _send() async {
    if (_title.text.trim().isEmpty || _content.text.trim().isEmpty) {
      showSnack(context, 'required'.tr(), error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(apiClientProvider).call((d) => d.post('/support', data: {'title': _title.text.trim(), 'content': _content.text.trim()}));
      _title.clear();
      _content.clear();
      if (mounted) {
        showSnack(context, 'message_sent'.tr());
        setState(() => _reload++);
      }
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text('technical_support'.tr())),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('send_inquiry'.tr(), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        AppTextField(controller: _title, hint: 'message_title'.tr()),
        AppTextField(controller: _content, hint: 'content'.tr(), maxLines: 5),
        PrimaryButton(label: 'send'.tr(), loading: _loading, onPressed: _send),
        const SizedBox(height: 24),
        Text('contact_social'.tr(), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _social(Icons.chat, 'WhatsApp', const Color(0xFF25D366), () => _open(s?['contact_whatsapp'] == null ? null : 'https://wa.me/${s!['contact_whatsapp']}')),
          _social(Icons.send, 'Telegram', const Color(0xFF229ED9), () => _open(s?['social_telegram'])),
          _social(Icons.facebook, 'Facebook', const Color(0xFF1877F2), () => _open(s?['social_facebook'])),
        ]),
        const SizedBox(height: 24),
        Text('my_tickets'.tr(), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        // Embedded paginated list (non-scrolling parent) – a few latest tickets.
        _Tickets(key: ValueKey(_reload)),
      ]),
    );
  }

  Widget _social(IconData i, String label, Color c, VoidCallback f) => InkWell(
        onTap: f,
        child: Column(children: [
          CircleAvatar(radius: 26, backgroundColor: c, child: Icon(i, color: Colors.white)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ]),
      );
}

class _Tickets extends ConsumerWidget {
  const _Tickets({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pagedProvider(const PagedQuery('/support')));
    if (state.items.isEmpty) {
      if (state.loading) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
      if (state.error != null) return ErrorState(error: state.error!, onRetry: ref.read(pagedProvider(const PagedQuery('/support')).notifier).refresh);
      return const SizedBox(height: 120, child: EmptyState());
    }
    return Column(children: [
      for (final j in state.items)
        Builder(builder: (c) {
          final t = Ticket.fromJson(j);
          return Card(
            child: ExpansionTile(
              title: Text(t.title),
              subtitle: StatusBadgeRow(t.status),
              childrenPadding: const EdgeInsets.all(12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.content),
                for (final r in t.replies)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: r.isAdmin ? AppColors.primary.withOpacity(.15) : null, borderRadius: BorderRadius.circular(8)),
                    child: Text('${r.isAdmin ? '${'support_team'.tr()}: ' : ''}${r.body}'),
                  ),
              ],
            ),
          );
        }),
    ]);
  }
}

class StatusBadgeRow extends StatelessWidget {
  const StatusBadgeRow(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) => Align(alignment: AlignmentDirectional.centerStart, child: StatusBadge(status));
}
