import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../providers/delivery_provider.dart';

class IncomingOrderSheet extends StatefulWidget {
  final Map<String, dynamic> order;

  const IncomingOrderSheet({super.key, required this.order});

  @override
  State<IncomingOrderSheet> createState() => _IncomingOrderSheetState();
}

class _IncomingOrderSheetState extends State<IncomingOrderSheet> {
  int _secondsLeft = 30;
  Timer? _timer;
  bool _loading = false;
  String? _vendorName;
  String? _vendorAddress;

  @override
  void initState() {
    super.initState();
    _loadVendorDetails();
    _startCountdown();
  }

  void _loadVendorDetails() async {
    final vendorId = widget.order['vendorId'] as String?;
    if (vendorId == null) return;
    final snap = await FirebaseFirestore.instance
        .collection('vendors')
        .doc(vendorId)
        .get();
    if (!mounted) return;
    setState(() {
      _vendorName    = snap.data()?['storeName'] as String? ?? 'Vendor';
      _vendorAddress = snap.data()?['address']   as String? ?? 'Address not available';
    });
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        if (mounted) _decline();
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _accept() async {
    if (_loading) return;
    setState(() => _loading = true);
    _timer?.cancel();
    try {
      await updateOrderDelivery(widget.order['id'] as String, {
        'deliveryStatus': 'accepted',
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
    // Sheet will auto-dismiss as provider sees deliveryStatus change
  }

  Future<void> _decline() async {
    if (_loading) return;
    _timer?.cancel();
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.order['id'] as String)
          .update({
            'driverId':       FieldValue.delete(),
            'deliveryStatus': FieldValue.delete(),
            'updatedAt':      FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items     = widget.order['items'] as List<dynamic>? ?? [];
    final total     = (widget.order['total'] as num?)?.toDouble() ?? 0.0;
    final delivery  = (widget.order['deliveryFee'] as num?)?.toDouble() ?? 30.0;
    final address   = widget.order['deliveryAddress'] as String? ?? '';

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppRadius.mdBr,
                      ),
                      child: Icon(PhosphorIcons.package(PhosphorIconsStyle.fill),
                          color: AppColors.dark, size: 24),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('New Delivery Request',
                              style: AppTypography.headingSmall),
                          Text('${items.length} item${items.length == 1 ? '' : 's'} • R${total.toStringAsFixed(0)}',
                              style: AppTypography.bodySmall
                                  .copyWith(color: AppColors.muted)),
                        ],
                      ),
                    ),
                    // Countdown
                    _CountdownRing(seconds: _secondsLeft),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: AppSpacing.lg),

                // Pickup
                _InfoRow(
                  icon: PhosphorIcons.storefront(PhosphorIconsStyle.fill),
                  iconColor: AppColors.primary,
                  label: 'Pickup',
                  value: _vendorName ?? 'Loading...',
                  sub: _vendorAddress,
                ),

                const SizedBox(height: AppSpacing.md),

                // Drop-off
                _InfoRow(
                  icon: PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                  iconColor: AppColors.error,
                  label: 'Deliver to',
                  value: address,
                ),

                const SizedBox(height: AppSpacing.md),

                // Earnings
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.mdBr,
                  ),
                  child: Row(
                    children: [
                      Icon(PhosphorIcons.currencyDollar(),
                          color: AppColors.success, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Text('Estimated earnings: ',
                          style: AppTypography.bodySmall
                              .copyWith(color: AppColors.muted)),
                      Text('R${delivery.toStringAsFixed(0)}',
                          style: AppTypography.labelMedium
                              .copyWith(color: AppColors.success)),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _decline,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.mdBr,
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Center(
                            child: Text('Decline',
                                style: AppTypography.labelMedium
                                    .copyWith(color: AppColors.muted)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: _loading ? null : _accept,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: AppRadius.mdBr,
                          ),
                          child: Center(
                            child: _loading
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                            AppColors.dark)),
                                  )
                                : Text('Accept',
                                    style: AppTypography.labelLarge
                                        .copyWith(color: AppColors.dark)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 1.0, end: 0, duration: 350.ms, curve: Curves.easeOutCubic);
  }
}

// ─── Countdown ring ───────────────────────────────────────────────────────────
class _CountdownRing extends StatelessWidget {
  final int seconds;
  const _CountdownRing({required this.seconds});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48, height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: seconds / 30,
            strokeWidth: 3,
            backgroundColor: AppColors.surface,
            valueColor: AlwaysStoppedAnimation(
              seconds > 10 ? AppColors.primary : AppColors.error,
            ),
          ),
          Text('$seconds',
              style: AppTypography.labelMedium.copyWith(
                color: seconds > 10 ? AppColors.dark : AppColors.error,
              )),
        ],
      ),
    );
  }
}

// ─── Info row ─────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? sub;

  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: AppRadius.smBr,
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.muted)),
              Text(value,
                  style: AppTypography.bodyMedium,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              if (sub != null)
                Text(sub!,
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.muted),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}
