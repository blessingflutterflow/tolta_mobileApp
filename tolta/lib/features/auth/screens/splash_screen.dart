import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: AppConstants.splashDurationMs));
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (!mounted) return;
        if (doc.exists) {
          final role = doc.data()?['role'] as String? ?? 'consumer';
          if (role == 'vendor') {
            // Check vendor application status
            final vendorDoc = await FirebaseFirestore.instance
                .collection('vendors')
                .doc(user.uid)
                .get();
            if (!mounted) return;
            if (vendorDoc.exists) {
              final status = vendorDoc.data()?['status'] as String? ?? 'pending';
              if (status == 'active') {
                context.go(AppRoutes.vendorDashboard);
              } else {
                context.go(AppRoutes.vendorPending);
              }
            } else {
              context.go(AppRoutes.vendorApply);
            }
          } else {
            context.go(AppRoutes.home);
          }
          return;
        }
      } catch (_) {}
    }
    if (mounted) context.go(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LogoMark()
                        .animate()
                        .scale(
                          begin: const Offset(0.6, 0.6),
                          duration: 700.ms,
                          curve: Curves.elasticOut,
                        )
                        .fadeIn(duration: 400.ms),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      AppConstants.appName.toLowerCase(),
                      style: AppTypography.navLogo.copyWith(fontSize: 40),
                    )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: 500.ms)
                        .slideY(begin: 0.3, end: 0),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppConstants.appTagline,
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: 500.ms)
                        .slideY(begin: 0.3, end: 0),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Container(width: 24, height: 6, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.4), borderRadius: AppRadius.pillBr)),
                  const SizedBox(width: 6),
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.2), shape: BoxShape.circle)),
                ],
              ).animate(delay: 600.ms).fadeIn(duration: 400.ms),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90, height: 90,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.xlBr,
        boxShadow: AppShadows.primary,
      ),
      alignment: Alignment.center,
      child: Text('T', style: AppTypography.displayLarge.copyWith(color: AppColors.dark, fontSize: 48, height: 1)),
    );
  }
}
