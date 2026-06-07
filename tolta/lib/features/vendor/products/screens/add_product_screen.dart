import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_text_field.dart';
import '../models/product_model.dart';
import '../providers/vendor_products_provider.dart';

class AddProductScreen extends StatefulWidget {
  final Product? editProduct; // null = add, non-null = edit

  const AddProductScreen({super.key, this.editProduct});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _nameCtrl        = TextEditingController();
  final _descCtrl        = TextEditingController();
  final _priceCtrl       = TextEditingController();
  final _stockCtrl       = TextEditingController();
  final _brandCtrl       = TextEditingController();
  final _minOrderCtrl    = TextEditingController();

  String _category   = kProductCategories.first;
  String _unit       = kProductUnits.first;
  String _origin     = kProductOrigins.first;
  String _condition  = kProductConditions.first;
  Set<String> _dietaryTags = {};

  bool _variantsEnabled     = false;
  bool _bulkPricingEnabled  = false;
  bool _isActive            = true;

  List<_VariantEntry> _variants = [];
  List<_BulkEntry> _bulkTiers   = [];

  File? _imageFile;
  String? _existingImageUrl;
  bool _loading = false;
  bool get _isEditing => widget.editProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.editProduct;
    if (p != null) {
      _nameCtrl.text   = p.name;
      _descCtrl.text   = p.description;
      _priceCtrl.text  = p.price.toString();
      _stockCtrl.text  = p.stock.toString();
      _brandCtrl.text  = p.brand;
      _category        = p.category.isNotEmpty ? p.category : kProductCategories.first;
      _unit            = p.unit.isNotEmpty ? p.unit : kProductUnits.first;
      _origin          = p.origin.isNotEmpty ? p.origin : kProductOrigins.first;
      _condition       = p.condition.isNotEmpty ? p.condition : kProductConditions.first;
      _isActive        = p.isActive;
      _existingImageUrl = p.imageUrl;
      if (p.dietaryTags.isNotEmpty) {
        _dietaryTags = p.dietaryTags.split(',').map((s) => s.trim()).toSet();
      }
      if (p.hasVariants) {
        _variantsEnabled = true;
        _variants = p.variants.map((v) => _VariantEntry(
          label: TextEditingController(text: v.label),
          price: TextEditingController(text: v.price.toString()),
          stock: TextEditingController(text: v.stock.toString()),
        )).toList();
      }
      if (p.hasBulkPricing) {
        _bulkPricingEnabled = true;
        _bulkTiers = p.bulkTiers.map((t) => _BulkEntry(
          minQty: TextEditingController(text: t.minQty.toString()),
          price: TextEditingController(text: t.pricePerUnit.toString()),
        )).toList();
      }
    }
  }

  bool get _valid =>
      _nameCtrl.text.trim().isNotEmpty &&
      _priceCtrl.text.trim().isNotEmpty &&
      _stockCtrl.text.trim().isNotEmpty;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 800,
      );
      if (picked != null && mounted) {
        setState(() => _imageFile = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}. Check app permissions in Settings.'),
        ));
      }
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(PhosphorIcons.camera(PhosphorIconsStyle.fill)),
              title: Text('Take photo', style: AppTypography.labelMedium),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
            ),
            ListTile(
              leading: Icon(PhosphorIcons.image(PhosphorIconsStyle.fill)),
              title: Text('Choose from gallery', style: AppTypography.labelMedium),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_valid) return;
    setState(() => _loading = true);

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    // Upload image if new one picked
    String? imageUrl = _existingImageUrl;
    if (_imageFile != null) {
      imageUrl = await uploadProductImage(_imageFile!, uid);
    }

    final product = Product(
      id: _isEditing ? widget.editProduct!.id : '',
      vendorId: uid,
      name: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category,
      unit: _unit,
      price: double.tryParse(_priceCtrl.text) ?? 0,
      stock: int.tryParse(_stockCtrl.text) ?? 0,
      isActive: _isActive,
      imageUrl: imageUrl,
      variants: _variantsEnabled
          ? _variants.map((v) => ProductVariant(
                label: v.label.text.trim(),
                price: double.tryParse(v.price.text) ?? 0,
                stock: int.tryParse(v.stock.text) ?? 0,
              )).where((v) => v.label.isNotEmpty).toList()
          : [],
      bulkTiers: _bulkPricingEnabled
          ? _bulkTiers.map((t) => BulkTier(
                minQty: int.tryParse(t.minQty.text) ?? 0,
                pricePerUnit: double.tryParse(t.price.text) ?? 0,
              )).where((t) => t.minQty > 0).toList()
          : [],
      attributes: {
        if (_brandCtrl.text.isNotEmpty) 'brand': _brandCtrl.text.trim(),
        if (_dietaryTags.isNotEmpty) 'dietary': _dietaryTags.join(', '),
        'origin': _origin,
        'condition': _condition,
      },
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (_isEditing) {
        await ProductService.updateProduct(product.id, product);
      } else {
        await ProductService.addProduct(product);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEditing ? 'Product updated' : 'Product added')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _descCtrl.dispose(); _priceCtrl.dispose();
    _stockCtrl.dispose(); _brandCtrl.dispose(); _minOrderCtrl.dispose();
    for (final v in _variants) { v.label.dispose(); v.price.dispose(); v.stock.dispose(); }
    for (final t in _bulkTiers) { t.minQty.dispose(); t.price.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: _isEditing ? 'Edit Product' : 'Add Product',
        variant: ToltaAppBarVariant.light,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          children: [
            const Divider(height: 1),

            // ── Photo ───────────────────────────────────────────────────────
            _Section(
              title: 'Product Photo',
              child: GestureDetector(
                onTap: _showImageOptions,
                child: Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.lgBr,
                    border: Border.all(color: AppColors.divider, width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imageFile != null
                      ? Image.file(_imageFile!, fit: BoxFit.cover)
                      : _existingImageUrl != null
                          ? CachedNetworkImage(imageUrl: _existingImageUrl!, fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48, height: 48,
                                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: AppRadius.pillBr),
                                  child: Icon(PhosphorIcons.camera(PhosphorIconsStyle.fill), size: 22, color: AppColors.muted),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text('Tap to add photo', style: AppTypography.labelMedium),
                                Text('Camera or gallery', style: AppTypography.caption),
                              ],
                            ),
                ),
              ),
            ),

            const Divider(height: 1),

            // ── Basic info ──────────────────────────────────────────────────
            _Section(
              title: 'Product Details',
              child: Column(
                children: [
                  ToltaTextField(
                    label: 'Product name *',
                    hint: 'e.g. Full Cream Milk',
                    controller: _nameCtrl,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ToltaTextField(
                    label: 'Description',
                    hint: 'Describe this product…',
                    controller: _descCtrl,
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _PickerRow(
                    label: 'Category *',
                    value: _category,
                    items: kProductCategories,
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ToltaTextField(
                    label: 'Brand',
                    hint: 'e.g. Clover, Tiger, Generic',
                    controller: _brandCtrl,
                    textInputAction: TextInputAction.next,
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Pricing & stock ─────────────────────────────────────────────
            _Section(
              title: 'Pricing & Stock',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ToltaTextField(
                          label: 'Price (R) *',
                          hint: '0.00',
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _PickerRow(
                          label: 'Unit',
                          value: _unit,
                          items: kProductUnits,
                          onChanged: (v) => setState(() => _unit = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ToltaTextField(
                    label: 'Stock quantity *',
                    hint: '0',
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _ToggleRow(
                    label: 'Active & visible',
                    subtitle: 'Customers can see and order this product',
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Attributes ──────────────────────────────────────────────────
            _Section(
              title: 'Attributes',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _PickerRow(
                          label: 'Origin',
                          value: _origin,
                          items: kProductOrigins,
                          onChanged: (v) => setState(() => _origin = v),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _PickerRow(
                          label: 'Condition',
                          value: _condition,
                          items: kProductConditions,
                          onChanged: (v) => setState(() => _condition = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Dietary tags', style: AppTypography.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: kDietaryTags.map((tag) {
                      final selected = _dietaryTags.contains(tag);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (selected) {
                            _dietaryTags.remove(tag);
                          } else {
                            _dietaryTags.add(tag);
                          }
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.dark : AppColors.white,
                            borderRadius: AppRadius.pillBr,
                            border: Border.all(color: selected ? AppColors.dark : AppColors.divider, width: 1.5),
                          ),
                          child: Text(tag, style: AppTypography.chipLabel.copyWith(color: selected ? AppColors.white : AppColors.dark)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Variants ────────────────────────────────────────────────────
            _Section(
              title: 'Size / Weight Variants',
              subtitle: 'Optional — add variants if you sell multiple sizes',
              child: Column(
                children: [
                  _ToggleRow(
                    label: 'Enable variants',
                    subtitle: 'e.g. 500g, 1kg, 2kg each with different prices',
                    value: _variantsEnabled,
                    onChanged: (v) => setState(() {
                      _variantsEnabled = v;
                      if (v && _variants.isEmpty) _variants.add(_VariantEntry.empty());
                    }),
                  ),
                  if (_variantsEnabled) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ..._variants.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _VariantRow(
                        entry: e.value,
                        index: e.key,
                        onRemove: _variants.length > 1 ? () => setState(() => _variants.removeAt(e.key)) : null,
                      ),
                    )),
                    TextButton.icon(
                      onPressed: () => setState(() => _variants.add(_VariantEntry.empty())),
                      icon: Icon(PhosphorIcons.plus(PhosphorIconsStyle.bold), size: 14),
                      label: const Text('Add variant'),
                    ),
                  ],
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Bulk pricing ────────────────────────────────────────────────
            _Section(
              title: 'Bulk Pricing',
              subtitle: 'Optional — offer lower prices for larger orders',
              child: Column(
                children: [
                  _ToggleRow(
                    label: 'Enable bulk pricing',
                    subtitle: 'e.g. buy 6+ at R10.99, buy 12+ at R9.99 each',
                    value: _bulkPricingEnabled,
                    onChanged: (v) => setState(() {
                      _bulkPricingEnabled = v;
                      if (v && _bulkTiers.isEmpty) _bulkTiers.add(_BulkEntry.empty());
                    }),
                  ),
                  if (_bulkPricingEnabled) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ..._bulkTiers.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _BulkTierRow(
                        entry: e.value,
                        onRemove: _bulkTiers.length > 1 ? () => setState(() => _bulkTiers.removeAt(e.key)) : null,
                      ),
                    )),
                    TextButton.icon(
                      onPressed: () => setState(() => _bulkTiers.add(_BulkEntry.empty())),
                      icon: Icon(PhosphorIcons.plus(PhosphorIconsStyle.bold), size: 14),
                      label: const Text('Add tier'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.lg, AppSpacing.xl,
          AppSpacing.lg + MediaQuery.of(context).padding.bottom,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: ToltaButton(
          label: _isEditing ? 'Save Changes' : 'Add Product',
          variant: ToltaButtonVariant.dark,
          fullWidth: true,
          size: ToltaButtonSize.large,
          loading: _loading,
          onTap: _valid ? _save : null,
          leadingIcon: Icon(
            _isEditing ? PhosphorIcons.checkCircle(PhosphorIconsStyle.fill) : PhosphorIcons.plus(PhosphorIconsStyle.bold),
            size: 18,
            color: _valid ? AppColors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _VariantEntry {
  final TextEditingController label;
  final TextEditingController price;
  final TextEditingController stock;
  _VariantEntry({required this.label, required this.price, required this.stock});
  factory _VariantEntry.empty() => _VariantEntry(
        label: TextEditingController(),
        price: TextEditingController(),
        stock: TextEditingController(),
      );
}

class _BulkEntry {
  final TextEditingController minQty;
  final TextEditingController price;
  _BulkEntry({required this.minQty, required this.price});
  factory _BulkEntry.empty() => _BulkEntry(
        minQty: TextEditingController(),
        price: TextEditingController(),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const _Section({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
          ],
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;
  const _PickerRow({required this.label, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          style: AppTypography.bodyMedium,
          decoration: const InputDecoration(),
          borderRadius: AppRadius.mdBr,
          items: items
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (v) { if (v != null) onChanged(v); },
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({required this.label, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTypography.labelMedium),
              Text(subtitle, style: AppTypography.caption.copyWith(letterSpacing: 0)),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.dark,
          activeTrackColor: AppColors.primary,
        ),
      ],
    );
  }
}

class _VariantRow extends StatelessWidget {
  final _VariantEntry entry;
  final int index;
  final VoidCallback? onRemove;
  const _VariantRow({required this.entry, required this.index, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: ToltaTextField(hint: 'Label (e.g. 1kg)', controller: entry.label),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 2,
          child: ToltaTextField(
            hint: 'Price',
            controller: entry.price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 2,
          child: ToltaTextField(
            hint: 'Stock',
            controller: entry.stock,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        if (onRemove != null) ...[
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: onRemove,
            child: Icon(PhosphorIcons.trash(), size: 18, color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _BulkTierRow extends StatelessWidget {
  final _BulkEntry entry;
  final VoidCallback? onRemove;
  const _BulkTierRow({required this.entry, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ToltaTextField(
            hint: 'Buy X+ units',
            controller: entry.minQty,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ToltaTextField(
            hint: 'Price per unit (R)',
            controller: entry.price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
          ),
        ),
        if (onRemove != null) ...[
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: onRemove,
            child: Icon(PhosphorIcons.trash(), size: 18, color: AppColors.error),
          ),
        ],
      ],
    );
  }
}
