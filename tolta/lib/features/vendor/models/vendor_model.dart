import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class VendorModel {
  final String id;
  final String ownerId;
  final String storeName;
  final String storeType;
  final String address;
  final GeoPoint location;
  final String phone;
  final bool isOpen;
  final String deliveryTime;
  final double minOrder;
  final String status; // pending | active | suspended
  final double commissionRate;
  final String? paystackSubaccountCode;
  final String? imageUrl;
  final Map<String, dynamic> bankDetails;
  final DateTime createdAt;

  // Computed after fetching (not stored)
  final double? distanceKm;

  const VendorModel({
    required this.id,
    required this.ownerId,
    required this.storeName,
    required this.storeType,
    required this.address,
    required this.location,
    required this.phone,
    required this.isOpen,
    required this.deliveryTime,
    required this.minOrder,
    required this.status,
    required this.commissionRate,
    required this.bankDetails,
    required this.createdAt,
    this.paystackSubaccountCode,
    this.imageUrl,
    this.distanceKm,
  });

  factory VendorModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return VendorModel(
      id: doc.id,
      ownerId: d['ownerId'] as String? ?? '',
      storeName: d['storeName'] as String? ?? '',
      storeType: d['storeType'] as String? ?? 'General Grocery',
      address: d['address'] as String? ?? '',
      location: d['location'] as GeoPoint? ?? const GeoPoint(0, 0),
      phone: d['phone'] as String? ?? '',
      isOpen: d['isOpen'] as bool? ?? true,
      deliveryTime: d['deliveryTime'] as String? ?? '30–45 min',
      minOrder: (d['minOrder'] as num?)?.toDouble() ?? 50.0,
      status: d['status'] as String? ?? 'pending',
      commissionRate: (d['commissionRate'] as num?)?.toDouble() ?? 0.10,
      paystackSubaccountCode: d['paystackSubaccountCode'] as String?,
      imageUrl: d['imageUrl'] as String?,
      bankDetails: d['bankDetails'] as Map<String, dynamic>? ?? {},
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'ownerId': ownerId,
    'storeName': storeName,
    'storeType': storeType,
    'address': address,
    'location': location,
    'phone': phone,
    'isOpen': isOpen,
    'deliveryTime': deliveryTime,
    'minOrder': minOrder,
    'status': status,
    'commissionRate': commissionRate,
    'paystackSubaccountCode': paystackSubaccountCode,
    'imageUrl': imageUrl,
    'bankDetails': bankDetails,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  VendorModel withDistance(double km) => VendorModel(
    id: id, ownerId: ownerId, storeName: storeName, storeType: storeType,
    address: address, location: location, phone: phone, isOpen: isOpen,
    deliveryTime: deliveryTime, minOrder: minOrder, status: status,
    commissionRate: commissionRate, paystackSubaccountCode: paystackSubaccountCode,
    imageUrl: imageUrl, bankDetails: bankDetails, createdAt: createdAt,
    distanceKm: km,
  );

  String get distanceLabel {
    if (distanceKm == null) return '';
    return distanceKm! < 1
        ? '${(distanceKm! * 1000).round()} m'
        : '${distanceKm!.toStringAsFixed(1)} km';
  }

  /// Haversine distance in km between this vendor and [lat]/[lng].
  double distanceTo(double lat, double lng) {
    const r = 6371.0;
    final dLat = (location.latitude - lat) * pi / 180;
    final dLng = (location.longitude - lng) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat * pi / 180) *
            cos(location.latitude * pi / 180) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }
}
