import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_card.dart';

final _vendorDocProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('vendors')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? {'id': uid, ...s.data()!} : null);
});

class VendorProfileScreen extends ConsumerStatefulWidget {
  const VendorProfileScreen({super.key});

  @override
  ConsumerState<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends ConsumerState<VendorProfileScreen> {
  bool _uploadingBanner = false;

  Future<void> _editBanner() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(PhosphorIcons.camera(PhosphorIconsStyle.fill)),
              title: Text('Take photo', style: AppTypography.labelMedium),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(PhosphorIcons.image(PhosphorIconsStyle.fill)),
              title: Text('Choose from gallery', style: AppTypography.labelMedium),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final picked = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1200);
      if (picked == null || !mounted) return;

      setState(() => _uploadingBanner = true);

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final ref = FirebaseStorage.instance
          .ref()
          .child('store-banners/$uid.jpg');

      await ref.putFile(
        File(picked.path),
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('vendors')
          .doc(uid)
          .update({'imageUrl': url, 'updatedAt': FieldValue.serverTimestamp()});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Store banner updated — customers will see it now')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingBanner = false);
    }
  }

  Future<void> _toggleOpen(bool current) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance
        .collection('vendors')
        .doc(uid)
        .update({'isOpen': !current, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _switchToConsumer() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirestoreService.updateUser(uid, {'role': 'consumer'});
    if (mounted) context.go(AppRoutes.home);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) context.go(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final vendorAsync = ref.watch(_vendorDocProvider);
    final vendor = vendorAsync.valueOrNull;

    final storeName   = vendor?['storeName']    as String? ?? 'My Store';
    final storeType   = vendor?['storeType']    as String? ?? '';
    final address     = vendor?['address']      as String? ?? '';
    final deliveryTime = vendor?['deliveryTime'] as String? ?? '';
    final minOrder    = (vendor?['minOrder'] as num?)?.toDouble() ?? 0.0;
    final commission  = (vendor?['commissionRate'] as num?)?.toDouble() ?? 0.10;
    final isOpen      = vendor?['isOpen']       as bool? ?? true;
    final imageUrl    = vendor?['imageUrl']     as String?;
    final subaccount  = vendor?['paystackSubaccountCode'] as String?;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Store banner header (editable)
          SliverToBoxAdapter(
            child: Stack(
              children: [
                // Banner image or gradient
                GestureDetector(
                  onTap: _editBanner,
                  child: SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, _) => Container(color: AppColors.dark),
                                errorWidget: (_, _, _) => Container(color: AppColors.dark),
                              )
                            : Container(
                                decoration: const BoxDecoration(color: AppColors.dark),
                              ),
                        // Dark scrim
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)],
                            ),
                          ),
                        ),
                        // Edit banner button
                        Positioned(
                          top: MediaQuery.of(context).padding.top + 8,
                          right: AppSpacing.lg,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.dark.withValues(alpha: 0.7),
                              borderRadius: AppRadius.pillBr,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_uploadingBanner)
                                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                                else
                                  Icon(PhosphorIcons.camera(PhosphorIconsStyle.fill), size: 13, color: AppColors.primary),
                                const SizedBox(width: 5),
                                Text(
                                  _uploadingBanner ? 'Uploading…' : 'Edit banner',
                                  style: AppTypography.caption.copyWith(color: AppColors.white, letterSpacing: 0),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Store name at bottom
                        Positioned(
                          left: AppSpacing.xl,
                          bottom: AppSpacing.lg,
                          right: AppSpacing.xl,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(storeName, style: AppTypography.headingMedium.copyWith(color: AppColors.white)),
                              if (storeType.isNotEmpty)
                                Text(storeType, style: AppTypography.bodySmall.copyWith(color: AppColors.white.withValues(alpha: 0.7), letterSpacing: 0)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Open/Close toggle + status
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
              child: ToltaCard(
                hasBorder: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: isOpen ? AppColors.successLight : AppColors.surface,
                        borderRadius: AppRadius.smBr,
                      ),
                      child: Icon(
                        PhosphorIcons.storefront(PhosphorIconsStyle.fill),
                        size: 20,
                        color: isOpen ? AppColors.success : AppColors.muted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isOpen ? 'Store is Open' : 'Store is Closed', style: AppTypography.labelMedium),
                          Text(
                            isOpen ? 'Customers can find and order from you' : 'You\'re hidden from customer search',
                            style: AppTypography.caption.copyWith(letterSpacing: 0),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: isOpen,
                      onChanged: (_) => _toggleOpen(isOpen),
                      activeThumbColor: AppColors.dark,
                      activeTrackColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 300.ms),
          ),

          // Store details
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader('Store Details'),
                  _InfoTile(icon: PhosphorIcons.mapPin(PhosphorIconsStyle.fill), label: 'Address', value: address.isNotEmpty ? address : 'Not set'),
                  _InfoTile(icon: PhosphorIcons.clock(PhosphorIconsStyle.fill), label: 'Delivery time', value: deliveryTime.isNotEmpty ? deliveryTime : 'Not set'),
                  _InfoTile(icon: PhosphorIcons.tag(PhosphorIconsStyle.fill), label: 'Min order', value: minOrder > 0 ? 'R${minOrder.toStringAsFixed(0)}' : 'Not set'),
                  _InfoTile(icon: PhosphorIcons.percent(PhosphorIconsStyle.fill), label: 'Commission rate', value: '${(commission * 100).toStringAsFixed(0)}% (Tolta keeps this)'),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionHeader('Payments'),
                  _InfoTile(
                    icon: PhosphorIcons.creditCard(PhosphorIconsStyle.fill),
                    label: 'Paystack subaccount',
                    value: subaccount != null ? '${subaccount.substring(0, 8)}…' : 'Pending setup',
                    valueColor: subaccount != null ? AppColors.success : AppColors.warning,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionHeader('Account'),
                ],
              ),
            ).animate(delay: 80.ms).fadeIn(duration: 300.ms),
          ),

          // Switch + Logout
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.smBr),
                      child: Icon(PhosphorIcons.arrowsLeftRight(PhosphorIconsStyle.fill), size: 18, color: AppColors.dark),
                    ),
                    title: Text('Switch to Consumer', style: AppTypography.labelMedium),
                    subtitle: Text('Browse and buy groceries', style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
                    trailing: Icon(PhosphorIcons.caretRight(), size: 16, color: AppColors.muted),
                    onTap: _switchToConsumer,
                  ),
                  const Divider(),
                  const SizedBox(height: AppSpacing.md),
                  ToltaButton(
                    label: 'Log Out',
                    variant: ToltaButtonVariant.outlined,
                    fullWidth: true,
                    onTap: _logout,
                    leadingIcon: Icon(PhosphorIcons.signOut(), size: 16, color: AppColors.dark),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('${AppConstants.appName} · Made in South Africa 🇿🇦', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ).animate(delay: 120.ms).fadeIn(duration: 300.ms),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(title, style: AppTypography.eyebrow),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoTile({required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.smBr),
            child: Icon(icon, size: 16, color: AppColors.dark),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.caption.copyWith(letterSpacing: 0)),
                Text(value, style: AppTypography.bodyMedium.copyWith(color: valueColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
