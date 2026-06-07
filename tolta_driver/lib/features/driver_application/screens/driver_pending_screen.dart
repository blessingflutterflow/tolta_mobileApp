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

class DriverPendingScreen extends StatefulWidget {
  const DriverPendingScreen({super.key});

  @override
  State<DriverPendingScreen> createState() => _DriverPendingScreenState();
}

class _DriverPendingScreenState extends State<DriverPendingScreen> {
  Stream<DocumentSnapshot>? _driverStream;
  String? _rejectionReason;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _driverStream = FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .snapshots();
    }
  }

  void _handleStatusChange(String? status) {
    if (status == null) return;

    switch (status) {
      case 'approved':
      case 'active':
        // Auto-redirect to home when approved
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.go(AppRoutes.home);
          }
        });
        break;
      case 'rejected':
        // Redirect to rejected screen
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.go(AppRoutes.driverRejected, extra: _rejectionReason ?? '');
          }
        });
        break;
      case 'pending_review':
      default:
        // Stay on this screen
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: StreamBuilder<DocumentSnapshot>(
        stream: _driverStream,
        builder: (context, snapshot) {
          // Check for status changes
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>?;
            final status = data?['status'] as String?;
            _rejectionReason = data?['rejectionReason'] as String?;
            _handleStatusChange(status);
          }

          return SafeArea(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  const Spacer(),
                  // Animated clock icon
                  Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: AppRadius.pillBr,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          PhosphorIcons.clock(PhosphorIconsStyle.fill),
                          size: 44,
                          color: AppColors.primary,
                        ),
                      )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scaleXY(
                        begin: 1.0,
                        end: 1.06,
                        duration: 1200.ms,
                        curve: Curves.easeInOut,
                      ),

                  const SizedBox(height: AppSpacing.xxxl),

                  Text(
                        'Application\nunder review',
                        style: AppTypography.headingLarge.copyWith(
                          color: AppColors.white,
                        ),
                        textAlign: TextAlign.center,
                      )
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.2, end: 0),

                  const SizedBox(height: AppSpacing.lg),

                  Text(
                    'We\'re reviewing your driver application. This usually takes 1–2 business days. You\'ll be able to start earning as soon as you\'re approved.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.muted,
                      height: 1.7,
                    ),
                    textAlign: TextAlign.center,
                  ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

                  const SizedBox(height: AppSpacing.xxxl),

                  // Status steps
                  _StatusStep(
                        icon: PhosphorIcons.checkCircle(
                          PhosphorIconsStyle.fill,
                        ),
                        label: 'Application submitted',
                        done: true,
                      )
                      .animate(delay: 400.ms)
                      .fadeIn(duration: 300.ms)
                      .slideX(begin: -0.1, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  _StatusStep(
                        icon: PhosphorIcons.magnifyingGlass(
                          PhosphorIconsStyle.fill,
                        ),
                        label: 'Background check in progress',
                        active: true,
                      )
                      .animate(delay: 480.ms)
                      .fadeIn(duration: 300.ms)
                      .slideX(begin: -0.1, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  _StatusStep(
                        icon: PhosphorIcons.car(PhosphorIconsStyle.fill),
                        label: 'Start delivering',
                      )
                      .animate(delay: 560.ms)
                      .fadeIn(duration: 300.ms)
                      .slideX(begin: -0.1, end: 0),

                  const Spacer(),

                  // Live indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdBr,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            )
                            .animate(onPlay: (c) => c.repeat(reverse: true))
                            .fade(duration: 800.ms),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'Listening for updates...',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ).animate(delay: 600.ms).fadeIn(duration: 300.ms),

                  const SizedBox(height: AppSpacing.lg),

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
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        if (context.mounted) {
                          context.go(AppRoutes.authPhone);
                        }
                      },
                      child: Text(
                        'Sign Out',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ).animate(delay: 640.ms).fadeIn(duration: 300.ms),

                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusStep extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  final bool active;

  const _StatusStep({
    required this.icon,
    required this.label,
    this.done = false,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppColors.success
        : active
        ? AppColors.primary
        : AppColors.muted;

    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: AppSpacing.md),
        Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: done || active ? AppColors.white : AppColors.muted,
          ),
        ),
        if (active) ...[
          const Spacer(),
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ],
      ],
    );
  }
}
