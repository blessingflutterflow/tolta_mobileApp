import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:pinput/pinput.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/twilio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _pinController = TextEditingController();
  final _focusNode = FocusNode();

  bool _loading = false;
  bool _canResend = false;
  int _secondsLeft = 60;
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  void _startTimer() {
    _secondsLeft = 60;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft == 0) {
        t.cancel();
        if (mounted) setState(() => _canResend = true);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  void _resend() async {
    if (!_canResend) return;
    setState(() {
      _error = null;
    });
    await TwilioService.sendOTP(widget.phone);
    _pinController.clear();
    _startTimer();
  }

  void _verify(String pin) async {
    if (pin.length < AppConstants.otpLength || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final otpError = await TwilioService.verifyOTP(widget.phone, pin);

    if (!mounted) return;
    if (otpError != null) {
      setState(() {
        _loading = false;
        _error = otpError;
      });
      return;
    }

    try {
      // Exchange phone number for a consistent custom token.
      // createPhoneAuthToken hashes the phone to produce the same UID every login,
      // so returning drivers land on their existing profile instead of a new account.
      final result = await FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('createPhoneAuthToken')
          .call({'phone': widget.phone});

      final customToken = result.data['token'] as String;
      await FirebaseAuth.instance.signInWithCustomToken(customToken);

      if (!mounted) return;

      final uid = FirebaseAuth.instance.currentUser!.uid;
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .get();

      if (!mounted) return;
      setState(() => _loading = false);

      if (!driverDoc.exists) {
        // First-ever login — collect name before the application form
        context.push(AppRoutes.authSetup, extra: widget.phone);
      } else {
        // Returning driver — splash screen checks status and routes correctly
        context.go(AppRoutes.splash);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Sign-in failed. Please try again.';
      });
    }
  }

  String get _maskedPhone {
    if (widget.phone.length < 6) return widget.phone;
    return '${widget.phone.substring(0, 4)} *** ${widget.phone.substring(widget.phone.length - 4)}';
  }

  String get _timerText => '0:${_secondsLeft.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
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
            child: _OtpHeader(onBack: () => context.pop()),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xxl),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xxxl,
                  AppSpacing.xl,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Enter the code', style: AppTypography.headingLarge)
                        .animate()
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sent to $_maskedPhone',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.muted,
                      ),
                    ).animate(delay: 60.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    Center(
                          child: _PinInput(
                            controller: _pinController,
                            focusNode: _focusNode,
                            onCompleted: _verify,
                          ),
                        )
                        .animate(delay: 120.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.2, end: 0),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: Text(
                          _error!,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.error,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                    Center(
                      child: _canResend
                          ? GestureDetector(
                              onTap: _resend,
                              child: Text(
                                'Resend code',
                                style: AppTypography.labelMedium.copyWith(
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            )
                          : RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Resend in ',
                                    style: AppTypography.bodySmall,
                                  ),
                                  TextSpan(
                                    text: _timerText,
                                    style: AppTypography.labelMedium.copyWith(
                                      color: AppColors.dark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ).animate(delay: 200.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    _Button(
                      label: 'Verify',
                      onTap:
                          _pinController.text.length == AppConstants.otpLength
                          ? () => _verify(_pinController.text)
                          : null,
                      loading: _loading,
                    ).animate(delay: 240.ms).fadeIn(duration: 300.ms),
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

class _OtpHeader extends StatelessWidget {
  final VoidCallback onBack;
  const _OtpHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.1),
                borderRadius: AppRadius.pillBr,
              ),
              child: Icon(
                PhosphorIcons.arrowLeft(),
                color: AppColors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Verify your\nnumber',
            style: AppTypography.headingLarge.copyWith(color: AppColors.white),
          ),
        ],
      ),
    );
  }
}

class _PinInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onCompleted;

  const _PinInput({
    required this.controller,
    required this.focusNode,
    required this.onCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final base = PinTheme(
      width: 48,
      height: 54,
      textStyle: AppTypography.headingSmall,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdBr,
        border: Border.all(color: AppColors.divider, width: 1.5),
      ),
    );
    return Pinput(
      length: AppConstants.otpLength,
      controller: controller,
      focusNode: focusNode,
      defaultPinTheme: base,
      focusedPinTheme: base.copyWith(
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: AppRadius.mdBr,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
      ),
      submittedPinTheme: base.copyWith(
        textStyle: AppTypography.headingSmall.copyWith(color: AppColors.white),
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: AppRadius.mdBr,
          border: Border.all(color: AppColors.dark, width: 1.5),
        ),
      ),
      onCompleted: onCompleted,
      hapticFeedbackType: HapticFeedbackType.lightImpact,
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
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                  ),
                )
              : Text(
                  label,
                  style: AppTypography.buttonText.copyWith(
                    color: isEnabled ? AppColors.white : AppColors.muted,
                  ),
                ),
        ),
      ),
    );
  }
}
