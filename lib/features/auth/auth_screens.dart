import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: FripLogo(width: 280)),
      );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _loading = false;
  Map<String, String> _errors = {};

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _errors = {}; });
    try {
      await ref.read(authProvider.notifier).login(_email.text.trim(), _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errors = e.fieldErrors.isEmpty ? {'email': errorText(e)} : e.fieldErrors);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    final c = TextEditingController(text: _email.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('forgot_password'.tr()),
        content: AppTextField(controller: c, hint: 'email'.tr(), keyboard: TextInputType.emailAddress),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text('cancel'.tr())),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text('send'.tr())),
        ],
      ),
    );
    if (ok == true && mounted) {
      try {
        await ref.read(apiClientProvider).call((d) => d.post('/forgot-password', data: {'email': c.text.trim()}));
        if (mounted) showSnack(context, 'reset_link_sent'.tr());
      } catch (e) {
        if (mounted) showSnack(context, errorText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: FripLogo(width: 220)),
                  const SizedBox(height: 12),
                  Text('lets_get_started'.tr(), textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall),
                  const SizedBox(height: 4),
                  Text('welcome'.tr(), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey)),
                  const SizedBox(height: 28),
                  AppTextField(controller: _email, hint: 'email'.tr(), keyboard: TextInputType.emailAddress, icon: Icons.mail_outline, error: _errors['email'],
                      validator: (v) => (v == null || !v.contains('@')) ? 'invalid_email'.tr() : null),
                  AppTextField(controller: _password, hint: 'password'.tr(), obscure: true, error: _errors['password'],
                      validator: (v) => (v == null || v.isEmpty) ? 'required'.tr() : null),
                  Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: _forgot, child: Text('forgot_password'.tr()))),
                  const SizedBox(height: 8),
                  PrimaryButton(label: 'login'.tr(), loading: _loading, onPressed: _submit),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('no_account'.tr(), style: const TextStyle(color: AppColors.textGrey)),
                    TextButton(onPressed: () => context.go('/signup'), child: Text('sign_up'.tr())),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      );
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _company = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _terms = false, _loading = false;
  Map<String, String> _errors = {};

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_terms) {
      showSnack(context, 'accept_terms_required'.tr(), error: true);
      return;
    }
    setState(() { _loading = true; _errors = {}; });
    try {
      await ref.read(authProvider.notifier).register({
        'company_name': _company.text.trim(), 'full_name': _name.text.trim(), 'email': _email.text.trim(),
        'password': _password.text, 'accept_terms': true,
      });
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

    return Scaffold(
      appBar: AppBar(title: Text('sign_up'.tr()), leading: BackButton(onPressed: () => context.go('/login'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(controller: _company, hint: 'company_name'.tr(), error: _errors['company_name'], validator: _req),
              AppTextField(controller: _name, hint: 'full_name'.tr(), error: _errors['full_name'], validator: _req),
              AppTextField(controller: _email, hint: 'email'.tr(), keyboard: TextInputType.emailAddress, error: _errors['email'],
                  validator: (v) => (v == null || !v.contains('@')) ? 'invalid_email'.tr() : null),
              AppTextField(controller: _password, hint: 'strong_password'.tr(), obscure: true, error: _errors['password'],
                  validator: (v) => (v == null || v.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) ? 'password_rule'.tr() : null),
              Row(children: [
                Checkbox(value: _terms, activeColor: AppColors.primary, onChanged: (v) => setState(() => _terms = v ?? false)),
                Expanded(
                  child: Wrap(children: [
                    Text('i_accept'.tr()),
                    GestureDetector(
                      onTap: () => context.push('/page/terms'),
                      child: Text(' ${'terms_conditions'.tr()}', style: const TextStyle(color: AppColors.primary, decoration: TextDecoration.underline)),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              PrimaryButton(label: 'register'.tr(), loading: _loading, onPressed: _submit),
            ]),
          ),
        ),
      ),
    );
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'required'.tr() : null;
}
