import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/firestore_service.dart';

// Statuses that are real orders the vendor needs to act on.
// 'pending_payment' is intentionally excluded — vendor never sees unpaid orders.
const _vendorVisibleStatuses = [
  'placed',
  'confirmed',
  'preparing',
  'ready',
  'on_the_way',
  'delivered',
  'cancelled',
];

/// Real-time stream of this vendor's orders.
///
/// We only filter by vendorId in Firestore (single-field equality — no
/// composite index needed). Status filtering and date sorting happen in Dart
/// to avoid requiring a composite index on (vendorId, status, createdAt) that
/// Firestore would otherwise demand and silently fail without.
final vendorOrdersStreamProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('orders')
      .where('vendorId', isEqualTo: uid)
      .snapshots()
      .map((snap) {
        final orders = snap.docs
            .map((d) => {'id': d.id, ...d.data()})
            .where((o) =>
                _vendorVisibleStatuses.contains(o['status'] as String? ?? ''))
            .toList();

        // Sort newest-first in Dart — avoids the orderBy composite index
        orders.sort((a, b) {
          final aTs = a['createdAt'] as Timestamp?;
          final bTs = b['createdAt'] as Timestamp?;
          if (aTs == null && bTs == null) return 0;
          if (aTs == null) return 1;
          if (bTs == null) return -1;
          return bTs.compareTo(aTs);
        });

        return orders;
      });
});

/// Update an order's status in Firestore
Future<void> updateVendorOrderStatus(String orderId, String status) async {
  await FirestoreService.updateOrderStatus(orderId, status);
}
