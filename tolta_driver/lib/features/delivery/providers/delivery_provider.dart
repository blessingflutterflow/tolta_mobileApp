import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Streams the single active order assigned to this driver.
/// Covers both 'ready' (assigned/accepted) and 'on_the_way' (picked up).
final activeOrderProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('orders')
      .where('driverId', isEqualTo: uid)
      .where('status', whereIn: ['ready', 'on_the_way'])
      .limit(1)
      .snapshots()
      .map((snap) {
        if (snap.docs.isEmpty) return null;
        final doc = snap.docs.first;
        return {'id': doc.id, ...doc.data()};
      });
});

/// Updates order fields — used for Accept, Picked Up, Delivered actions.
Future<void> updateOrderDelivery(
  String orderId,
  Map<String, dynamic> fields,
) async {
  await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
    ...fields,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
