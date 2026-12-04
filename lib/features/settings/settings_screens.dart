import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models.dart';
import '../../core/network/api_client.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'package:dio/dio.dart';

const _languages = {'en': 'English', 'ar': 'العربية', 'nl': 'Nederlands', 'fr': 'Français', 'de': 'Deutsch', 'tr': 'Türkçe'};

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.admin = false});
  final bool admin;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!await confirmDialog(context, 'delete_account_confirm'.tr(), title: 'delete_account'.tr(), icon: Icons.delete_forever_outlined)) return;
    if (!context.mounted) return;
    final password = await _askPassword(context);
    if (password == null || password.isEmpty) return;
    try {
      await ref.read(apiClientProvider).call((d) => d.delete('/profile', data: {'password': password}));
      await ref.read(authProvider.notifier).forceLogout();
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Future<String?> _askPassword(BuildContext context) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('confirm_with_password'.tr()),
        content: TextField(controller: ctrl, obscureText: true, autofocus: true, decoration: InputDecoration(labelText: 'current_password'.tr())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text('cancel'.tr())),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text('confirm'.tr())),
        ],
      ),
    );
  }

  /// GDPR export: fetches everything the server holds about the user and offers it for copying (JSON).
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final data = await ref.read(apiClientProvider).call((d) => d.get('/profile/export'));
      final text = const JsonEncoder.withIndent('  ').convert(data);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('download_my_data'.tr()),
          content: SizedBox(width: double.maxFinite, height: 320, child: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')))),
          actions: [
            TextButton(onPressed: () async { await Clipboard.setData(ClipboardData(text: text)); if (c.mounted) showSnack(c, 'data_copied'.tr()); }, child: Text('copy_json'.tr())),
            TextButton(onPressed: () => Navigator.pop(c), child: Text('close'.tr())),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final dark = Theme.of(context).brightness == Brightness.dark;

    Widget tile(IconData i, String t, {VoidCallback? onTap, Widget? trailing, Color? color}) {
      final c = color ?? AppColors.primaryDark;
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: c.withOpacity(.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(i, color: c, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(t, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: color))),
            trailing ?? Icon(context.locale.languageCode == 'ar' ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: AppColors.textGrey),
          ]),
        ),
      );
    }

    Widget group(String title, List<Widget> rows) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8), child: Text(title, style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.w700, fontSize: 13))),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                for (var n = 0; n < rows.length; n++) ...[
                  if (n > 0) const Divider(indent: 68),
                  rows[n],
                ],
              ]),
            ),
          ]),
        );

    final initial = (user?.fullName ?? '').trim();

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 22, 20, 28),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF7CC4C9), Color(0xFF3F9EA5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: Colors.white54, shape: BoxShape.circle),
              child: CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                backgroundImage: user?.avatar == null ? null : NetworkImage(user!.avatar!),
                child: user?.avatar == null
                    ? Text(initial.isEmpty ? '?' : initial.characters.first.toUpperCase(), style: const TextStyle(color: AppColors.primaryDark, fontSize: 28, fontWeight: FontWeight.w800))
                    : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.fullName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(user?.email ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
                if (user != null && user.companyName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.22), borderRadius: BorderRadius.circular(20)),
                    child: Text(user.companyName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
            ),
          ]),
        ),
        group('account_settings'.tr(), [
          if (!admin) tile(Icons.edit_outlined, 'edit_profile'.tr(), onTap: () => context.push('/edit-profile')),
          tile(Icons.lock_outline_rounded, 'change_password'.tr(), onTap: () => context.push('/change-password')),
          tile(
            Icons.language_rounded,
            'select_language'.tr(),
            trailing: DropdownButton<String>(
              value: context.locale.languageCode,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(16),
              items: [for (final e in _languages.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) async {
                if (v == null) return;
                await context.setLocale(Locale(v));
                ref.read(apiClientProvider).locale = v;
                // Reload localized server data in the new language.
                ref.invalidate(pagedProvider);
                ref.invalidate(categoriesProvider);
                try {
                  await ref.read(apiClientProvider).call((d) => d.put('/profile/locale', data: {'locale': v}));
                } catch (_) {}
              },
            ),
          ),
          tile(
            Icons.dark_mode_outlined,
            'dark_mode'.tr(),
            trailing: Switch(value: dark, onChanged: (v) => ref.read(themeProvider.notifier).setDark(v)),
            onTap: () => ref.read(themeProvider.notifier).setDark(!dark),
          ),
        ]),
        group('more'.tr(), [
          tile(Icons.info_outline_rounded, 'about_us'.tr(), onTap: () => context.push('/page/about')),
          tile(Icons.privacy_tip_outlined, 'privacy_policy'.tr(), onTap: () => context.push('/page/privacy')),
          tile(Icons.description_outlined, 'terms_conditions'.tr(), onTap: () => context.push('/page/terms')),
          tile(Icons.business_outlined, 'company_info'.tr(), onTap: () => context.push('/page/impressum')),
        ]),
        group('', [
          if (!admin) tile(Icons.download_outlined, 'download_my_data'.tr(), onTap: () => _export(context, ref)),
          if (!admin) tile(Icons.delete_forever_outlined, 'delete_account'.tr(), color: AppColors.danger, onTap: () => _delete(context, ref)),
          tile(Icons.logout_rounded, 'logout'.tr(), color: AppColors.danger, onTap: () async {
            final ok = await confirmDialog(context, 'logout_confirm'.tr(), title: 'logout_title'.tr(), confirmLabel: 'logout'.tr(), icon: Icons.logout_rounded);
            if (ok) ref.read(authProvider.notifier).logout();
          }),
        ]),
        const SizedBox(height: 28),
      ]),
    );
  }
}

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final _company = TextEditingController(text: ref.read(authProvider).user?.companyName);
  late final _name = TextEditingController(text: ref.read(authProvider).user?.fullName);
  late final _email = TextEditingController(text: ref.read(authProvider).user?.email);
  File? _avatar;
  bool _loading = false;
  Map<String, String> _errors = {};

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x != null) setState(() => _avatar = File(x.path));
  }

  Future<void> _save() async {
    setState(() { _loading = true; _errors = {}; });
    try {
      final form = FormData.fromMap({
        'company_name': _company.text.trim(), 'full_name': _name.text.trim(), 'email': _email.text.trim(),
        if (_avatar != null) 'avatar': await MultipartFile.fromFile(_avatar!.path),
      });
      // POST alias supports multipart uploads.
      final d = await ref.read(apiClientProvider).call((d) => d.post('/profile', data: form));
      ref.read(authProvider.notifier).setUser(AppUser.fromJson(Map<String, dynamic>.from(d)));
      if (mounted) {
        showSnack(context, 'profile_updated'.tr());
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.fieldErrors);
        if (e.fieldErrors.isEmpty) showSnack(context, errorText(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    return Scaffold(
      appBar: AppBar(title: Text('edit_profile'.tr())),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Center(
          child: Stack(children: [
            CircleAvatar(
              radius: 48,
              backgroundImage: _avatar != null ? FileImage(_avatar!) as ImageProvider : (user?.avatar != null ? NetworkImage(user!.avatar!) : null),
              child: (_avatar == null && user?.avatar == null) ? const Icon(Icons.person, size: 48) : null,
            ),
            PositionedDirectional(
              bottom: 0, end: 0,
              child: InkWell(onTap: _pick, child: const CircleAvatar(radius: 16, backgroundColor: AppColors.primary, child: Icon(Icons.camera_alt, size: 16, color: Colors.white))),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        AppTextField(controller: _company, hint: 'company_name'.tr(), error: _errors['company_name']),
        AppTextField(controller: _name, hint: 'full_name'.tr(), error: _errors['full_name']),
        AppTextField(controller: _email, hint: 'email'.tr(), error: _errors['email'], keyboard: TextInputType.emailAddress),
        const SizedBox(height: 8),
        PrimaryButton(label: 'edit'.tr(), loading: _loading, onPressed: _save),
      ]),
    );
  }
}

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  Map<String, String> _errors = {};

  Future<void> _save() async {
    if (_new.text != _confirm.text) {
      setState(() => _errors = {'password': 'passwords_dont_match'.tr()});
      return;
    }
    setState(() { _loading = true; _errors = {}; });
    try {
      await ref.read(apiClientProvider).call((d) => d.put('/profile/password', data: {
            'current_password': _current.text, 'password': _new.text, 'password_confirmation': _confirm.text,
          }));
      if (mounted) {
        showSnack(context, 'password_changed'.tr());
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.fieldErrors);
        if (e.fieldErrors.isEmpty) showSnack(context, errorText(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reset() async {
    final email = ref.read(authProvider).user?.email;
    try {
      await ref.read(apiClientProvider).call((d) => d.post('/forgot-password', data: {'email': email}));
      if (mounted) showSnack(context, 'reset_link_sent'.tr());
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('change_password'.tr())),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          AppTextField(controller: _current, hint: 'current_password'.tr(), obscure: true, error: _errors['current_password']),
          AppTextField(controller: _new, hint: 'new_password'.tr(), obscure: true, error: _errors['password']),
          AppTextField(controller: _confirm, hint: 'confirm_password'.tr(), obscure: true),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: _reset, child: Text('forgot_reset'.tr())),
          ),
          const SizedBox(height: 8),
          PrimaryButton(label: 'change'.tr(), loading: _loading, onPressed: _save),
        ]),
      );
}

final _pageProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, slug) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/pages/$slug'));
  return Map<String, dynamic>.from(d);
});

class InfoPageScreen extends ConsumerWidget {
  const InfoPageScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_pageProvider(slug));
    return Scaffold(
      appBar: AppBar(title: Text(async.value?['title']?.toString() ?? '')),
      body: AsyncView<Map<String, dynamic>>(
        value: async,
        onRetry: () => ref.invalidate(_pageProvider(slug)),
        // Content is stored as light HTML; strip tags for plain display.
        builder: (p) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(_stripHtml(p['content']?.toString() ?? ''), style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }

  String _stripHtml(String s) => s.replaceAll(RegExp(r'<br\s*/?>|</p>|</li>', caseSensitive: false), '\n').replaceAll(RegExp(r'<[^>]+>'), '').trim();
}
