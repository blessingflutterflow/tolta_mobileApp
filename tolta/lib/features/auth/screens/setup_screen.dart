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
import '../../../shared/widgets/tolta_button.dart';
import '../../../shared/widgets/tolta_text_field.dart';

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
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': _nameController.text.trim(),
        'phone': widget.phone,
        'role': 'consumer',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    if (!mounted) return;
    setState(() => _loading = false);
    context.push(AppRoutes.authRole);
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
                    Text("This is how you'll appear on Tolta.", style: AppTypography.bodyMedium.copyWith(color: AppColors.muted))
                        .animate(delay: 60.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    ToltaTextField(
                      label: 'Full name',
                      hint: 'e.g. Sipho Nkosi',
                      controller: _nameController,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.done,
                      prefixIcon: Icon(PhosphorIcons.user(), size: 20, color: AppColors.muted),
                      onChanged: (_) => setState(() {}),
                    ).animate(delay: 120.ms).fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.xxxl),
                    ToltaButton(
                      label: 'Continue',
                      variant: ToltaButtonVariant.dark,
                      fullWidth: true,
                      loading: _loading,
                      onTap: _valid ? _continue : null,
                      trailingIcon: Icon(PhosphorIcons.arrowRight(PhosphorIconsStyle.bold), size: 16, color: _valid ? AppColors.white : AppColors.muted),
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
