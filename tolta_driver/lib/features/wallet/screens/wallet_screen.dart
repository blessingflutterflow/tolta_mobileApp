import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  double _balance = 0.0;
  double _totalEarned = 0.0;
  double _pendingPayout = 0.0;
  bool _loading = true;
  List<Earning> _earnings = [];
  StreamSubscription? _walletSub;
  StreamSubscription? _earningsSub;

  @override
  void initState() {
    super.initState();
    _loadWalletData();
  }

  @override
  void dispose() {
    _walletSub?.cancel();
    _earningsSub?.cancel();
    super.dispose();
  }

  void _loadWalletData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Subscribe to wallet
    _walletSub = FirebaseFirestore.instance
        .collection('drivers')
        .doc(user.uid)
        .collection('wallet')
        .doc('main')
        .snapshots()
        .listen((snap) {
      if (snap.exists && mounted) {
        final data = snap.data()!;
        setState(() {
          _balance = (data['balance'] ?? 0.0).toDouble();
          _totalEarned = (data['totalEarned'] ?? 0.0).toDouble();
          _pendingPayout = (data['pendingPayout'] ?? 0.0).toDouble();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    });

    // Subscribe to earnings
    _earningsSub = FirebaseFirestore.instance
        .collection('driver_earnings')
        .where('driverId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen((snap) {
      final earnings = snap.docs.map((d) => Earning.fromFirestore(d)).toList();
      if (mounted) {
        setState(() => _earnings = earnings);
      }
    });
  }

  String _formatMoney(double amount) {
    return 'R${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : CustomScrollView(
                slivers: [
                  // App Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: [
                          Icon(
                            PhosphorIcons.wallet(),
                            color: AppColors.primary,
                            size: 28,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            'My Wallet',
                            style: AppTypography.headingMedium.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Balance Card
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, Color(0xFFFFE066)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: AppRadius.lgBr,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Available Balance',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.dark.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _formatMoney(_balance),
                            style: AppTypography.headingLarge.copyWith(
                              color: AppColors.dark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatBox(
                                  'Total Earned',
                                  _formatMoney(_totalEarned),
                                  PhosphorIcons.currencyCircleDollar(),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _buildStatBox(
                                  'Pending',
                                  _formatMoney(_pendingPayout),
                                  PhosphorIcons.clock(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),
                  ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xl),
                  ),

                  // Earnings History Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Earnings History',
                            style: AppTypography.headingSmall.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          if (_earnings.isNotEmpty)
                            Text(
                              '${_earnings.length} transactions',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.md),
                  ),

                  // Earnings List
                  _earnings.isEmpty
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  PhosphorIcons.receipt(),
                                  size: 64,
                                  color: AppColors.muted.withOpacity(0.5),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'No earnings yet',
                                  style: AppTypography.bodyLarge.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Complete deliveries to start earning',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.muted.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final earning = _earnings[index];
                              return _buildEarningItem(earning);
                            },
                            childCount: _earnings.length,
                          ),
                        ),
                ],
              ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.dark.withOpacity(0.1),
        borderRadius: AppRadius.mdBr,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.dark.withOpacity(0.7)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.dark,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.dark.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningItem(Earning earning) {
    final isPositive = earning.amount > 0;
    final dateFormat = DateFormat('MMM d, HH:mm');

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.1),
        borderRadius: AppRadius.mdBr,
        border: Border.all(
          color: AppColors.divider.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _getTypeColor(earning.type).withOpacity(0.1),
              borderRadius: AppRadius.mdBr,
            ),
            child: Icon(
              _getTypeIcon(earning.type),
              color: _getTypeColor(earning.type),
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getTypeLabel(earning.type),
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateFormat.format(earning.createdAt),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                if (earning.orderId != null)
                  Text(
                    'Order #${earning.orderId!.substring(0, 8)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.muted.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${isPositive ? '+' : ''}${_formatMoney(earning.amount)}',
            style: AppTypography.labelLarge.copyWith(
              color: isPositive ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    return switch (type) {
      'delivery' => AppColors.success,
      'bonus' => AppColors.primary,
      'tip' => Colors.purple,
      'payout' => AppColors.error,
      _ => AppColors.muted,
    };
  }

  IconData _getTypeIcon(String type) {
    return switch (type) {
      'delivery' => PhosphorIcons.moped(),
      'bonus' => PhosphorIcons.gift(),
      'tip' => PhosphorIcons.coin(),
      'payout' => PhosphorIcons.bank(),
      _ => PhosphorIcons.currencyDollar(),
    };
  }

  String _getTypeLabel(String type) {
    return switch (type) {
      'delivery' => 'Delivery Fee',
      'bonus' => 'Bonus',
      'tip' => 'Customer Tip',
      'payout' => 'Payout',
      _ => 'Earning',
    };
  }
}

class Earning {
  final String id;
  final String driverId;
  final String? orderId;
  final double amount;
  final String type;
  final String status;
  final DateTime createdAt;

  Earning({
    required this.id,
    required this.driverId,
    this.orderId,
    required this.amount,
    required this.type,
    required this.status,
    required this.createdAt,
  });

  factory Earning.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Earning(
      id: doc.id,
      driverId: data['driverId'] ?? '',
      orderId: data['orderId'],
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: data['type'] ?? 'unknown',
      status: data['status'] ?? 'unknown',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }
}
