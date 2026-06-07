import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/tolta_app_bar.dart';
import '../../../shared/widgets/tolta_badge.dart';

/// Provider for pending driver applications
final pendingDriversProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return FirebaseFirestore.instance
      .collection('drivers')
      .where('status', whereIn: ['pending_review', 'rejected'])
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});

/// Provider for approved drivers
final approvedDriversProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return FirebaseFirestore.instance
      .collection('drivers')
      .where('status', whereIn: ['approved', 'active'])
      .orderBy('approvedAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});

class DriverApplicationsScreen extends ConsumerStatefulWidget {
  const DriverApplicationsScreen({super.key});

  @override
  ConsumerState<DriverApplicationsScreen> createState() =>
      _DriverApplicationsScreenState();
}

class _DriverApplicationsScreenState
    extends ConsumerState<DriverApplicationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(pendingDriversProvider);
    final approvedAsync = ref.watch(approvedDriversProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'Driver Management',
        variant: ToltaAppBarVariant.light,
        showBack: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: TabBar(
            controller: _tabs,
            labelStyle: AppTypography.labelMedium,
            unselectedLabelStyle: AppTypography.bodyMedium,
            labelColor: AppColors.dark,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.primary,
            indicatorWeight: 2.5,
            tabs: [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Pending'),
                    pendingAsync.when(
                      data: (list) => list.isNotEmpty
                          ? Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warning,
                                borderRadius: AppRadius.pillBr,
                              ),
                              child: Text(
                                '${list.length}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.dark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const Tab(text: 'Approved'),
            ],
          ),
        ),
        bottomHeight: 46,
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // Pending Applications
          pendingAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (drivers) => _DriversList(
              drivers: drivers,
              emptyMessage: 'No pending applications',
              onTap: (driver) => _showDriverDetails(driver),
            ),
          ),
          // Approved Drivers
          approvedAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (drivers) => _DriversList(
              drivers: drivers,
              emptyMessage: 'No approved drivers yet',
              onTap: (driver) => _showDriverDetails(driver),
              showStatus: true,
            ),
          ),
        ],
      ),
    );
  }

  void _showDriverDetails(Map<String, dynamic> driver) {
    final profile = driver['profile'] as Map<String, dynamic>? ?? {};
    final status = driver['status'] as String? ?? 'unknown';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.muted.withValues(alpha: 0.3),
                    borderRadius: AppRadius.pillBr,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Status badge
              Row(
                children: [
                  ToltaStatusBadge(
                    label: status.toUpperCase(),
                    variant: _getStatusVariant(status),
                  ),
                  const Spacer(),
                  Text(
                    'ID: ${driver['id'].toString().substring(0, 8)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Driver info
              Text(
                profile['name'] ?? 'Unknown',
                style: AppTypography.headingMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              _InfoRow(
                icon: PhosphorIcons.phone(),
                label: 'Phone',
                value: profile['phone'] ?? 'N/A',
              ),
              _InfoRow(
                icon: PhosphorIcons.envelope(),
                label: 'Email',
                value: profile['email'] ?? 'N/A',
              ),
              _InfoRow(
                icon: PhosphorIcons.identificationCard(),
                label: 'ID Number',
                value: profile['idNumber'] ?? 'N/A',
              ),
              const Divider(height: AppSpacing.xxl),

              // Vehicle info
              Text('Vehicle Information', style: AppTypography.labelLarge),
              const SizedBox(height: AppSpacing.md),
              _InfoRow(
                icon: PhosphorIcons.car(),
                label: 'Type',
                value: profile['vehicleType'] ?? 'N/A',
              ),
              _InfoRow(
                icon: PhosphorIcons.notebook(),
                label: 'Registration',
                value: profile['vehicleReg'] ?? 'N/A',
              ),
              _InfoRow(
                icon: PhosphorIcons.identificationBadge(),
                label: 'License',
                value: profile['licenseNumber'] ?? 'N/A',
              ),
              const Divider(height: AppSpacing.xxl),

              // Application dates
              Text('Application Timeline', style: AppTypography.labelLarge),
              const SizedBox(height: AppSpacing.md),
              _InfoRow(
                icon: PhosphorIcons.calendar(),
                label: 'Submitted',
                value: _formatDate(driver['createdAt']),
              ),
              if (driver['approvedAt'] != null)
                _InfoRow(
                  icon: PhosphorIcons.checkCircle(),
                  label: 'Approved',
                  value: _formatDate(driver['approvedAt']),
                ),
              if (driver['rejectionReason'] != null)
                Container(
                  margin: const EdgeInsets.only(top: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.mdBr,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIcons.warningCircle(),
                        color: AppColors.error,
                        size: 16,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Rejection reason: ${driver['rejectionReason']}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: AppSpacing.xxl),

              // Action buttons
              if (status == 'pending_review') ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.lgBr,
                      ),
                    ),
                    onPressed: () => _approveDriver(driver['id']),
                    icon: Icon(PhosphorIcons.check(), color: AppColors.white),
                    label: Text(
                      'Approve Driver',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.lgBr,
                      ),
                    ),
                    onPressed: () => _showRejectDialog(driver['id']),
                    icon: Icon(PhosphorIcons.x(), color: AppColors.error),
                    label: Text(
                      'Reject Application',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ] else if (status == 'rejected') ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.lgBr,
                      ),
                    ),
                    onPressed: () => _approveDriver(driver['id']),
                    icon: Icon(PhosphorIcons.check(), color: AppColors.white),
                    label: Text(
                      'Approve (Override)',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.lgBr,
                      ),
                    ),
                    onPressed: () => _suspendDriver(driver['id']),
                    icon: Icon(
                      PhosphorIcons.prohibit(),
                      color: AppColors.error,
                    ),
                    label: Text(
                      'Suspend Driver',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  ToltaBadgeVariant _getStatusVariant(String status) {
    switch (status) {
      case 'approved':
      case 'active':
        return ToltaBadgeVariant.success;
      case 'pending_review':
        return ToltaBadgeVariant.warning;
      case 'rejected':
      case 'suspended':
        return ToltaBadgeVariant.error;
      default:
        return ToltaBadgeVariant.muted;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      final date = (timestamp as dynamic).toDate() as DateTime;
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'N/A';
    }
  }

  Future<void> _approveDriver(String driverId) async {
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(driverId)
          .update({
            'status': 'approved',
            'approvedAt': FieldValue.serverTimestamp(),
            'approvedBy': 'admin', // TODO: Use actual admin ID
            'rejectionReason': null,
          });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Driver approved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _suspendDriver(String driverId) async {
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(driverId)
          .update({
            'status': 'suspended',
            'suspendedAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Driver suspended')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showRejectDialog(String driverId) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reject Application', style: AppTypography.headingSmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Please provide a reason for rejection. This will be shown to the driver.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                hintText: 'e.g., License expired, Incomplete documents...',
                border: OutlineInputBorder(borderRadius: AppRadius.mdBr),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: AppTypography.labelMedium),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              if (reasonController.text.isEmpty) return;

              try {
                await FirebaseFirestore.instance
                    .collection('drivers')
                    .doc(driverId)
                    .update({
                      'status': 'rejected',
                      'rejectionReason': reasonController.text,
                      'rejectedAt': FieldValue.serverTimestamp(),
                    });

                if (context.mounted) {
                  Navigator.pop(context);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Application rejected')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: Text(
              'Reject',
              style: AppTypography.labelMedium.copyWith(color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriversList extends StatelessWidget {
  final List<Map<String, dynamic>> drivers;
  final String emptyMessage;
  final void Function(Map<String, dynamic>) onTap;
  final bool showStatus;

  const _DriversList({
    required this.drivers,
    required this.emptyMessage,
    required this.onTap,
    this.showStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    if (drivers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              PhosphorIcons.users(),
              size: 64,
              color: AppColors.muted.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(emptyMessage, style: AppTypography.headingSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Check back later for new applications',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.xl),
      itemCount: drivers.length,
      itemBuilder: (context, index) {
        final driver = drivers[index];
        final profile = driver['profile'] as Map<String, dynamic>? ?? {};
        final status = driver['status'] as String? ?? 'unknown';

        return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.mdBr),
              child: ListTile(
                contentPadding: const EdgeInsets.all(AppSpacing.lg),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Icon(PhosphorIcons.user(), color: AppColors.primary),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile['name'] ?? 'Unknown',
                        style: AppTypography.labelLarge,
                      ),
                    ),
                    if (showStatus)
                      ToltaStatusBadge(
                        label: status,
                        variant: _getVariant(status),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      '${profile['vehicleType'] ?? 'Unknown'} • ${profile['vehicleReg'] ?? 'No reg'}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Applied: ${_formatDate(driver['createdAt'])}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                trailing: Icon(
                  PhosphorIcons.caretRight(),
                  color: AppColors.muted,
                ),
                onTap: () => onTap(driver),
              ),
            )
            .animate(delay: Duration(milliseconds: index * 60))
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.08, end: 0);
      },
    );
  }

  ToltaBadgeVariant _getVariant(String status) {
    switch (status) {
      case 'approved':
      case 'active':
        return ToltaBadgeVariant.success;
      case 'pending_review':
        return ToltaBadgeVariant.warning;
      case 'rejected':
      case 'suspended':
        return ToltaBadgeVariant.error;
      default:
        return ToltaBadgeVariant.muted;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      final date = (timestamp as dynamic).toDate() as DateTime;
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'N/A';
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.dark,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
