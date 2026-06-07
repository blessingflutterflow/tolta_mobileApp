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

class DriverApplicationScreen extends StatefulWidget {
  const DriverApplicationScreen({super.key});

  @override
  State<DriverApplicationScreen> createState() =>
      _DriverApplicationScreenState();
}

class _DriverApplicationScreenState extends State<DriverApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _idNumberController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _vehicleTypeController = TextEditingController();
  final _vehicleRegController = TextEditingController();

  bool _isLoading = false;
  int _currentStep = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _idNumberController.dispose();
    _licenseNumberController.dispose();
    _vehicleTypeController.dispose();
    _vehicleRegController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final driverData = {
        'driverId': user.uid,
        'profile': {
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'email': _emailController.text.trim(),
          'idNumber': _idNumberController.text.trim(),
          'licenseNumber': _licenseNumberController.text.trim(),
          'vehicleType': _vehicleTypeController.text.trim(),
          'vehicleReg': _vehicleRegController.text.trim(),
        },
        'status': 'pending_review',
        'isOnline': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      dev.log('Submitting driver application: $driverData');

      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .set(driverData, SetOptions(merge: true));

      dev.log('✅ Driver application submitted successfully');

      if (mounted) {
        context.go(AppRoutes.driverPending);
      }
    } catch (e) {
      dev.log('❌ Error submitting application: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() => _currentStep++);
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIcons.arrowLeft(), color: AppColors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Driver Application',
          style: AppTypography.headingSmall.copyWith(color: AppColors.white),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Step indicator
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  _StepIndicator(
                    step: 0,
                    currentStep: _currentStep,
                    label: 'Personal',
                  ),
                  _StepLine(isActive: _currentStep >= 1),
                  _StepIndicator(
                    step: 1,
                    currentStep: _currentStep,
                    label: 'License',
                  ),
                  _StepLine(isActive: _currentStep >= 2),
                  _StepIndicator(
                    step: 2,
                    currentStep: _currentStep,
                    label: 'Vehicle',
                  ),
                ],
              ),
            ),

            // Form content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: _buildStepContent(),
              ),
            ),

            // Navigation buttons
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.lgBr,
                          ),
                        ),
                        onPressed: _previousStep,
                        child: Text(
                          'Back',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: _currentStep > 0 ? 2 : 1,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.lgBr,
                        ),
                      ),
                      onPressed: _isLoading
                          ? null
                          : (_currentStep == 2
                                ? _submitApplication
                                : _nextStep),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.dark,
                                ),
                              ),
                            )
                          : Text(
                              _currentStep == 2 ? 'Submit Application' : 'Next',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.dark,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildPersonalInfoStep();
      case 1:
        return _buildLicenseStep();
      case 2:
        return _buildVehicleStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personal Information',
          style: AppTypography.headingSmall.copyWith(color: AppColors.white),
        ).animate().fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Tell us about yourself',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.xl),
        _TextField(
              controller: _nameController,
              label: 'Full Name',
              hint: 'John Doe',
              icon: PhosphorIcons.user(),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 200.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.lg),
        _TextField(
              controller: _phoneController,
              label: 'Phone Number',
              hint: '+27 82 123 4567',
              icon: PhosphorIcons.phone(),
              keyboardType: TextInputType.phone,
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 300.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.lg),
        _TextField(
              controller: _emailController,
              label: 'Email (Optional)',
              hint: 'john@example.com',
              icon: PhosphorIcons.envelope(),
              keyboardType: TextInputType.emailAddress,
            )
            .animate(delay: 400.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.lg),
        _TextField(
              controller: _idNumberController,
              label: 'ID Number',
              hint: '900101 1234 087',
              icon: PhosphorIcons.identificationCard(),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 500.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
      ],
    );
  }

  Widget _buildLicenseStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Driver\'s License',
          style: AppTypography.headingSmall.copyWith(color: AppColors.white),
        ).animate().fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'We need to verify your driving credentials',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.xl),
        _TextField(
              controller: _licenseNumberController,
              label: 'License Number',
              hint: 'C12345678',
              icon: PhosphorIcons.identificationBadge(),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 200.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.mdBr,
          ),
          child: Row(
            children: [
              Icon(PhosphorIcons.info(), color: AppColors.primary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Document upload will be available in a future update. For now, we\'ll verify your details during the review process.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ).animate(delay: 300.ms).fadeIn(duration: 300.ms),
      ],
    );
  }

  Widget _buildVehicleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle Information',
          style: AppTypography.headingSmall.copyWith(color: AppColors.white),
        ).animate().fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Tell us about your delivery vehicle',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.xl),
        _TextField(
              controller: _vehicleTypeController,
              label: 'Vehicle Type',
              hint: 'Motorcycle / Car / Van',
              icon: PhosphorIcons.car(),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 200.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.lg),
        _TextField(
              controller: _vehicleRegController,
              label: 'Vehicle Registration',
              hint: 'ABC 123 GP',
              icon: PhosphorIcons.notebook(),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            )
            .animate(delay: 300.ms)
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.mdBr,
          ),
          child: Row(
            children: [
              Icon(PhosphorIcons.info(), color: AppColors.primary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Vehicle photos and insurance documents will be requested during the review process.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ).animate(delay: 400.ms).fadeIn(duration: 300.ms),
      ],
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;
  final int currentStep;
  final String label;

  const _StepIndicator({
    required this.step,
    required this.currentStep,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = currentStep >= step;
    final isCurrent = currentStep == step;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: isCurrent
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: Center(
            child: isActive && currentStep > step
                ? Icon(PhosphorIcons.check(), size: 16, color: AppColors.dark)
                : Text(
                    '${step + 1}',
                    style: AppTypography.labelMedium.copyWith(
                      color: isActive ? AppColors.dark : AppColors.muted,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: isCurrent ? AppColors.primary : AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool isActive;

  const _StepLine({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: isActive ? AppColors.primary : AppColors.surface,
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _TextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: AppTypography.bodyMedium.copyWith(color: AppColors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        hintText: hint,
        hintStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.muted.withValues(alpha: 0.5),
        ),
        prefixIcon: Icon(icon, color: AppColors.muted, size: 20),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdBr,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBr,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBr,
          borderSide: const BorderSide(color: AppColors.primary, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBr,
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
    );
  }
}
