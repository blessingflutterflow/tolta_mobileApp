import 'dart:developer' as dev;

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

class DriverRejectedScreen extends StatelessWidget {
  final String reason;

  const DriverRejectedScreen({
    super.key,
    required this.reason,
  });

  Future<void> _reapply(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Reset status to pending_review
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .update({
        'status': 'pending_review',
        'rejectionReason': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      dev.log('✅ Driver reapplied');

      if (context.mounted) {
        context.go(AppRoutes.driverPending);
      }
    } catch (e) {
      dev.log('❌ Error reapplying: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              // Error icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: AppRadius.pillBr,
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Icon(
                  PhosphorIcons.xCircle(PhosphorIconsStyle.fill),
                  size: 44,
                  color: AppColors.error,
                ),
              ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),

              const SizedBox(height: AppSpacing.xxxl),

              Text(
                'Application\nDeclined',
                style: AppTypography.headingLarge.copyWith(
                  color: AppColors.white,
                ),
                textAlign: TextAlign.center,
              ).animate(delay: 200.ms).fadeIn(duration: 400.ms).slideY(
                begin: 0.2,
                end: 0,
              ),

              const SizedBox(height: AppSpacing.lg),

              if (reason.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.mdBr,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            PhosphorIcons.warningCircle(),
                            color: AppColors.error,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Reason:',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        reason,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: AppSpacing.lg),

              Text(
                'You can update your information and reapply. Our team will review your application again.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.muted,
                  height: 1.7,
                ),
                textAlign: TextAlign.center,
              ).animate(delay: 400.ms).fadeIn(duration: 400.ms),

              const Spacer(),

              // Reapply button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.lgBr,
                    ),
                  ),
                  onPressed: () => _reapply(context),
                  child: Text(
                    'Reapply Now',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.dark,
                    ),
                  ),
                ),
              ).animate(delay: 500.ms).fadeIn(duration: 300.ms),

              const SizedBox(height: AppSpacing.lg),

              // Edit application button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.lgBr,
                    ),
                  ),
                  onPressed: () {
                    context.go(AppRoutes.driverApplication);
                  },
                  child: Text(
                    'Edit Application',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ).animate(delay: 560.ms).fadeIn(duration: 300.ms),

              const SizedBox(height: AppSpacing.lg),

              // Sign out button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      context.go(AppRoutes.authPhone);
                    }
                  },
                  child: Text(
                    'Sign Out',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ).animate(delay: 600.ms).fadeIn(duration: 300.ms),

              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
