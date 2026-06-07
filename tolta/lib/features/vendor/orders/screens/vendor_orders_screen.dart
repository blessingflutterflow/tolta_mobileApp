import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_badge.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_card.dart';
import '../providers/vendor_orders_provider.dart';

class VendorOrdersScreen extends ConsumerStatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  ConsumerState<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends ConsumerState<VendorOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> all, int tab) {
    switch (tab) {
      case 0: return all.where((o) => o['status'] == 'placed').toList();
      // Active = vendor is working on it OR driver is en route
      case 1: return all.where((o) =>
          ['confirmed', 'preparing', 'ready', 'on_the_way'].contains(o['status'])
        ).toList();
      default: return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = ref.watch(vendorOrdersStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'Incoming Orders',
        variant: ToltaAppBarVariant.light,
        showBack: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: stream.when(
            data: (all) => TabBar(
              controller: _tabs,
              labelStyle: AppTypography.labelMedium,
              unselectedLabelStyle: AppTypography.bodyMedium,
              labelColor: AppColors.dark,
              unselectedLabelColor: AppColors.muted,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.5,
              tabs: [
                _TabItem(label: 'New',    count: _filter(all, 0).length),
                _TabItem(label: 'Active', count: _filter(all, 1).length),
                const Tab(text: 'All'),
              ],
            ),
            loading: () => TabBar(
              controller: _tabs,
              tabs: const [Tab(text: 'New'), Tab(text: 'Active'), Tab(text: 'All')],
            ),
            error: (_, _) => TabBar(
              controller: _tabs,
              tabs: const [Tab(text: 'New'), Tab(text: 'Active'), Tab(text: 'All')],
            ),
          ),
        ),
        bottomHeight: 46,
      ),
      body: stream.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (all) => TabBarView(
          controller: _tabs,
          children: List.generate(3, (i) => _OrdersList(orders: _filter(all, i))),
        ),
      ),
    );
  }
}

// ─── Tab label with count badge ───────────────────────────────────────────────

class _TabItem extends StatelessWidget {
  final String label;
  final int count;
  const _TabItem({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.pillBr),
              child: Text('$count', style: AppTypography.caption.copyWith(color: AppColors.dark, fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 0)),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Orders list ──────────────────────────────────────────────────────────────

class _OrdersList extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  const _OrdersList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 64, height: 64, decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.pillBr), child: Icon(PhosphorIcons.receipt(), size: 28, color: AppColors.muted)),
            const SizedBox(height: AppSpacing.lg),
            Text('No orders here', style: AppTypography.headingSmall),
            const SizedBox(height: AppSpacing.sm),
            Text('New orders will appear here.', style: AppTypography.bodyMedium.copyWith(color: AppColors.muted)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.xl),
      itemCount: orders.length,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: _LiveOrderCard(order: orders[i])
            .animate(delay: Duration(milliseconds: i * 60))
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.08, end: 0),
      ),
    );
  }
}

// ─── Driver status row (shown on vendor card when order is 'ready') ───────────

class _DriverStatusRow extends StatelessWidget {
  final String? deliveryStatus;
  const _DriverStatusRow({this.deliveryStatus});

  @override
  Widget build(BuildContext context) {
    switch (deliveryStatus) {
      case 'assigned':
        return Row(children: [
          const SizedBox(
            width: 14, height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation(AppColors.muted),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('Driver assigned — waiting for acceptance…',
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.muted, letterSpacing: 0)),
        ]);

      case 'accepted':
        return Row(children: [
          Icon(PhosphorIcons.motorcycle(PhosphorIconsStyle.fill),
              size: 14, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Text('Driver accepted — heading to you for pickup',
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.primary, letterSpacing: 0)),
        ]);

      default:
        return Row(children: [
          const SizedBox(
            width: 14, height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation(AppColors.muted),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('Waiting for driver assignment…',
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.muted, letterSpacing: 0)),
        ]);
    }
  }
}

// ─── Live order card (reads from Firestore map) ───────────────────────────────

class _LiveOrderCard extends StatefulWidget {
  final Map<String, dynamic> order;
  const _LiveOrderCard({required this.order});

  @override
  State<_LiveOrderCard> createState() => _LiveOrderCardState();
}

