import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class SetupScreen extends StatefulWidget {
  final String phone;
  const SetupScreen({super.key, required this.phone});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameController = TextEditingController();
  final _focusNode = FocusNode();
  bool _loading = false;

  bool get _valid => _nameController.text.trim().length >= 2;

  void _continue() async {
    if (!_valid) return;
    setState(() => _loading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final name = _nameController.text.trim();
      final batch = FirebaseFirestore.instance.batch();

      batch.set(
        FirebaseFirestore.instance.collection('users').doc(user.uid),
        {
          'name': name,
          'phone': widget.phone,
          'role': 'driver',
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Create drivers doc so OTP routing recognises this user on future logins
      batch.set(
        FirebaseFirestore.instance.collection('drivers').doc(user.uid),
        {
          'name': name,
          'phone': widget.phone,
          'status': 'incomplete',
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();
    }

    if (!mounted) return;
    setState(() => _loading = false);
    context.go(AppRoutes.driverApplication);
  }

  @override
  void dispose() {
    _nameController.dispose();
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.1), borderRadius: AppRadius.pillBr),
                      child: Icon(PhosphorIcons.arrowLeft(), color: AppColors.white, size: 20),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Almost there', style: AppTypography.navLogo),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xxxl, AppSpacing.xl, AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("What's your name?", style: AppTypography.headingLarge)
                        .animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text("This is how you'll appear to customers.", style: AppTypography.bodyMedium.copyWith(color: AppColors.muted))
                        .animate(delay: 60.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    _NameInput(
                      controller: _nameController,
                      focusNode: _focusNode,
                      onChanged: (_) => setState(() {}),
                    ).animate(delay: 120.ms).fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.xxxl),
                    _Button(
                      label: 'Continue',
                      onTap: _valid ? _continue : null,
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

class _NameInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _NameInput({required this.controller, required this.focusNode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdBr,
        border: Border.all(color: AppColors.divider),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onChanged: onChanged,
        style: AppTypography.bodyLarge,
        decoration: InputDecoration(
          hintText: 'e.g. Sipho Nkosi',
          hintStyle: AppTypography.bodyLarge.copyWith(color: AppColors.muted),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          prefixIcon: Icon(PhosphorIcons.user(), size: 20, color: AppColors.muted),
        ),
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
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: AppTypography.buttonText.copyWith(
                        color: isEnabled ? AppColors.white : AppColors.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                      size: 16,
                      color: isEnabled ? AppColors.white : AppColors.muted,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
