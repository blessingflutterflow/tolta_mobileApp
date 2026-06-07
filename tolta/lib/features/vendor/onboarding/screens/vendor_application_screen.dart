import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/places_autocomplete_field.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_text_field.dart';

class VendorApplicationScreen extends StatefulWidget {
  const VendorApplicationScreen({super.key});

  @override
  State<VendorApplicationScreen> createState() =>
      _VendorApplicationScreenState();
}

class _VendorApplicationScreenState extends State<VendorApplicationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Store info
  final _storeNameCtrl = TextEditingController();
  String _storeType = 'General Grocery';
  String _address = '';
  double? _lat, _lng;
  final _minOrderCtrl = TextEditingController(text: '50');
  String _deliveryTime = '20–30 min';

  // Bank details
  String _bankName = 'Capitec';
  final _accountNameCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();
  String _accountType = 'Savings';

  // Identity
  final _idNumberCtrl = TextEditingController();

  bool _loading = false;
  String? _error;

  static const _storeTypes = [
    'General Grocery', 'Spaza Shop', 'Fresh Produce',
    'Wholesale & Bulk', 'Bakery', 'Butcher', 'Other',
  ];

  static const _deliveryTimes = [
    '15–25 min', '20–30 min', '30–45 min', '45–60 min',
  ];

  static const _banks = [
    'Capitec', 'FNB', 'Standard Bank', 'Absa', 'Nedbank',
    'African Bank', 'TymeBank', 'Discovery Bank',
  ];

  static const _accountTypes = ['Savings', 'Cheque', 'Current'];

  bool get _valid =>
      _storeNameCtrl.text.trim().isNotEmpty &&
      _address.isNotEmpty &&
      _lat != null &&
      _accountNameCtrl.text.trim().isNotEmpty &&
      _accountNumberCtrl.text.trim().isNotEmpty &&
      _idNumberCtrl.text.trim().length == 13;

  Future<void> _submit() async {
    if (!_valid) {
      setState(() => _error = 'Please fill in all required fields and select a valid address.');
      return;
    }
    setState(() { _loading = true; _error = null; });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { setState(() => _loading = false); return; }

    try {
      await FirebaseFirestore.instance
          .collection('vendors')
          .doc(user.uid)
          .set({
        'ownerId': user.uid,
        'storeName': _storeNameCtrl.text.trim(),
        'storeType': _storeType,
        'address': _address,
        'location': GeoPoint(_lat!, _lng!),
        'phone': (await FirebaseFirestore.instance.collection('users').doc(user.uid).get()).data()?['phone'] ?? '',
        'isOpen': true,
        'deliveryTime': _deliveryTime,
        'minOrder': double.tryParse(_minOrderCtrl.text) ?? 50.0,
        'status': 'pending',
        'commissionRate': 0.10,
        'bankDetails': {
          'bankName': _bankName,
          'accountName': _accountNameCtrl.text.trim(),
          'accountNumber': _accountNumberCtrl.text.trim(),
          'accountType': _accountType,
        },
        'idNumber': _idNumberCtrl.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      context.go(AppRoutes.vendorPending);
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Submission failed: $e'; });
    }
  }

  @override
  void dispose() {
    _storeNameCtrl.dispose();
    _minOrderCtrl.dispose();
    _accountNameCtrl.dispose();
    _accountNumberCtrl.dispose();
    _idNumberCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'Store Application',
        variant: ToltaAppBarVariant.light,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 120),
          child: Column(
            children: [
              const Divider(height: 1),

              // ── Store Information ──────────────────────────────────────────
              _Section(
                title: 'Store Information',
                child: Column(
                  children: [
                    ToltaTextField(
                      label: 'Store name *',
                      hint: 'e.g. Mama Thembi\'s General Store',
                      controller: _storeNameCtrl,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icon(PhosphorIcons.storefront(), size: 18, color: AppColors.muted),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _PickerField(
                      label: 'Store type *',
                      value: _storeType,
                      items: _storeTypes,
                      onChanged: (v) => setState(() => _storeType = v),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PlacesAutocompleteField(
                      label: 'Store address *',
                      hint: 'Start typing your address…',
                      initialValue: _address.isNotEmpty ? _address : null,
                      onPlaceSelected: (details) {
                        setState(() {
                          _address = details.formattedAddress;
                          _lat = details.lat;
                          _lng = details.lng;
                        });
                      },
                    ),
                    if (_address.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(PhosphorIcons.checkCircle(PhosphorIconsStyle.fill), size: 14, color: AppColors.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _address,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.success,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms),

              const Divider(height: 1),

              // ── Operations ────────────────────────────────────────────────
              _Section(
                title: 'Operations',
                child: Row(
                  children: [
                    Expanded(
                      child: ToltaTextField(
                        label: 'Min order (R) *',
                        hint: '50',
                        controller: _minOrderCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _PickerField(
                        label: 'Est. delivery time',
                        value: _deliveryTime,
                        items: _deliveryTimes,
                        onChanged: (v) => setState(() => _deliveryTime = v),
                      ),
                    ),
                  ],
                ),
              ).animate(delay: 60.ms).fadeIn(duration: 300.ms),

              const Divider(height: 1),

              // ── Bank Details ───────────────────────────────────────────────
              _Section(
                title: 'Bank Details',
                subtitle: 'Used for your Paystack payout account',
                child: Column(
                  children: [
                    _PickerField(
                      label: 'Bank *',
                      value: _bankName,
                      items: _banks,
                      onChanged: (v) => setState(() => _bankName = v),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ToltaTextField(
                      label: 'Account holder name *',
                      hint: 'Full name as on bank account',
                      controller: _accountNameCtrl,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ToltaTextField(
                      label: 'Account number *',
                      hint: 'Enter account number',
                      controller: _accountNumberCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _PickerField(
                      label: 'Account type *',
                      value: _accountType,
                      items: _accountTypes,
                      onChanged: (v) => setState(() => _accountType = v),
                    ),
                  ],
                ),
              ).animate(delay: 120.ms).fadeIn(duration: 300.ms),

              const Divider(height: 1),

              // ── Identity ──────────────────────────────────────────────────
              _Section(
                title: 'Identity Verification',
                subtitle: 'Required for regulatory compliance',
                child: ToltaTextField(
                  label: 'SA ID number *',
                  hint: '13-digit ID number',
                  controller: _idNumberCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(13),
                  ],
                  prefixIcon: Icon(PhosphorIcons.identificationCard(), size: 18, color: AppColors.muted),
                  onChanged: (_) => setState(() {}),
                ),
              ).animate(delay: 180.ms).fadeIn(duration: 300.ms),

              if (_error != null)
                Padding(
                  padding: AppSpacing.screenPaddingH,
                  child: Text(_error!, style: AppTypography.bodySmall.copyWith(color: AppColors.error, letterSpacing: 0)),
                ),
            ],
          ),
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
          label: 'Submit Application',
          variant: ToltaButtonVariant.dark,
          fullWidth: true,
          size: ToltaButtonSize.large,
          loading: _loading,
          onTap: _valid ? _submit : null,
          leadingIcon: Icon(PhosphorIcons.paperPlaneTilt(PhosphorIconsStyle.fill), size: 18, color: AppColors.white),
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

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

class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _PickerField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: value,
          style: AppTypography.bodyMedium,
          decoration: const InputDecoration(),
          borderRadius: AppRadius.mdBr,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) { if (v != null) onChanged(v); },
        ),
      ],
    );
  }
}