class _LiveOrderCardState extends State<_LiveOrderCard> {
  late String _status;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _status = widget.order['status'] as String? ?? 'placed';
  }

  @override
  void didUpdateWidget(_LiveOrderCard old) {
    super.didUpdateWidget(old);
    _status = widget.order['status'] as String? ?? _status;
  }

  ToltaBadgeVariant get _badgeVariant {
    switch (_status) {
      case 'placed':     return ToltaBadgeVariant.primary;
      case 'confirmed':  return ToltaBadgeVariant.info;
      case 'preparing':  return ToltaBadgeVariant.warning;
      case 'ready':      return ToltaBadgeVariant.success;
      case 'on_the_way': return ToltaBadgeVariant.info;
      case 'delivered':  return ToltaBadgeVariant.muted;
      default:           return ToltaBadgeVariant.error;
    }
  }

  String get _badgeLabel {
    switch (_status) {
      case 'placed':     return 'New';
      case 'confirmed':  return 'Accepted';
      case 'preparing':  return 'Preparing';
      case 'ready':      return 'Ready';
      case 'on_the_way': return 'With Driver';
      case 'delivered':  return 'Delivered';
      default:           return _status;
    }
  }

  /// Vendor only drives the order up to 'ready'.
  /// From 'ready' onward the driver owns the status — vendor has no actions.
  String get _nextStatus {
    switch (_status) {
      case 'placed':    return 'confirmed'; // Accept → confirmed
      case 'confirmed': return 'ready';     // Mark ready → driver picks up
      default:          return '';
    }
  }

  String get _actionLabel {
    switch (_status) {
      case 'placed':    return 'Accept Order';
      case 'confirmed': return 'Mark as Ready';
      default:          return '';
    }
  }

  Future<void> _advance() async {
    final next = _nextStatus;
    if (next.isEmpty || _updating) return;
    setState(() => _updating = true);
    await FirestoreService.updateOrderStatus(widget.order['id'] as String, next);
    if (mounted) setState(() { _status = next; _updating = false; });
  }

  List<Map<String, dynamic>> get _items {
    final raw = widget.order['items'];
    if (raw == null) return [];
    return List<Map<String, dynamic>>.from(raw as List);
  }

  String get _orderNumber {
    final ref = widget.order['paymentRef'] as String? ?? '';
    return ref.isNotEmpty ? ref : widget.order['id'].toString().substring(0, 8).toUpperCase();
  }

  String get _relativeTime {
    final ts = widget.order['createdAt'];
    if (ts == null) return 'just now';
    DateTime dt;
    try {
      dt = (ts as dynamic).toDate() as DateTime;
    } catch (_) {
      return 'just now';
    }
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24)   return '${diff.inHours} hr ago';
    return '${diff.inDays} days ago';
  }

  @override
  Widget build(BuildContext context) {
    return ToltaCard(
      hasBorder: _status == 'placed',
      padding: EdgeInsets.zero,
      shadows: _status == 'placed' ? AppShadows.primary : AppShadows.card,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(_orderNumber, style: AppTypography.labelLarge),
                        const SizedBox(width: AppSpacing.sm),
                        ToltaStatusBadge(label: _badgeLabel, variant: _badgeVariant),
                      ]),
                      const SizedBox(height: 3),
                      Text(widget.order['deliveryAddress'] as String? ?? '', style: AppTypography.bodySmall.copyWith(color: AppColors.muted, letterSpacing: 0), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('R${((widget.order['total'] as num?) ?? 0).toStringAsFixed(2)}', style: AppTypography.priceText.copyWith(fontSize: 15)),
                    Text(_relativeTime, style: AppTypography.caption.copyWith(letterSpacing: 0)),
                  ],
                ),
              ],
            ),
          ),
          // Items
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.smBr),
                child: Column(
                  children: _items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Text('${item['quantity']}×  ${item['name']}', style: AppTypography.bodySmall.copyWith(letterSpacing: 0)),
                        const Spacer(),
                        Text('R${((item['price'] as num) * (item['quantity'] as num)).toStringAsFixed(2)}', style: AppTypography.labelSmall.copyWith(color: AppColors.dark)),
                      ],
                    ),
                  )).toList(),
                ),
              ),
            ),
          // Action row — only vendor-actionable statuses get buttons.
          // 'ready' and beyond belong to the driver; show read-only info instead.
          if (_status == 'placed' || _status == 'confirmed') ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  if (_status == 'placed') ...[
                    Expanded(
                      child: ToltaButton(
                        label: 'Decline',
                        variant: ToltaButtonVariant.outlined,
                        fullWidth: true,
                        onTap: () => FirestoreService.updateOrderStatus(
                            widget.order['id'] as String, 'cancelled'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    flex: _status == 'placed' ? 2 : 1,
                    child: ToltaButton(
                      label: _updating ? '' : _actionLabel,
                      variant: ToltaButtonVariant.primary,
                      fullWidth: true,
                      loading: _updating,
                      onTap: _advance,
                      leadingIcon: _updating
                          ? null
                          : Icon(
                              _status == 'placed'
                                  ? PhosphorIcons.checkSquare(PhosphorIconsStyle.fill)
                                  : PhosphorIcons.check(PhosphorIconsStyle.bold),
                              size: 15,
                              color: AppColors.dark,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_status == 'ready') ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              child: _DriverStatusRow(
                deliveryStatus: widget.order['deliveryStatus'] as String?,
              ),
            ),
          ] else if (_status == 'on_the_way') ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              child: Row(
                children: [
                  Icon(PhosphorIcons.truck(PhosphorIconsStyle.fill),
                      size: 14, color: AppColors.success),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Driver is on the way to customer',
                    style: AppTypography.bodySmall.copyWith(
                        color: AppColors.success, letterSpacing: 0),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
