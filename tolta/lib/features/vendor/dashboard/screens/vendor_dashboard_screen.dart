import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_card.dart';
import '../../../vendor/orders/providers/vendor_orders_provider.dart';

// ─── Extra providers ──────────────────────────────────────────────────────────

final _vendorProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('vendors')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? s.data() : null);
});

final _activeProductCountProvider = StreamProvider<int>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(0);
  return FirebaseFirestore.instance
      .collection('products')
      .where('vendorId', isEqualTo: uid)
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((s) => s.size);
});

// ─── Helpers ──────────────────────────────────────────────────────────────────

bool _isToday(Map<String, dynamic> order) {
  final ts = order['createdAt'] as Timestamp?;
  if (ts == null) return false;
  final d = ts.toDate();
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

List<double> _weeklyEarnings(List<Map<String, dynamic>> orders) {
  final earnings = List<double>.filled(7, 0.0);
  final now = DateTime.now();
  for (final o in orders) {
    if (o['status'] != 'delivered') continue;
    final ts = o['createdAt'] as Timestamp?;
    if (ts == null) continue;
    final d = ts.toDate();
    if (now.difference(d).inDays >= 7) continue;
    final day = d.weekday - 1; // 0=Mon … 6=Sun
    earnings[day] += (o['total'] as num?)?.toDouble() ?? 0.0;
  }
  return earnings;
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class VendorDashboardScreen extends ConsumerWidget {
  const VendorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync  = ref.watch(vendorOrdersStreamProvider);
    final profileAsync = ref.watch(_vendorProfileProvider);
    final productCount = ref.watch(_activeProductCountProvider).valueOrNull ?? 0;

    final orders    = ordersAsync.valueOrNull ?? [];
    final profile   = profileAsync.valueOrNull;
    final storeName = profile?['storeName'] as String? ?? 'My Store';
    final isOpen    = profile?['isOpen'] as bool? ?? true;

    // Derived stats
    final todayOrders   = orders.where(_isToday).length;
    final todayEarnings = orders
        .where((o) => _isToday(o) && o['status'] == 'delivered')
        .fold(0.0, (s, o) => s + ((o['total'] as num?)?.toDouble() ?? 0.0));
    final pending    = orders.where((o) => o['status'] == 'placed').length;
    final weekChart  = _weeklyEarnings(orders);
    final weekTotal  = weekChart.fold(0.0, (s, e) => s + e);
    final recentActive = orders
        .where((o) => ['placed', 'confirmed', 'preparing', 'ready'].contains(o['status']))
        .take(4)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Dark header
          SliverToBoxAdapter(
            child: _DashHeader(
              storeName: storeName,
              isOpen: isOpen,
            ),
          ),

          // Stats grid
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
              child: _StatsGrid(
                todayOrders: todayOrders,
                todayEarnings: todayEarnings,
                pending: pending,
                activeProducts: productCount,
              ),
            ).animate(delay: 80.ms).fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
          ),

          // Quick actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
              child: _QuickActions(),
            ).animate(delay: 140.ms).fadeIn(duration: 300.ms),
          ),

          // Weekly chart
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
              child: _WeeklyChart(earnings: weekChart, weekTotal: weekTotal),
            ).animate(delay: 200.ms).fadeIn(duration: 300.ms),
          ),

          // Recent active orders
          if (recentActive.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
                child: _RecentOrders(orders: recentActive),
              ).animate(delay: 260.ms).fadeIn(duration: 300.ms),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _DashHeader extends StatelessWidget {
  final String storeName;
  final bool isOpen;
  const _DashHeader({required this.storeName, required this.isOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.dark,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        MediaQuery.of(context).padding.top + AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.pillBr),
                alignment: Alignment.center,
                child: Text(
                  storeName.isNotEmpty ? storeName[0].toUpperCase() : 'V',
                  style: AppTypography.headingSmall.copyWith(color: AppColors.dark),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(storeName, style: AppTypography.labelLarge.copyWith(color: AppColors.white)),
                    Text('Vendor Dashboard', style: AppTypography.caption.copyWith(color: AppColors.muted, letterSpacing: 0)),
                  ],
                ),
              ),
              ToltaStatusBadge(label: isOpen ? 'Open' : 'Closed', variant: isOpen ? ToltaBadgeVariant.success : ToltaBadgeVariant.muted),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Today, ${_todayLabel()}',
            style: AppTypography.eyebrow.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Good to see you 👋', style: AppTypography.headingMedium.copyWith(color: AppColors.white)),
        ],
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${now.day} ${m[now.month - 1]}';
  }
}

// ─── Stats grid ───────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final int todayOrders;
  final double todayEarnings;
  final int pending;
  final int activeProducts;

  const _StatsGrid({
    required this.todayOrders,
    required this.todayEarnings,
    required this.pending,
    required this.activeProducts,
  });

  @override
  Widget build(BuildContext context) {
    final stats = [
      _Stat(label: "Today's orders",   value: '$todayOrders',                            icon: PhosphorIcons.receipt(PhosphorIconsStyle.fill),    color: AppColors.info),
      _Stat(label: "Today's earnings", value: 'R${todayEarnings.toStringAsFixed(0)}',    icon: PhosphorIcons.coins(PhosphorIconsStyle.fill),      color: AppColors.success, accent: true),
      _Stat(label: 'Pending',          value: '$pending',                                 icon: PhosphorIcons.clock(PhosphorIconsStyle.fill),      color: AppColors.warning),
      _Stat(label: 'Active products',  value: '$activeProducts',                          icon: PhosphorIcons.package(PhosphorIconsStyle.fill),    color: AppColors.primary),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.4,
      children: stats.map((s) => _StatCard(stat: s)).toList(),
    );
  }
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool accent;
  const _Stat({required this.label, required this.value, required this.icon, required this.color, this.accent = false});
}

