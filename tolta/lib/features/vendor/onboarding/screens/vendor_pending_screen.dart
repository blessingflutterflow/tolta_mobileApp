import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_button.dart';

class VendorPendingScreen extends StatefulWidget {
  const VendorPendingScreen({super.key});

  @override
  State<VendorPendingScreen> createState() => _VendorPendingScreenState();
}

class _VendorPendingScreenState extends State<VendorPendingScreen> {
  late Stream<DocumentSnapshot> _vendorStream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _vendorStream = FirebaseFirestore.instance
          .collection('vendors')
          .doc(uid)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: StreamBuilder<DocumentSnapshot>(
        stream: _vendorStream,
        builder: (context, snapshot) {
          // Auto-redirect when admin approves
          if (snapshot.hasData && snapshot.data!.exists) {
            final status = (snapshot.data!.data() as Map<String, dynamic>?)?['status'];
            if (status == 'active') {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) context.go(AppRoutes.vendorDashboard);
              });
            }
          }

          return SafeArea(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  const Spacer(),
                  // Animated clock icon
                  Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: AppRadius.pillBr,
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
                    ),
                    child: Icon(
                      PhosphorIcons.clock(PhosphorIconsStyle.fill),
                      size: 44,
                      color: AppColors.primary,
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scaleXY(begin: 1.0, end: 1.06, duration: 1200.ms, curve: Curves.easeInOut),

                  const SizedBox(height: AppSpacing.xxxl),

                  Text(
                    'Application\nunder review',
                    style: AppTypography.headingLarge.copyWith(color: AppColors.white),
                    textAlign: TextAlign.center,
                  ).animate(delay: 200.ms).fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),

                  const SizedBox(height: AppSpacing.lg),

                  Text(
                    'We\'re reviewing your application. This usually takes 1–2 business days. You\'ll be notified as soon as you\'re approved.',
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.muted, height: 1.7),
                    textAlign: TextAlign.center,
                  ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

                  const SizedBox(height: AppSpacing.xxxl),

                  // Status steps
                  _StatusStep(
                    icon: PhosphorIcons.checkCircle(PhosphorIconsStyle.fill),
                    label: 'Application submitted',
                    done: true,
                  ).animate(delay: 400.ms).fadeIn(duration: 300.ms).slideX(begin: -0.1, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  _StatusStep(
                    icon: PhosphorIcons.magnifyingGlass(PhosphorIconsStyle.fill),
                    label: 'Under review by Tolta team',
                    active: true,
                  ).animate(delay: 480.ms).fadeIn(duration: 300.ms).slideX(begin: -0.1, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  _StatusStep(
                    icon: PhosphorIcons.rocket(PhosphorIconsStyle.fill),
                    label: 'Go live on Tolta',
                  ).animate(delay: 560.ms).fadeIn(duration: 300.ms).slideX(begin: -0.1, end: 0),

                  const Spacer(),

                  ToltaButton(
                    label: 'Back to Home',
                    variant: ToltaButtonVariant.outlined,
                    fullWidth: true,
                    onTap: () => context.go(AppRoutes.home),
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
            width: 14, height: 14,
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
