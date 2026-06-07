import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../vendor/models/vendor_model.dart';

const _mapsKey = 'AIzaSyACvTcggQR4fzsfRFtzIKyhfQVQVGKRiMo';

// ── User location ─────────────────────────────────────────────────────────────

final userLocationProvider = FutureProvider<Position?>((ref) async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
    );
  } catch (_) {
    return null;
  }
});

// ── Active vendors stream (from Firestore) ────────────────────────────────────

final activeVendorsProvider = StreamProvider<List<VendorModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('vendors')
      .where('status', isEqualTo: 'active')
      .snapshots()
      .map((snap) {
        final result = <VendorModel>[];
        for (final d in snap.docs) {
          try {
            result.add(VendorModel.fromFirestore(d));
          } catch (_) {}
        }
        return result;
      });
});

// ── City name from GPS (reverse geocode) ─────────────────────────────────────

final locationCityProvider = FutureProvider<String>((ref) async {
  try {
    final position = await ref.watch(userLocationProvider.future);
    if (position == null) return 'Near You';

    final res = await Dio().get(
      'https://maps.googleapis.com/maps/api/geocode/json',
      queryParameters: {
        'latlng': '${position.latitude},${position.longitude}',
        'result_type': 'sublocality|locality',
        'key': _mapsKey,
      },
    );

    if (res.data['status'] == 'OK') {
      final results = res.data['results'] as List;
      if (results.isNotEmpty) {
        final comps = results.first['address_components'] as List;
        // Try sublocality first (suburb/township)
        for (final c in comps) {
          final types = (c['types'] as List).cast<String>();
          if (types.contains('sublocality_level_1') || types.contains('sublocality')) {
            return c['long_name'] as String;
          }
        }
        // Fallback to city
        for (final c in comps) {
          final types = (c['types'] as List).cast<String>();
          if (types.contains('locality')) {
            return c['long_name'] as String;
          }
        }
      }
    }
  } catch (_) {}
  return 'Near You';
});

// ── Selected category index (0 = All) ────────────────────────────────────────
final selectedCategoryProvider = StateProvider<int>((ref) => 0);

// ── Radius selector (km) — default 10km, user-adjustable ─────────────────────
final vendorRadiusProvider = StateProvider<double>((ref) => 200.0);

// ── Geo-sorted + radius-filtered vendors ──────────────────────────────────────
final geoSortedVendorsProvider =
    Provider<AsyncValue<List<VendorModel>>>((ref) {
  final vendorsAsync = ref.watch(activeVendorsProvider);
  final locationAsync = ref.watch(userLocationProvider);
  final radiusKm = ref.watch(vendorRadiusProvider);

  return vendorsAsync.when(
    loading: () => const AsyncValue.loading(),
    error: (e, s) => AsyncValue.error(e, s),
    data: (vendors) {
      final position = locationAsync.valueOrNull;
      if (position == null || vendors.isEmpty) {
        return AsyncValue.data(vendors);
      }

      final withDistance = vendors.map((v) {
        final noGps =
            v.location.latitude == 0.0 && v.location.longitude == 0.0;
        // Don't calculate distance for vendors with missing coordinates —
        // keeps distanceKm null so the card shows '— km' not a huge wrong value
        if (noGps) return v;
        return v.withDistance(
          v.distanceTo(position.latitude, position.longitude),
        );
      }).toList();

      // Filter by radius — vendors with no GPS data (0,0) always show
      final filtered = withDistance.where((v) {
        final noGps = v.location.latitude == 0.0 && v.location.longitude == 0.0;
        if (noGps) return true;
        return (v.distanceKm ?? 0) <= radiusKm;
      }).toList()
        ..sort((a, b) {
          final aNoGps = a.location.latitude == 0.0 && a.location.longitude == 0.0;
          final bNoGps = b.location.latitude == 0.0 && b.location.longitude == 0.0;
          if (aNoGps && !bNoGps) return 1;
          if (!aNoGps && bNoGps) return -1;
          return (a.distanceKm ?? 99).compareTo(b.distanceKm ?? 99);
        });

      return AsyncValue.data(filtered);
    },
  );
});
