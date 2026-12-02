import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models.dart';
import '../../core/network/api_client.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'admin_home.dart';

const _langs = ['en', 'ar', 'nl', 'fr', 'tr'];

/// One text field with a language switcher (en/ar/nl/fr/tr) for translatable values.
class TranslatedFields {
  TranslatedFields([Map<String, String> initial = const {}]) {
    for (final l in _langs) {
      controllers[l] = TextEditingController(text: initial[l] ?? '');
    }
  }
  final controllers = <String, TextEditingController>{};
  Map<String, String> get values => {for (final e in controllers.entries) if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim()};
}

class TranslatedInput extends StatefulWidget {
  const TranslatedInput({super.key, required this.label, required this.fields, this.maxLines = 1, this.error});
  final String label;
  final TranslatedFields fields;
  final int maxLines;
  final String? error;

  @override
  State<TranslatedInput> createState() => _TranslatedInputState();
}

class _TranslatedInputState extends State<TranslatedInput> {
  String _lang = 'en';

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(widget.label, style: const TextStyle(color: AppColors.textGrey)),
            const Spacer(),
            for (final l in _langs)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: ChoiceChip(
                  label: Text(l.toUpperCase(), style: TextStyle(fontSize: 11, color: _lang == l ? Colors.white : null)),
                  selected: _lang == l,
                  selectedColor: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _lang = l),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey(_lang),
            controller: widget.fields.controllers[_lang],
            maxLines: widget.maxLines,
            textDirection: _lang == 'ar' ? ui.TextDirection.rtl : null,
            decoration: InputDecoration(hintText: widget.label, errorText: _lang == 'en' ? widget.error : null),
          ),
        ]),
      );
}

class ImagePickerField extends StatelessWidget {
  const ImagePickerField({super.key, required this.label, required this.file, required this.url, required this.onPick});
  final String label;
  final File? file;
  final String? url;
  final ValueChanged<File> onPick;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: () async {
            final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
            if (x != null) onPick(File(x.path));
          },
          child: Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(color: isDark(context) ? AppColors.dark3 : AppColors.surfaceLight, borderRadius: BorderRadius.circular(8)),
            child: file != null
                ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(file!, fit: BoxFit.cover))
                : (url != null
                    ? NetImage(url)
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_photo_alternate_outlined, size: 36, color: AppColors.textGrey), Text(label, style: const TextStyle(color: AppColors.textGrey))])),
          ),
        ),
      );
}

/// Add / edit form for categories and products.
class AdminFormScreen extends ConsumerStatefulWidget {
  const AdminFormScreen({super.key, required this.type, this.id});
  final String type;
  final int? id;

  @override
  ConsumerState<AdminFormScreen> createState() => _AdminFormScreenState();
}

class _AdminFormScreenState extends ConsumerState<AdminFormScreen> {
  final _name = TranslatedFields();
  final _desc = TranslatedFields();
  final _short = TranslatedFields();
  final _price = TextEditingController();
  final _discount = TextEditingController();
  final _minQty = TextEditingController(text: '1');

  File? _image;
  final List<File> _gallery = [];
  String? _imageUrl;
  int? _categoryId;
  bool _loading = true, _saving = false;
  Object? _loadError;
  Map<String, String> _errors = {};

