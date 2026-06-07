import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_button.dart';

// The payment WebView returns `true` only after detecting Paystack's success
// redirect URL — that IS the payment confirmation.  We navigate here because
// the payment is done; there's no reason to wait for the webhook before
// showing the consumer their success screen.  Vendor-side protection is
// handled separately (vendorOrdersStreamProvider filters 'pending_payment').

class OrderConfirmScreen extends StatefulWidget {
  final String? orderId;
  const OrderConfirmScreen({super.key, this.orderId});

  @override
  State<OrderConfirmScreen> createState() => _OrderConfirmScreenState();
}

class _OrderConfirmScreenState extends State<OrderConfirmScreen> {
  late final String _orderNumber;

  @override
  void initState() {
    super.initState();
    _orderNumber = widget.orderId != null && widget.orderId!.isNotEmpty
        ? widget.orderId!.substring(0, 8).toUpperCase()
        : 'TB-${(DateTime.now().millisecondsSinceEpoch % 9000 + 1000)}';
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  }

  @override
  void dispose() {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ConfirmedView(orderNumber: _orderNumber, orderId: widget.orderId);
  }
}

// ─── Success screen ───────────────────────────────────────────────────────────

class _ConfirmedView extends StatelessWidget {
  final String orderNumber;
  final String? orderId;
  const _ConfirmedView({required this.orderNumber, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Column(
          children: [
            // ── Main content ────────────────────────────────────────────────
            Expanded(
              child: Center(
                child: Padding(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated checkmark
                      Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: AppColors.dark,
                              borderRadius: AppRadius.xlBr,
                              boxShadow: AppShadows.lg,
                            ),
                            child: Icon(
                              PhosphorIcons.check(PhosphorIconsStyle.bold),
                              size: 38,
                              color: AppColors.primary,
                            ),
                          )
                          .animate()
                          .scale(
                            begin: const Offset(0.2, 0.2),
                            end: const Offset(1.0, 1.0),
                            duration: 700.ms,
                            curve: Curves.elasticOut,
                          )
                          .fadeIn(duration: 300.ms),

                      const SizedBox(height: AppSpacing.xxxl),

                      Text(
                            'Order placed!',
                            style: AppTypography.headingLarge,
                            textAlign: TextAlign.center,
                          )
                          .animate(delay: 300.ms)
                          .fadeIn(duration: 350.ms)
                          .slideY(begin: 0.25, end: 0),

                      const SizedBox(height: AppSpacing.sm),

                      Text(
                        "We've confirmed your order and it's being prepared.",
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.dark.withValues(alpha: 0.55),
                        ),
                        textAlign: TextAlign.center,
                      ).animate(delay: 380.ms).fadeIn(duration: 350.ms),

                      const SizedBox(height: AppSpacing.xxxl),

                      // ETA card
                      Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: AppColors.dark,
                              borderRadius: AppRadius.lgBr,
                              boxShadow: AppShadows.md,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ESTIMATED DELIVERY',
                                  style: AppTypography.eyebrow.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '25–35 min',
                                  style: AppTypography.priceLarge.copyWith(
                                    color: AppColors.primary,
                                    fontSize: 36,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Icon(
                                      PhosphorIcons.truck(
                                        PhosphorIconsStyle.fill,
                                      ),
                                      size: 14,
                                      color: AppColors.white.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Driver will be assigned shortly',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.white.withValues(
                                          alpha: 0.5,
                                        ),
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                          .animate(delay: 500.ms)
                          .fadeIn(duration: 350.ms)
                          .slideY(begin: 0.2, end: 0),

                      const SizedBox(height: AppSpacing.lg),

                      // Order number chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dark.withValues(alpha: 0.12),
                          borderRadius: AppRadius.pillBr,
                          border: Border.all(
                            color: AppColors.dark.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Order  ',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.dark.withValues(alpha: 0.55),
                                letterSpacing: 0,
                              ),
                            ),
                            Text(orderNumber, style: AppTypography.labelMedium),
                          ],
                        ),
                      ).animate(delay: 620.ms).fadeIn(duration: 350.ms),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom actions ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg + bottomPad,
              ),
              child: Column(
                children: [
                  if (orderId != null && orderId!.isNotEmpty)
                    ToltaButton(
                      label: 'Track Order',
                      variant: ToltaButtonVariant.outlined,
                      fullWidth: true,
                      size: ToltaButtonSize.large,
                      onTap: () =>
                          context.push('/order/$orderId', extra: orderId),
                      leadingIcon: Icon(
                        PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                        size: 16,
                        color: AppColors.dark,
                      ),
                    ).animate(delay: 720.ms).fadeIn(duration: 350.ms),
                  const SizedBox(height: AppSpacing.md),
                  ToltaButton(
                    label: 'Back to Home',
                    variant: ToltaButtonVariant.dark,
                    fullWidth: true,
                    size: ToltaButtonSize.large,
                    onTap: () => context.go(AppRoutes.home),
                  ).animate(delay: 800.ms).fadeIn(duration: 350.ms),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
