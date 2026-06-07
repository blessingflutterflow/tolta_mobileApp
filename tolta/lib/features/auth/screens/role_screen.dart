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

enum _Role { consumer, vendor }

class RoleScreen extends StatefulWidget {
  const RoleScreen({super.key});

  @override
  State<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends State<RoleScreen> {
  _Role? _selected;
  bool _loading = false;

  void _proceed() async {
    if (_selected == null) return;
    setState(() => _loading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final role = _selected == _Role.consumer ? 'consumer' : 'vendor';
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'role': role});
    }

    if (!mounted) return;
    setState(() => _loading = false);
    if (_selected == _Role.consumer) {
      context.go(AppRoutes.home);
    } else {
      // Vendors go to application form, not straight to dashboard
      context.go(AppRoutes.vendorApply);
    }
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
                  Text('One last step', style: AppTypography.navLogo),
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
                    Text('How will you\nuse Tolta?', style: AppTypography.headingLarge)
                        .animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text('You can switch anytime from your profile.', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted))
                        .animate(delay: 60.ms).fadeIn(duration: 300.ms),
                    const SizedBox(height: AppSpacing.xxxl),
                    _RoleCard(
                      icon: PhosphorIcons.shoppingCart(PhosphorIconsStyle.fill),
                      title: "I'm shopping",
                      description: 'Browse groceries from local traders and get them delivered.',
                      selected: _selected == _Role.consumer,
                      onTap: () => setState(() => _selected = _Role.consumer),
                    ).animate(delay: 120.ms).fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.lg),
                    _RoleCard(
                      icon: PhosphorIcons.storefront(PhosphorIconsStyle.fill),
                      title: "I'm selling",
                      description: 'List your products, manage orders and grow your business.',
                      selected: _selected == _Role.vendor,
                      onTap: () => setState(() => _selected = _Role.vendor),
                    ).animate(delay: 200.ms).fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: AppSpacing.xxxl),
                    ToltaButton(
                      label: 'Get started',
                      variant: ToltaButtonVariant.dark,
                      fullWidth: true,
                      loading: _loading,
                      onTap: _selected != null ? _proceed : null,
                      trailingIcon: Icon(PhosphorIcons.arrowRight(PhosphorIconsStyle.bold), size: 16, color: _selected != null ? AppColors.white : AppColors.muted),
                    ).animate(delay: 280.ms).fadeIn(duration: 300.ms),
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

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({required this.icon, required this.title, required this.description, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.white,
          borderRadius: AppRadius.lgBr,
          border: Border.all(color: selected ? AppColors.dark : AppColors.divider, width: selected ? 2 : 1.5),
          boxShadow: selected ? AppShadows.md : AppShadows.card,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56, height: 56,
              decoration: BoxDecoration(color: selected ? AppColors.primary : AppColors.surface, borderRadius: AppRadius.mdBr),
              child: Icon(icon, size: 26, color: selected ? AppColors.dark : AppColors.muted),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.headingSmall.copyWith(color: selected ? AppColors.white : AppColors.dark)),
                  const SizedBox(height: 4),
                  Text(description, style: AppTypography.bodySmall.copyWith(color: selected ? AppColors.white.withValues(alpha: 0.6) : AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: selected ? AppColors.primary : AppColors.divider, width: 2),
              ),
              child: selected ? Icon(PhosphorIcons.check(PhosphorIconsStyle.bold), size: 12, color: AppColors.dark) : null,
            ),
          ],
        ),
      ),
    );
  }
}
