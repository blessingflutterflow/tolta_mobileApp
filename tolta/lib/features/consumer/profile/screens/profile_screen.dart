import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../tracking/screens/driver_selection_screen.dart';

final _userStreamProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((s) => s.exists ? s.data() : null);
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) context.go(AppRoutes.onboarding);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'This will permanently delete your account and all your data. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('users').doc(user.uid).delete();
    await user.delete();

    if (context.mounted) context.go(AppRoutes.onboarding);
  }

  Future<void> _switchRole(
    BuildContext context,
    WidgetRef ref,
    String currentRole,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final newRole = currentRole == 'consumer' ? 'vendor' : 'consumer';
    await FirestoreService.updateUser(user.uid, {'role': newRole});
    if (context.mounted) {
      context.go(
        newRole == 'vendor' ? AppRoutes.vendorDashboard : AppRoutes.home,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(_userStreamProvider);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          final name = data?['name'] as String? ?? 'User';
          final phone = data?['phone'] as String? ?? user?.uid ?? '';
          final role = data?['role'] as String? ?? 'consumer';
          final isVendor = role == 'vendor';

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Dark header
              SliverToBoxAdapter(
                child: Container(
                  color: AppColors.dark,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    MediaQuery.of(context).padding.top + AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.xxxl,
                  ),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadius.pillBr,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'U',
                          style: AppTypography.headingLarge.copyWith(
                            color: AppColors.dark,
                          ),
                        ),
                      ).animate().scale(
                        duration: 400.ms,
                        curve: Curves.elasticOut,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        name,
                        style: AppTypography.headingMedium.copyWith(
                          color: AppColors.white,
                        ),
                      ).animate(delay: 80.ms).fadeIn(duration: 300.ms),
                      const SizedBox(height: 4),
                      Text(
                        phone,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.muted,
                        ),
                      ).animate(delay: 120.ms).fadeIn(duration: 300.ms),
                      const SizedBox(height: AppSpacing.md),
                      ToltaStatusBadge(
                        label: isVendor ? 'Vendor' : 'Consumer',
                        variant: isVendor
                            ? ToltaBadgeVariant.primary
                            : ToltaBadgeVariant.info,
                      ).animate(delay: 160.ms).fadeIn(duration: 300.ms),
                    ],
                  ),
                ),
              ),

              // Body
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.xxl),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.xl),

                      // Account section
                      _SectionHeader(title: 'Account'),
                      _SettingsTile(
                        icon: PhosphorIcons.user(PhosphorIconsStyle.fill),
                        label: 'Edit name',
                        subtitle: name,
                        onTap: () => _showEditName(context, name),
                      ),
                      _SettingsTile(
                        icon: PhosphorIcons.arrowsLeftRight(
                          PhosphorIconsStyle.fill,
                        ),
                        label: isVendor
                            ? 'Switch to Consumer'
                            : 'Switch to Vendor',
                        subtitle: isVendor
                            ? 'Browse and order groceries'
                            : 'Sell your products',
                        onTap: () => _switchRole(context, ref, role),
                        showChevron: true,
                      ),
                      const Divider(
                        indent: AppSpacing.xl,
                        endIndent: AppSpacing.xl,
                      ),

                      // App section
                      _SectionHeader(title: 'App'),
                      _SettingsTile(
                        icon: PhosphorIcons.bell(PhosphorIconsStyle.fill),
                        label: 'Notifications',
                        onTap: () => context.push(AppRoutes.notifications),
                        showChevron: true,
                      ),
                      _SettingsTile(
                        icon: PhosphorIcons.info(PhosphorIconsStyle.fill),
                        label: 'About Tolta',
                        subtitle: 'v1.0.0',
                      ),
                      _SettingsTile(
                        icon: PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                        label: 'Driver Tracking (Test)',
                        subtitle: 'Track driver location',
                        showChevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DriverSelectionScreen(),
                            ),
                          );
                        },
                      ),
                      _SettingsTile(
                        icon: PhosphorIcons.lock(PhosphorIconsStyle.fill),
                        label: 'Privacy Policy',
                        showChevron: true,
                        onTap: () => launchUrl(
                          Uri.parse('https://tolta-admin.vercel.app/privacy-policy'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                      _SettingsTile(
                        icon: PhosphorIcons.file(PhosphorIconsStyle.fill),
                        label: 'Terms of Service',
                        showChevron: true,
                        onTap: () {},
                      ),
                      const Divider(
                        indent: AppSpacing.xl,
                        endIndent: AppSpacing.xl,
                      ),

                      // Danger zone
                      _SectionHeader(title: 'Danger Zone'),
                      _SettingsTile(
                        icon: PhosphorIcons.trash(PhosphorIconsStyle.fill),
                        label: 'Delete Account',
                        subtitle: 'Permanently delete your account and data',
                        onTap: () => _deleteAccount(context),
                        iconColor: Colors.red,
                      ),
                      const Divider(
                        indent: AppSpacing.xl,
                        endIndent: AppSpacing.xl,
                      ),

                      // Logout
                      const SizedBox(height: AppSpacing.xl),
                      Padding(
                        padding: AppSpacing.screenPaddingH,
                        child: ToltaButton(
                          label: 'Log Out',
                          variant: ToltaButtonVariant.outlined,
                          fullWidth: true,
                          onTap: () => _logout(context),
                          leadingIcon: Icon(
                            PhosphorIcons.signOut(),
                            size: 16,
                            color: AppColors.dark,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        '${AppConstants.appName} · Made in South Africa 🇿🇦',
                        style: AppTypography.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xxxl),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditName(BuildContext context, String currentName) {
    final ctrl = TextEditingController(text: currentName);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit name', style: AppTypography.headingSmall),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: ctrl,
              autofocus: true,
              style: AppTypography.bodyLarge,
              decoration: InputDecoration(hintText: 'Full name'),
            ),
            const SizedBox(height: AppSpacing.xl),
            ToltaButton(
              label: 'Save',
              variant: ToltaButtonVariant.dark,
              fullWidth: true,
              onTap: () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null && ctrl.text.trim().isNotEmpty) {
                  await FirestoreService.updateUser(user.uid, {
                    'name': ctrl.text.trim(),
                  });
                }
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Text(title, style: AppTypography.eyebrow),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showChevron;
  final Color? iconColor;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.showChevron = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: 2,
      ),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor != null
              ? iconColor!.withOpacity(0.1)
              : AppColors.surface,
          borderRadius: AppRadius.smBr,
        ),
        child: Icon(icon, size: 18, color: iconColor ?? AppColors.dark),
      ),
      title: Text(label, style: AppTypography.labelMedium),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: AppTypography.bodySmall.copyWith(letterSpacing: 0),
            )
          : null,
      trailing: showChevron
          ? Icon(PhosphorIcons.caretRight(), size: 16, color: AppColors.muted)
          : null,
    );
  }
}
