import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_button.dart';

// ─── Provider ─────────────────────────────────────────────────────────────────

final consumerOrdersProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value([]);
  return FirebaseFirestore.instance
      .collection('orders')
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});

// ─── Screen ───────────────────────────────────────────────────────────────────

class ConsumerOrdersScreen extends ConsumerWidget {
  const ConsumerOrdersScreen({super.key});

  bool _isActive(String status) =>
      ['pending_payment', 'placed', 'confirmed', 'preparing', 'ready', 'on_the_way']
          .contains(status);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(consumerOrdersProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'My Orders',
        variant: ToltaAppBarVariant.light,
        showBack: false,
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) {
          if (orders.isEmpty) return const _EmptyOrders();

          final active = orders.where((o) => _isActive(o['status'] ?? '')).toList();
          final past   = orders.where((o) => !_isActive(o['status'] ?? '')).toList();

          return ListView(
            padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xxxl),
            children: [
              if (active.isNotEmpty) ...[
                _SectionLabel('Active'),
                const SizedBox(height: AppSpacing.md),
                ...active.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
                      child: _OrderCard(order: e.value)
                          .animate(delay: Duration(milliseconds: e.key * 80))
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.1, end: 0),
                    )),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (past.isNotEmpty) ...[
                _SectionLabel('Past orders'),
                const SizedBox(height: AppSpacing.md),
                ...past.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
                      child: _OrderCard(order: e.value)
                          .animate(delay: Duration(milliseconds: (active.length + e.key) * 80))
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.1, end: 0),
                    )),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.pillBr),
              child: Icon(PhosphorIcons.receipt(), size: 34, color: AppColors.muted),
            ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
            const SizedBox(height: AppSpacing.xl),
            Text('No orders yet', style: AppTypography.headingMedium)
                .animate(delay: 100.ms).fadeIn(duration: 300.ms),
            const SizedBox(height: AppSpacing.sm),
            Text('Your order history will appear here.',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                textAlign: TextAlign.center)
                .animate(delay: 160.ms).fadeIn(duration: 300.ms),
            const SizedBox(height: AppSpacing.xxxl),
            ToltaButton(
              label: 'Start Shopping',
              variant: ToltaButtonVariant.dark,
              onTap: () => context.go('/home'),
              leadingIcon: Icon(PhosphorIcons.house(), size: 16, color: AppColors.white),
            ).animate(delay: 220.ms).fadeIn(duration: 300.ms),
          ],
        ),
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Text(label, style: AppTypography.sectionTitle),
    );
  }
}

// ─── Order card ───────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  const _OrderCard({required this.order});

  String get _orderId    => order['id'] as String? ?? '';
  String get _status     => order['status'] as String? ?? 'placed';
  double get _total      => (order['total'] as num?)?.toDouble() ?? 0.0;
  String get _paymentRef => order['paymentRef'] as String? ?? '';
  String get _address    => order['deliveryAddress'] as String? ?? '';

  bool get _isActive => ['pending_payment', 'placed', 'confirmed', 'preparing', 'ready', 'on_the_way'].contains(_status);

  ToltaBadgeVariant get _badgeVariant {
    switch (_status) {
      case 'pending_payment': return ToltaBadgeVariant.warning;
      case 'placed':          return ToltaBadgeVariant.primary;
      case 'confirmed':       return ToltaBadgeVariant.info;
      case 'preparing':       return ToltaBadgeVariant.warning;
      case 'ready':           return ToltaBadgeVariant.success;
      case 'on_the_way':      return ToltaBadgeVariant.info;
      case 'delivered':       return ToltaBadgeVariant.success;
      default:                return ToltaBadgeVariant.muted;
    }
  }

  String get _statusLabel {
    switch (_status) {
      case 'placed':           return 'Order Placed';
      case 'confirmed':        return 'Confirmed';
      case 'preparing':        return 'Preparing';
      case 'ready':            return 'Ready';
      case 'on_the_way':       return 'On the Way';
      case 'delivered':        return 'Delivered';
      case 'pending_payment':  return 'Pending Payment';
      case 'cancelled':        return 'Cancelled';
      default:                 return _status;
    }
  }

  String _relativeTime() {
    final ts = order['createdAt'];
    if (ts == null) return 'Just now';
    DateTime dt;
    try { dt = (ts as Timestamp).toDate(); } catch (_) { return 'Just now'; }
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }

  String get _displayRef =>
      _paymentRef.isNotEmpty ? _paymentRef : _orderId.substring(0, 8).toUpperCase();

  List<Map<String, dynamic>> get _items {
    final raw = order['items'];
    if (raw == null) return [];
    return List<Map<String, dynamic>>.from(raw as List);
  }

  String get _itemsSummary {
    if (_items.isEmpty) return '';
    if (_items.length == 1) return _items.first['name'] as String? ?? '';
    if (_items.length == 2) return '${_items[0]['name']}, ${_items[1]['name']}';
    return '${_items[0]['name']}, ${_items[1]['name']}  +${_items.length - 2} more';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.lgBr,
        border: Border.all(
          color: _isActive ? AppColors.primary : AppColors.divider,
          width: _isActive ? 1.5 : 1,
        ),
        boxShadow: _isActive ? AppShadows.primary : AppShadows.card,
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: AppColors.dark, borderRadius: AppRadius.smBr),
                  child: Icon(PhosphorIcons.receipt(), size: 16, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_displayRef, style: AppTypography.labelLarge),
                      Text(_relativeTime(), style: AppTypography.caption.copyWith(letterSpacing: 0)),
                    ],
                  ),
                ),
                ToltaStatusBadge(label: _statusLabel, variant: _badgeVariant),
              ],
            ),
          ),
          // Items + address
          if (_itemsSummary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Icon(PhosphorIcons.package(), size: 13, color: AppColors.muted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _itemsSummary,
                      style: AppTypography.bodySmall.copyWith(letterSpacing: 0),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          if (_address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Icon(PhosphorIcons.mapPin(), size: 13, color: AppColors.muted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _address,
                      style: AppTypography.caption.copyWith(letterSpacing: 0),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          // Footer
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Text('R${_total.toStringAsFixed(2)}',
                    style: AppTypography.priceText.copyWith(fontSize: 16)),
                const Spacer(),
                if (_status == 'pending_payment')
                  Row(
                    children: [
                      const SizedBox(
                        width: 12, height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          valueColor: AlwaysStoppedAnimation(AppColors.muted),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Processing payment',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.muted, letterSpacing: 0,
                        ),
                      ),
                    ],
                  )
                else if (_isActive)
                  ToltaButton(
                    label: 'Track Order',
                    variant: ToltaButtonVariant.dark,
                    size: ToltaButtonSize.small,
                    onTap: () => context.push('/order/$_orderId', extra: _orderId),
                    leadingIcon: Icon(PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                        size: 13, color: AppColors.white),
                  )
                else
                  ToltaButton(
                    label: 'Reorder',
                    variant: ToltaButtonVariant.outlined,
                    size: ToltaButtonSize.small,
                    onTap: () {},
                    leadingIcon: Icon(PhosphorIcons.arrowCounterClockwise(PhosphorIconsStyle.bold),
                        size: 13, color: AppColors.dark),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
