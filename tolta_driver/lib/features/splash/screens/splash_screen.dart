import 'dart:developer' as dev;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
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
    _checkAuthAndStatus();
  }

  void _checkAuthAndStatus() async {
    await Future.delayed(const Duration(milliseconds: 2000));

    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      dev.log('🔍 No user, going to phone auth');
      context.go(AppRoutes.authPhone);
      return;
    }

    dev.log('🔍 Checking driver status for ${user.uid}');

    try {
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (!driverDoc.exists) {
        dev.log('🔍 No driver profile, going to application form');
        context.go(AppRoutes.driverApplication);
        return;
      }

      final status = driverDoc.data()?['status'] as String?;
      dev.log('🔍 Driver status: $status');

      switch (status) {
        case 'approved':
        case 'active':
          dev.log('✅ Driver approved, going to home');
          context.go(AppRoutes.home);
          break;
        case 'pending_review':
          dev.log('⏳ Driver pending, going to pending screen');
          context.go(AppRoutes.driverPending);
          break;
        case 'rejected':
        case 'suspended':
          dev.log('❌ Driver $status, going to rejected screen');
          final reason = driverDoc.data()?['rejectionReason'] as String? ?? '';
          context.go(AppRoutes.driverRejected, extra: reason);
          break;
        default:
          // 'incomplete' or anything else — continue the application
          dev.log('⚠️ Status: $status, going to application');
          context.go(AppRoutes.driverApplication);
      }
    } catch (e) {
      dev.log('❌ Error checking driver status: $e');
      if (!mounted) return;
      context.go(AppRoutes.driverApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(
                    child: Text(
                      'T',
                      style: TextStyle(
                        color: AppColors.dark,
                        fontSize: 60,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                )
                .animate()
                .scale(duration: 600.ms, curve: Curves.easeOutBack)
                .then(delay: 200.ms)
                .shake(duration: 400.ms),
            const SizedBox(height: 24),
            Text(
              'Tolta Driver',
              style: AppTypography.headingMedium.copyWith(
                color: AppColors.white,
              ),
            ).animate(delay: 400.ms).fadeIn(duration: 400.ms),
            const SizedBox(height: 8),
            Text(
              AppConstants.appTagline,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
            ).animate(delay: 500.ms).fadeIn(duration: 400.ms),
          ],
        ),
      ),
    );
  }
}
