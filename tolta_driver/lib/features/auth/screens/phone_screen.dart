import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/twilio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _loading = false;
  String? _error;

  String get _digits => _controller.text.replaceAll(' ', '');
  bool get _valid => _digits.length == 9;
  String get _e164 => '+27$_digits';

  void _submit() async {
    if (!_valid || _loading) return;
    setState(() { _loading = true; _error = null; });

    final error = await TwilioService.sendOTP(_e164);

    if (!mounted) return;
    setState(() => _loading = false);

    if (error == null) {
      context.push(AppRoutes.authOtp, extra: _e164);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: _Header(),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xxxl, AppSpacing.xl, AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Enter your\nphone number', style: AppTypography.headingLarge)
                        .animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      "We'll send a one-time code to verify your number.",
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                    ).animate(delay: 60.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    _PhoneInput(
                      controller: _controller,
                      focusNode: _focusNode,
                      onChanged: (_) => setState(() {}),
                      onSubmit: _submit,
                    ).animate(delay: 120.ms).fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(_error!, style: AppTypography.bodySmall.copyWith(color: AppColors.error, letterSpacing: 0)),
                    ],
                    const SizedBox(height: AppSpacing.xxxl),
                    _Button(
                      label: 'Continue',
                      onTap: _valid ? _submit : null,
                      loading: _loading,
                    ).animate(delay: 180.ms).fadeIn(duration: 300.ms),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xl),
          Text('Sign in', style: AppTypography.navLogo),
        ],
      ),
    );
  }
}

class _PhoneInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  const _PhoneInput({required this.controller, required this.focusNode, required this.onChanged, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdBr,
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: AppColors.divider))),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ZA', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text('+27', style: AppTypography.labelMedium),
              ],
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSubmit(),
              onChanged: onChanged,
              inputFormatters: [_SaPhoneFormatter()],
              style: AppTypography.bodyLarge.copyWith(letterSpacing: 1.5),
              decoration: InputDecoration(
                hintText: '82 123 4567',
                hintStyle: AppTypography.bodyLarge.copyWith(color: AppColors.muted, letterSpacing: 1.5),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                fillColor: Colors.transparent,
                filled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  const _Button({required this.label, this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isEnabled ? AppColors.dark : AppColors.surface,
          borderRadius: AppRadius.mdBr,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            else
              Text(
                label,
                style: AppTypography.buttonText.copyWith(
                  color: isEnabled ? AppColors.white : AppColors.muted,
                ),
              ),
            if (!loading) ...[
              const SizedBox(width: 8),
              Icon(
                PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                size: 16,
                color: isEnabled ? AppColors.white : AppColors.muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SaPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue newVal) {
    final digits = newVal.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 9) return old;
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5) buf.write(' ');
      buf.write(digits[i]);
    }
    final formatted = buf.toString();
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}