class _StatCard extends StatelessWidget {
  final _Stat stat;
  const _StatCard({required this.stat});

  @override
  Widget build(BuildContext context) {
    return ToltaCard(
      hasBorder: true,
      color: stat.accent ? AppColors.primary : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: stat.accent ? AppColors.dark.withValues(alpha: 0.12) : stat.color.withValues(alpha: 0.12),
              borderRadius: AppRadius.smBr,
            ),
            child: Icon(stat.icon, size: 16, color: stat.accent ? AppColors.dark : stat.color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stat.value, style: AppTypography.headingMedium.copyWith(color: stat.accent ? AppColors.dark : null)),
              Text(stat.label, style: AppTypography.caption.copyWith(color: stat.accent ? AppColors.dark.withValues(alpha: 0.6) : null, letterSpacing: 0)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Quick actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick actions', style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: ToltaButton(
                label: 'Add Product',
                variant: ToltaButtonVariant.dark,
                fullWidth: true,
                onTap: () => context.push(AppRoutes.vendorProductAdd),
                leadingIcon: Icon(PhosphorIcons.plusCircle(PhosphorIconsStyle.fill), size: 16, color: AppColors.white),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: ToltaButton(
                label: 'View Orders',
                variant: ToltaButtonVariant.outlined,
                fullWidth: true,
                onTap: () => context.go(AppRoutes.vendorOrders),
                leadingIcon: Icon(PhosphorIcons.receipt(), size: 16, color: AppColors.dark),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Weekly earnings chart ────────────────────────────────────────────────────

class _WeeklyChart extends StatelessWidget {
  final List<double> earnings;
  final double weekTotal;
  const _WeeklyChart({required this.earnings, required this.weekTotal});

  @override
  Widget build(BuildContext context) {
    final maxVal = earnings.reduce((a, b) => a > b ? a : b);
    const barMaxH = 72.0;
    final todayIdx = DateTime.now().weekday - 1;
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return ToltaCard(
      hasBorder: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Weekly Earnings', style: AppTypography.labelLarge),
              Text(
                weekTotal > 0 ? 'R${weekTotal.toStringAsFixed(0)} this week' : 'No deliveries yet',
                style: AppTypography.bodySmall.copyWith(
                  color: weekTotal > 0 ? AppColors.success : AppColors.muted,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final h = maxVal > 0 ? (earnings[i] / maxVal) * barMaxH : 0.0;
              final isToday = i == todayIdx;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isToday && earnings[i] > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      margin: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(color: AppColors.dark, borderRadius: AppRadius.xsBr),
                      child: Text(
                        'R${earnings[i].toStringAsFixed(0)}',
                        style: AppTypography.caption.copyWith(color: AppColors.primary, fontSize: 9, letterSpacing: 0),
                      ),
                    ),
                  AnimatedContainer(
                    duration: 600.ms,
                    width: 28,
                    height: h > 0 ? h : 4,
                    decoration: BoxDecoration(
                      color: isToday ? AppColors.primary : (h > 0 ? AppColors.surface : AppColors.divider),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      border: isToday || h > 0 ? null : Border.all(color: AppColors.divider),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    days[i],
                    style: AppTypography.caption.copyWith(
                      color: isToday ? AppColors.dark : AppColors.muted,
                      fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─── Recent active orders ─────────────────────────────────────────────────────

class _RecentOrders extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  const _RecentOrders({required this.orders});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Active Orders', style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
            GestureDetector(
              onTap: () => context.go(AppRoutes.vendorOrders),
              child: Text('View all', style: AppTypography.labelMedium.copyWith(
                color: AppColors.muted,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.muted,
              )),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...orders.map((order) {
          final status  = order['status'] as String? ?? '';
          final ref_    = order['paymentRef'] as String? ?? order['id'].toString().substring(0, 8).toUpperCase();
          final address = order['deliveryAddress'] as String? ?? '';
          final total   = (order['total'] as num?)?.toDouble() ?? 0.0;
          final items   = (order['items'] as List<dynamic>?) ?? [];
          final summary = items.isEmpty ? '' : items.length == 1
              ? (items[0]['name'] as String? ?? '')
              : '${items[0]['name']}, ${items[1]['name']}${items.length > 2 ? ' +${items.length - 2}' : ''}';

          ToltaBadgeVariant variant;
          switch (status) {
            case 'placed':    variant = ToltaBadgeVariant.primary; break;
            case 'confirmed': variant = ToltaBadgeVariant.info; break;
            case 'preparing': variant = ToltaBadgeVariant.warning; break;
            case 'ready':     variant = ToltaBadgeVariant.success; break;
            default:          variant = ToltaBadgeVariant.muted;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: AppRadius.mdBr,
                border: Border.all(color: AppColors.divider),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(ref_.length > 12 ? ref_.substring(0, 12) : ref_, style: AppTypography.labelMedium),
                            const SizedBox(width: AppSpacing.sm),
                            ToltaStatusBadge(label: status, variant: variant),
                          ],
                        ),
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(summary, style: AppTypography.bodySmall.copyWith(color: AppColors.muted, letterSpacing: 0), overflow: TextOverflow.ellipsis),
                        ],
                        if (address.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(address, style: AppTypography.caption.copyWith(letterSpacing: 0), overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text('R${total.toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 14)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