  String get type => widget.type;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() { _loading = true; _loadError = null; });
    try {
      if (widget.id != null) {
        final d = Map<String, dynamic>.from(await ref.read(apiClientProvider).call((d) => d.get('/admin/$type/${widget.id}')));
        switch (type) {
          case 'categories':
            final c = Category.fromJson(d);
            _fill(_name, c.nameTr);
            _fill(_desc, c.descTr);
            _price.text = c.startingPrice?.toString() ?? '';
            _minQty.text = '${c.minOrder}';
            _imageUrl = c.image;
          case 'products':
            final p = Product.fromJson(d);
            _fill(_name, p.nameTr);
            _fill(_short, p.shortTr);
            _fill(_desc, p.descTr);
            _price.text = '${p.price}';
            _discount.text = p.discountPercent == null ? '' : '${p.discountPercent}';
            _minQty.text = '${p.minOrder}';
            _imageUrl = p.mainImage;
            _categoryId = p.categoryId;
        }
      }
      if (type == 'products') await ref.read(categoriesProvider.future);
    } catch (e) {
      _loadError = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _fill(TranslatedFields f, Map<String, String> v) {
    v.forEach((k, x) => f.controllers[k]?.text = x);
  }

  Future<void> _save() async {
    if (_name.values['en'] == null) {
      setState(() => _errors = {'name.en': 'required'.tr()});
      return;
    }
    setState(() { _saving = true; _errors = {}; });
    try {
      final map = <String, dynamic>{'name': _name.values, 'is_active': 1};
      switch (type) {
        case 'categories':
          map.addAll({'description': _desc.values, 'min_order_quantity': _minQty.text, if (_price.text.isNotEmpty) 'starting_price': _price.text});
        case 'products':
          map.addAll({
            'short_title': _short.values, 'description': _desc.values, 'price': _price.text, 'discount_percent': _discount.text.trim().isEmpty ? null : _discount.text.trim(), 'min_order_quantity': _minQty.text,
            'category_id': _categoryId,
          });
          if (_image != null) map['main_image'] = await MultipartFile.fromFile(_image!.path);
          if (_gallery.isNotEmpty) map['images'] = [for (final f in _gallery) await MultipartFile.fromFile(f.path)];
      }
      if (type != 'products' && _image != null) map['image'] = await MultipartFile.fromFile(_image!.path);

      final form = FormData.fromMap(map, ListFormat.multiCompatible);
      final path = widget.id == null ? '/admin/$type' : '/admin/$type/${widget.id}';
      await ref.read(apiClientProvider).call((d) => d.post(path, data: form));
      ref.invalidate(categoriesProvider);
      ref.invalidate(adminDashboardProvider);
      if (mounted) {
        showSnack(context, 'saved'.tr());
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.fieldErrors);
        showSnack(context, e.fieldErrors.isEmpty ? errorText(e) : e.fieldErrors.values.first, error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = '${widget.id == null ? 'add'.tr() : 'edit'.tr()} · ${type.tr()}';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? const ShimmerLoader()
          : _loadError != null
              ? ErrorState(error: _loadError!, onRetry: _init)
              : ListView(padding: const EdgeInsets.all(20), children: [
                  TranslatedInput(label: 'name'.tr(), fields: _name, error: _errors['name.en'] ?? _errors['name']),
                  if (type == 'products') TranslatedInput(label: 'short_title'.tr(), fields: _short),
                  if (type == 'categories' || type == 'products') TranslatedInput(label: 'description'.tr(), fields: _desc, maxLines: 4),
                  ImagePickerField(label: 'pick_image'.tr(), file: _image, url: _imageUrl, onPick: (f) => setState(() => _image = f)),
                  if (type == 'products') ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final xs = await ImagePicker().pickMultiImage(maxWidth: 1600);
                        setState(() => _gallery.addAll(xs.map((x) => File(x.path))));
                      },
                      icon: const Icon(Icons.collections_outlined),
                      label: Text('${'gallery'.tr()} (${_gallery.length})'),
                    ),
                    const SizedBox(height: 14),
                    AppDropdown<int>(
                      hint: 'category'.tr(), value: _categoryId, error: _errors['category_id'],
                      items: [for (final c in ref.watch(categoriesProvider).value ?? <Category>[]) DropdownMenuItem(value: c.id, child: Text(c.name))],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ],
                  if (type == 'categories' || type == 'products') ...[
                    AppTextField(controller: _minQty, hint: type == 'categories' ? 'request_number'.tr() : 'min_order_qty'.tr(), keyboard: TextInputType.number, error: _errors['min_order_quantity']),
                    AppTextField(controller: _price, hint: 'price'.tr(), keyboard: const TextInputType.numberWithOptions(decimal: true), error: _errors['price'] ?? _errors['starting_price']),
                    if (type == 'products') AppTextField(controller: _discount, hint: 'discount_percent'.tr(), icon: Icons.local_offer_outlined, keyboard: const TextInputType.numberWithOptions(decimal: true), error: _errors['discount_percent']),
                  ],
                  const SizedBox(height: 8),
                  PrimaryButton(label: 'save'.tr(), loading: _saving, onPressed: _save),
                ]),
    );
  }
}
