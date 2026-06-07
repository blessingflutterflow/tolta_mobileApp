import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product_model.dart';

final _db = FirebaseFirestore.instance;
final _storage = FirebaseStorage.instance;

// ── Stream: vendor's own products ─────────────────────────────────────────────
final vendorProductsProvider = StreamProvider<List<Product>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value([]);
  return _db
      .collection('products')
      .where('vendorId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(Product.fromFirestore).toList());
});

// ── Stream: a specific vendor's active products (consumer side) ───────────────
final vendorStoreProductsProvider =
    StreamProvider.family<List<Product>, String>((ref, vendorId) {
  return _db
      .collection('products')
      .where('vendorId', isEqualTo: vendorId)
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((snap) => snap.docs.map(Product.fromFirestore).toList());
});

// ── Image upload helper ───────────────────────────────────────────────────────
Future<String?> uploadProductImage(File image, String vendorId) async {
  try {
    final ref = _storage
        .ref()
        .child('products/$vendorId/${DateTime.now().millisecondsSinceEpoch}.jpg');
    final task = await ref.putFile(
      image,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return await task.ref.getDownloadURL();
  } catch (e) {
    return null;
  }
}

// ── CRUD operations ───────────────────────────────────────────────────────────
class ProductService {
  static Future<String> addProduct(Product product) async {
    final doc = await _db.collection('products').add(product.toFirestore());
    return doc.id;
  }

  static Future<void> updateProduct(String id, Product product) async {
    await _db.collection('products').doc(id).update(product.toUpdate());
  }

  static Future<void> toggleActive(String id, bool current) async {
    await _db.collection('products').doc(id).update({
      'isActive': !current,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteProduct(String id) async {
    await _db.collection('products').doc(id).delete();
  }

  static Future<void> updateStock(String id, int stock) async {
    await _db.collection('products').doc(id).update({
      'stock': stock,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
