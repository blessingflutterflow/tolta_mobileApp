import 'dart:async';
import 'dart:developer' as dev;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../delivery/providers/delivery_provider.dart';
import '../../delivery/widgets/active_delivery_widget.dart';
import '../../delivery/widgets/incoming_order_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isOnline = false;
  bool _loading = false;
  StreamSubscription<Position>? _locationStream;
  String? _driverName;
  String _lastStatusMessage = 'Waiting...';
  String? _driverStatus;

  // Map related
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  BitmapDescriptor? _driverMarkerIcon;
  final Set<Marker> _markers = {};
  bool _mapInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadDriverInfo();
    _getCurrentLocationAndCenter();
  }

  void _loadDriverInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Load from drivers collection
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (driverDoc.exists && mounted) {
        final data = driverDoc.data();
        setState(() {
          _driverName = data?['profile']?['name'] ?? 'Driver';
          _driverStatus = data?['status'] ?? 'unknown';
        });
      }
    }
  }

  /// Get current GPS location and center map on it
  void _getCurrentLocationAndCenter() async {
    final hasPermission = await _requestLocationPermission();
    if (!hasPermission) return;

    try {
      dev.log('📍 Getting current position...');
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      final latLng = LatLng(position.latitude, position.longitude);
      dev.log(
        '📍 Current position: ${position.latitude}, ${position.longitude}',
      );

      if (mounted) {
        setState(() {
          _currentPosition = latLng;
        });
        _updateDriverMarker(latLng);

        // If map is already initialized, animate to position
        if (_mapInitialized) {
          _animateToPosition(latLng);
        }
      }
    } catch (e) {
      dev.log('❌ Error getting current position: $e');
    }
  }

  Future<bool> _requestLocationPermission() async {
    dev.log('🔍 Checking location permission...');

    // Check location permission
    var status = await Permission.location.status;
    dev.log('📍 Location permission status: $status');

    if (status.isDenied) {
      dev.log('🔄 Requesting location permission...');
      status = await Permission.location.request();
      dev.log('📍 After request status: $status');
    }

    if (status.isPermanentlyDenied) {
      dev.log('❌ Permission permanently denied');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission required. Please enable in settings.',
            ),
          ),
        );
      }
      return false;
    }

    if (!status.isGranted) {
      dev.log('❌ Permission not granted: $status');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Permission status: $status')));
      }
      return false;
    }

    // Check location services enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    dev.log('📡 Location services enabled: $serviceEnabled');

    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable location services.')),
        );
      }
      return false;
    }

    dev.log('✅ All permissions granted');
    return true;
  }

  void _toggleOnline() async {
    if (_isOnline) {
      // Go offline
      setState(() => _isOnline = false);
      _stopLocationTracking();
    } else {
      // Check if driver is approved
      if (_driverStatus != 'approved' && _driverStatus != 'active') {
        dev.log('❌ Driver not approved. Status: $_driverStatus');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your application is still pending approval.'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
        return;
      }

      // Go online
      setState(() => _loading = true);

      final hasPermission = await _requestLocationPermission();
      if (!hasPermission) {
        setState(() => _loading = false);
        return;
      }

      setState(() {
        _isOnline = true;
        _loading = false;
      });

      _startLocationTracking();
    }
  }

  void _startLocationTracking() async {
    dev.log('🚀 Starting location tracking...');

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      dev.log('❌ No user logged in');
      return;
    }

    try {
      // Write initial online status
      await FirebaseFirestore.instance
          .collection('tracking_sessions')
          .doc(user.uid)
          .set({
            'driverId': user.uid,
            'driverName': _driverName ?? 'Driver',
            'isActive': true,
            'timestamp': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      setState(() {
        _lastStatusMessage = 'Waiting for delivery requests…';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You\'re online. Ready for deliveries!'),
          ),
        );
      }

      // Start listening to location
      dev.log('📍 Starting position stream...');
      _locationStream =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.bestForNavigation,
              distanceFilter: 5, // Update every 5 meters
            ),
          ).listen(
            (Position position) async {
              dev.log(
                '📍 New position: ${position.latitude}, ${position.longitude}',
              );

              final latLng = LatLng(position.latitude, position.longitude);

              // Update map marker and camera
              if (mounted) {
                _updateDriverMarker(latLng);
                if (_mapInitialized) {
                  _animateToPosition(latLng);
                }
              }

              try {
                // Write location to Firestore
                await FirebaseFirestore.instance
                    .collection('tracking_sessions')
                    .doc(user.uid)
                    .set({
                      'lat': position.latitude,
                      'lng': position.longitude,
                      'bearing': position.heading,
                      'speed': position.speed,
                      'accuracy': position.accuracy,
                      'timestamp': FieldValue.serverTimestamp(),
                      'isActive': true,
                    }, SetOptions(merge: true));
                dev.log('✅ Location saved to Firestore');
                if (mounted) {
                  setState(() {
                    _lastStatusMessage = position.speed > 1.0
                        ? 'Moving • ${(position.speed * 3.6).toStringAsFixed(0)} km/h'
                        : 'Waiting for delivery requests…';
                  });
                }
              } catch (e) {
                dev.log('❌ Firestore write error: $e');
                if (mounted) {
                  setState(() => _lastStatusMessage = 'Error: $e');
                }
              }
            },
            onError: (error) {
              dev.log('❌ Location stream error: $error');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Location error: $error')),
                );
              }
            },
          );
      dev.log('✅ Position stream started');
    } catch (e) {
      dev.log('❌ Error starting tracking: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error going online: $e')));
      }
    }
  }

  void _stopLocationTracking() async {
    dev.log('🛑 Stopping location tracking...');

    _locationStream?.cancel();
    _locationStream = null;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance
            .collection('tracking_sessions')
            .doc(user.uid)
            .update({
              'isActive': false,
              'timestamp': FieldValue.serverTimestamp(),
            });
        dev.log('✅ Offline status saved');

        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('You are now offline.')));
        }
      } catch (e) {
        dev.log('❌ Error stopping tracking: $e');
      }
    }
  }

  @override
  void dispose() {
    _stopLocationTracking();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapInitialized = true;
    // Move camera to current position if available
    if (_currentPosition != null) {
      _animateToPosition(_currentPosition!);
    }
  }

  void _animateToPosition(LatLng position) {
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: position, zoom: 16, tilt: 30),
      ),
    );
  }

  void _updateDriverMarker(LatLng position) {
    setState(() {
      _currentPosition = position;
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: position,
          infoWindow: InfoWindow(title: _driverName ?? 'Driver'),
          icon:
              _driverMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
        ),
      );
    });
  }

  Widget _buildBottomArea() {
    final orderAsync = ref.watch(activeOrderProvider);

    return orderAsync.when(
      loading: () => _idleBottomSheet(),
      error: (_, _) => _idleBottomSheet(),
      data: (order) {
        if (order == null) return _idleBottomSheet();

        final deliveryStatus = order['deliveryStatus'] as String?;

        // New order assigned but not yet accepted → show incoming sheet
        if (deliveryStatus == 'assigned') {
          return IncomingOrderSheet(order: order);
        }

        // Accepted or picked up → show active delivery widget
        return ActiveDeliveryWidget(order: order);
      },
    );
  }

  Widget _idleBottomSheet() {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.lgBr,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.muted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text(
                  _isOnline ? 'You are Online' : 'You are Offline',
                  style: AppTypography.headingSmall.copyWith(
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _isOnline
                      ? 'Waiting for delivery requests...'
                      : 'Go online to start earning',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.muted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                GestureDetector(
                  onTap: _loading ? null : _toggleOnline,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: _isOnline ? AppColors.error : AppColors.primary,
                      borderRadius: AppRadius.lgBr,
                    ),
                    child: Center(
                      child: _loading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.dark,
                                ),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isOnline
                                      ? PhosphorIcons.power()
                                      : PhosphorIcons.navigationArrow(
                                          PhosphorIconsStyle.fill,
                                        ),
                                  color: AppColors.dark,
                                  size: 24,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  _isOnline ? 'Go Offline' : 'Go Online',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.dark,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                if (_isOnline) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _lastStatusMessage,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.5, end: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full screen map
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: const CameraPosition(
              target: LatLng(-26.2041, 28.0473), // Johannesburg default
              zoom: 12,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            markers: _markers,
            mapType: MapType.normal,
          ),

          // Top bar - Driver name & status
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    // Profile avatar
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        PhosphorIcons.user(),
                        color: AppColors.dark,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _isOnline
                                    ? AppColors.success
                                    : AppColors.muted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _driverName ?? 'Driver',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.dark,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Recenter button
          Positioned(
            right: AppSpacing.lg,
            bottom: 280, // Above bottom sheet
            child: FloatingActionButton.small(
              onPressed: () {
                if (_currentPosition != null) {
                  _animateToPosition(_currentPosition!);
                }
              },
              backgroundColor: AppColors.white,
              elevation: 4,
              child: Icon(
                PhosphorIcons.navigationArrow(),
                color: AppColors.dark,
                size: 20,
              ),
            ),
          ),

          // Bottom area — changes based on delivery state
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomArea()),
        ],
      ),
    );
  }
}
