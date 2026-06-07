import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final _db = FirebaseFirestore.instance;

  // ── Users ────────────────────────────────────────────────────────────────────

  static Future<void> createUser({
    required String uid,
    required String phone,
    String name = '',
    String role = 'consumer',
  }) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'phone': phone,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.collection('users').doc(uid).update(data);
  }

  static Future<Map<String, dynamic>?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  // ── Orders ───────────────────────────────────────────────────────────────────

  static Future<String> createOrder({
    required String userId,
    required String vendorId,
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required double deliveryFee,
    required String deliveryAddress,
    String paymentRef = '',
    String paymentStatus = 'pending',
  }) async {
    final doc = await _db.collection('orders').add({
      'userId': userId,
      'vendorId': vendorId,
      'items': items,
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': subtotal + deliveryFee,
      'status': 'placed',
      'paymentRef': paymentRef,
      'paymentStatus': paymentStatus,
      'deliveryAddress': deliveryAddress,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  static Future<void> updateOrderStatus(String orderId, String status) async {
    await _db.collection('orders').doc(orderId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Streams ──────────────────────────────────────────────────────────────────

  /// All orders for a vendor, newest first
  static Stream<QuerySnapshot<Map<String, dynamic>>> vendorOrdersStream(
    String vendorId,
  ) {
    return _db
        .collection('orders')
        .where('vendorId', isEqualTo: vendorId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// All orders for a consumer, newest first
  static Stream<QuerySnapshot<Map<String, dynamic>>> consumerOrdersStream(
    String userId,
  ) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
