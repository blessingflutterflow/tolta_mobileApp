import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_card.dart';
import '../../../vendor/orders/providers/vendor_orders_provider.dart';

class VendorEarningsScreen extends ConsumerWidget {
  const VendorEarningsScreen({super.key});

  bool _isThisWeek(Map<String, dynamic> order) {
    final ts = order['createdAt'] as Timestamp?;
    if (ts == null) return false;
    final d = ts.toDate();
    return DateTime.now().difference(d).inDays < 7;
  }

  String _timeAgo(Timestamp? ts) {
    if (ts == null) return '';
    final d = ts.toDate();
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(vendorOrdersStreamProvider);
    final orders = ordersAsync.valueOrNull ?? [];

    final delivered = orders.where((o) => o['status'] == 'delivered').toList();
    final active    = orders.where((o) => ['placed','confirmed','preparing','ready'].contains(o['status'])).toList();

    final totalEarned    = delivered.fold(0.0, (s, o) => s + ((o['total'] as num?)?.toDouble() ?? 0.0));
    final weekEarned     = delivered.where(_isThisWeek).fold(0.0, (s, o) => s + ((o['total'] as num?)?.toDouble() ?? 0.0));
    final pendingValue   = active.fold(0.0, (s, o) => s + ((o['total'] as num?)?.toDouble() ?? 0.0));
    final orderCount     = delivered.length;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'Earnings',
        variant: ToltaAppBarVariant.light,
        showBack: false,
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (_) => CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Total earned — hero card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.dark,
                    borderRadius: AppRadius.lgBr,
                    boxShadow: AppShadows.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOTAL EARNINGS', style: AppTypography.eyebrow.copyWith(color: AppColors.muted)),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'R${totalEarned.toStringAsFixed(2)}',
                        style: AppTypography.displayLarge.copyWith(color: AppColors.primary, fontSize: 38),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(PhosphorIcons.receipt(PhosphorIconsStyle.fill), size: 13, color: AppColors.muted),
                          const SizedBox(width: 5),
                          Text('$orderCount completed orders', style: AppTypography.bodySmall.copyWith(color: AppColors.muted, letterSpacing: 0)),
                        ],
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
            ),

            // This week + pending cards
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: ToltaCard(
                        hasBorder: true,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28, height: 28,
                                  decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.12), borderRadius: AppRadius.smBr),
                                  child: Icon(PhosphorIcons.trendUp(PhosphorIconsStyle.fill), size: 14, color: AppColors.success),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text('This Week', style: AppTypography.caption.copyWith(letterSpacing: 0)),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text('R${weekEarned.toStringAsFixed(0)}', style: AppTypography.headingSmall),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ToltaCard(
                        hasBorder: true,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28, height: 28,
                                  decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.12), borderRadius: AppRadius.smBr),
                                  child: Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill), size: 14, color: AppColors.warning),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text('Pending', style: AppTypography.caption.copyWith(letterSpacing: 0)),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text('R${pendingValue.toStringAsFixed(0)}', style: AppTypography.headingSmall),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate(delay: 80.ms).fadeIn(duration: 300.ms),
            ),

            // Paystack payout info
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
                        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: AppRadius.smBr),
                        child: Icon(PhosphorIcons.bank(PhosphorIconsStyle.fill), size: 20, color: const Color(0xFF92700A)),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Paystack Auto-Settlement', style: AppTypography.labelMedium),
                            Text('Funds settle T+1 to your bank automatically', style: AppTypography.caption.copyWith(letterSpacing: 0)),
                          ],
                        ),
                      ),
                      ToltaStatusBadge(label: 'Auto', variant: ToltaBadgeVariant.success),
                    ],
                  ),
                ),
              ).animate(delay: 120.ms).fadeIn(duration: 300.ms),
            ),

            // Recent completed orders
            if (delivered.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.md),
                  child: Text('Completed Orders', style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
                ).animate(delay: 160.ms).fadeIn(duration: 300.ms),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final o = delivered[i];
                    final ref_ = o['paymentRef'] as String? ?? o['id'].toString().substring(0, 8).toUpperCase();
                    final total = (o['total'] as num?)?.toDouble() ?? 0.0;
                    final ts = o['createdAt'] as Timestamp?;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: AppRadius.mdBr,
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Icon(PhosphorIcons.checkCircle(PhosphorIconsStyle.fill), size: 16, color: AppColors.success),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                ref_.length > 16 ? ref_.substring(0, 16) : ref_,
                                style: AppTypography.labelMedium,
                              ),
                            ),
                            Text(_timeAgo(ts), style: AppTypography.caption.copyWith(letterSpacing: 0)),
                            const SizedBox(width: AppSpacing.md),
                            Text('R${total.toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 14, color: AppColors.success)),
                          ],
                        ),
                      ).animate(delay: Duration(milliseconds: 180 + i * 40)).fadeIn(duration: 250.ms),
                    );
                  },
                  childCount: delivered.length,
                ),
              ),
            ],

            if (delivered.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxxl),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(PhosphorIcons.coins(), size: 40, color: AppColors.muted),
                        const SizedBox(height: AppSpacing.lg),
                        Text('No completed orders yet', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
          ],
        ),
      ),
    );
  }
}
