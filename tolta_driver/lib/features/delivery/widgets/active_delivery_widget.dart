import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../providers/delivery_provider.dart';

class ActiveDeliveryWidget extends StatefulWidget {
  final Map<String, dynamic> order;

  const ActiveDeliveryWidget({super.key, required this.order});

  @override
  State<ActiveDeliveryWidget> createState() => _ActiveDeliveryWidgetState();
}

class _ActiveDeliveryWidgetState extends State<ActiveDeliveryWidget> {
  bool _loading = false;
  String? _vendorName;
  String? _vendorAddress;

  @override
  void initState() {
    super.initState();
    _loadVendorDetails();
  }

  @override
  void didUpdateWidget(ActiveDeliveryWidget old) {
    super.didUpdateWidget(old);
    if (old.order['vendorId'] != widget.order['vendorId']) {
      _loadVendorDetails();
    }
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

  Future<void> _pickedUp() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await updateOrderDelivery(widget.order['id'] as String, {
        'status':         'on_the_way',
        'deliveryStatus': 'picked_up',
        'pickedUpAt':     FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delivered() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await updateOrderDelivery(widget.order['id'] as String, {
        'status':        'delivered',
        'deliveryStatus': 'delivered',
        'deliveredAt':   FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deliveryStatus = widget.order['deliveryStatus'] as String? ?? 'accepted';
    final isPickingUp    = deliveryStatus == 'accepted';
    final address        = widget.order['deliveryAddress'] as String? ?? '';
    final items          = widget.order['items'] as List<dynamic>? ?? [];
    final deliveryFee    = (widget.order['deliveryFee'] as num?)?.toDouble() ?? 30.0;

    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.lgBr,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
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
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Step indicator
                Row(
                  children: [
                    _StepDot(active: true, done: !isPickingUp),
                    _StepLine(done: !isPickingUp),
                    _StepDot(active: !isPickingUp, done: false),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pickup', style: AppTypography.caption.copyWith(
                      color: AppColors.dark,
                      fontWeight: FontWeight.w600,
                    )),
                    Text('Deliver', style: AppTypography.caption.copyWith(
                      color: isPickingUp ? AppColors.muted : AppColors.dark,
                      fontWeight: isPickingUp ? FontWeight.normal : FontWeight.w600,
                    )),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: AppSpacing.lg),

                // Current task
                if (isPickingUp) ...[
                  _InfoRow(
                    icon: PhosphorIcons.storefront(PhosphorIconsStyle.fill),
                    iconColor: AppColors.primary,
                    label: 'Head to',
                    value: _vendorName ?? 'Loading...',
                    sub: _vendorAddress,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    icon: PhosphorIcons.package(PhosphorIconsStyle.fill),
                    iconColor: AppColors.muted,
                    label: 'Order',
                    value: '${items.length} item${items.length == 1 ? '' : 's'}'
                        ' • R${((widget.order['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}',
                  ),
                ] else ...[
                  _InfoRow(
                    icon: PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                    iconColor: AppColors.error,
                    label: 'Deliver to',
                    value: address,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    icon: PhosphorIcons.currencyDollar(),
                    iconColor: AppColors.success,
                    label: 'Your earnings',
                    value: 'R${deliveryFee.toStringAsFixed(0)}',
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),

                // Action button
                GestureDetector(
                  onTap: _loading ? null : (isPickingUp ? _pickedUp : _delivered),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: isPickingUp ? AppColors.primary : AppColors.success,
                      borderRadius: AppRadius.lgBr,
                    ),
                    child: Center(
                      child: _loading
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(AppColors.dark),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isPickingUp
                                      ? PhosphorIcons.checkCircle(PhosphorIconsStyle.fill)
                                      : PhosphorIcons.flag(PhosphorIconsStyle.fill),
                                  color: AppColors.dark, size: 22,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  isPickingUp ? 'Picked Up' : 'Mark as Delivered',
                                  style: AppTypography.labelLarge
                                      .copyWith(color: AppColors.dark),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 0.3, end: 0, duration: 300.ms, curve: Curves.easeOut);
  }
}

// ─── Step indicator helpers ────────────────────────────────────────────────────
class _StepDot extends StatelessWidget {
  final bool active;
  final bool done;
  const _StepDot({required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16, height: 16,
      decoration: BoxDecoration(
        color: done
            ? AppColors.success
            : active
                ? AppColors.primary
                : AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: done
              ? AppColors.success
              : active
                  ? AppColors.primary
                  : AppColors.divider,
          width: 2,
        ),
      ),
      child: done
          ? Icon(PhosphorIcons.check(PhosphorIconsStyle.bold),
              size: 8, color: AppColors.dark)
          : null,
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool done;
  const _StepLine({required this.done});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        color: done ? AppColors.success : AppColors.divider,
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
                  style: AppTypography.caption.copyWith(color: AppColors.muted)),
              Text(value, style: AppTypography.bodyMedium,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              if (sub != null)
                Text(sub!,
                    style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}
