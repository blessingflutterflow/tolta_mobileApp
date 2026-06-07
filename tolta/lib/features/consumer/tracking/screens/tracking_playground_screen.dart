import 'dart:async';
import 'dart:math' show pi, cos, sin;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class TrackingPlaygroundScreen extends StatefulWidget {
  final String? driverId;
  final String? driverName;

  const TrackingPlaygroundScreen({super.key, this.driverId, this.driverName});

  @override
  State<TrackingPlaygroundScreen> createState() =>
      _TrackingPlaygroundScreenState();
}

class _TrackingPlaygroundScreenState extends State<TrackingPlaygroundScreen>
    with TickerProviderStateMixin {
  GoogleMapController? _mapController;
  StreamSubscription<DocumentSnapshot>? _driverStream;

  // Animation for smooth marker movement
  AnimationController? _animationController;
  Animation<LatLng>? _positionAnimation;
  Animation<double>? _bearingAnimation;

  // Current marker state
  LatLng _currentPosition = const LatLng(
    -26.2041,
    28.0473,
  ); // Johannesburg default
  double _currentBearing = 0;
  String _driverName = 'Unknown Driver';
  bool _isDriverOnline = false;
  DateTime? _lastUpdate;

  // Target values for animation
  LatLng? _targetPosition;
  double _targetBearing = 0;

  // Marker
  BitmapDescriptor? _carIcon;
  Set<Marker> _markers = {};

  // Driver ID input (only used when no driverId provided)
  final _driverIdController = TextEditingController();
  bool _isTracking = false;

  @override
  void initState() {
    super.initState();
    _loadCarIcon();

    // Auto-start if driverId is provided
    if (widget.driverId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startTracking(widget.driverId!);
      });
    }

    if (widget.driverName != null) {
      _driverName = widget.driverName!;
    }
  }

  Future<void> _loadCarIcon() async {
    try {
      // Create a custom car icon using Canvas
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Draw car body (gold rectangle)
      final bodyPaint = Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.fill;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(8, 18, 32, 18),
          const Radius.circular(4),
        ),
        bodyPaint,
      );

      // Draw car roof
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(12, 8, 24, 14),
          const Radius.circular(4),
        ),
        bodyPaint,
      );

      // Draw wheels
      final wheelPaint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.fill;
      canvas.drawCircle(const Offset(12, 36), 5, wheelPaint);
      canvas.drawCircle(const Offset(36, 36), 5, wheelPaint);

      // Convert to image
      final picture = recorder.endRecording();
      final image = await picture.toImage(48, 48);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        final bytes = byteData.buffer.asUint8List();
        _carIcon = BitmapDescriptor.fromBytes(bytes);
        debugPrint('✅ Custom car icon created');
      } else {
        _carIcon = BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueYellow,
        );
      }
    } catch (e) {
      debugPrint('⚠️ Failed to create car icon: $e');
      _carIcon = BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueYellow,
      );
    }
    setState(() {});
  }

  void _startTracking([String? predefinedId]) {
    final driverId = predefinedId ?? _driverIdController.text.trim();
    if (driverId.isEmpty) return;

    setState(() => _isTracking = true);

    // Listen to driver location
    _driverStream = FirebaseFirestore.instance
        .collection('tracking_sessions')
        .doc(driverId)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) return;

          final data = snapshot.data();
          if (data == null) return;

          final lat = data['lat'] as double?;
          final lng = data['lng'] as double?;
          final bearing = (data['bearing'] as double?) ?? 0;
          final isActive = data['isActive'] as bool? ?? false;
          final name = data['driverName'] as String? ?? 'Driver';

          if (lat == null || lng == null) return;

          setState(() {
            _driverName = name;
            _isDriverOnline = isActive;
            _lastUpdate = DateTime.now();
          });

          final newPosition = LatLng(lat, lng);

          if (_targetPosition == null) {
            // First position - no animation needed
            setState(() {
              _currentPosition = newPosition;
              _currentBearing = bearing;
              _targetPosition = newPosition;
              _targetBearing = bearing;
            });
            _updateMarker();
            _moveCamera(newPosition);
          } else {
            // Animate to new position
            _animateToPosition(newPosition, bearing);
          }
        });
  }

  void _animateToPosition(LatLng targetPosition, double targetBearing) {
    _animationController?.dispose();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500), // 1.5s for smooth movement
      vsync: this,
    );

    // Animate position
    _positionAnimation =
        LatLngTween(begin: _currentPosition, end: targetPosition).animate(
          CurvedAnimation(
            parent: _animationController!,
            curve: Curves.easeInOutCubic,
          ),
        );

    // Animate bearing (shortest path)
    _bearingAnimation = BearingTween(begin: _currentBearing, end: targetBearing)
        .animate(
          CurvedAnimation(
            parent: _animationController!,
            curve: Curves.easeInOutCubic,
          ),
        );

    _positionAnimation!.addListener(() {
      setState(() {
        _currentPosition = _positionAnimation!.value;
        _currentBearing = _bearingAnimation!.value;
      });
      _updateMarker();
    });

    _animationController!.forward();

    setState(() {
      _targetPosition = targetPosition;
      _targetBearing = targetBearing;
    });

    // Move camera to follow (but don't animate camera, only marker)
    _moveCamera(targetPosition);
  }

  void _updateMarker() {
    final marker = Marker(
      markerId: const MarkerId('driver'),
      position: _currentPosition,
      rotation: _currentBearing,
      anchor: const Offset(0.5, 0.5),
      flat: true, // Marker rotates with the map
      icon: _carIcon ?? BitmapDescriptor.defaultMarker,
      infoWindow: InfoWindow(
        title: _driverName,
        snippet: _isDriverOnline ? 'Online' : 'Offline',
      ),
    );

    setState(() {
      _markers = {marker};
    });
  }

  void _moveCamera(LatLng position) {
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(position, 16));
  }

  void _stopTracking() {
    _driverStream?.cancel();
    _driverStream = null;
    _animationController?.dispose();
    _animationController = null;
    setState(() {
      _isTracking = false;
      _markers = {};
      _targetPosition = null;
    });
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _driverStream?.cancel();
    _animationController?.dispose();
    _driverIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        title: const Text('Tracking Playground'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Driver ID Input Section
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            color: AppColors.dark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter Driver ID to track',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.1),
                          borderRadius: AppRadius.mdBr,
                        ),
                        child: TextField(
                          controller: _driverIdController,
                          enabled: !_isTracking,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.white,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Driver ID (first 8 chars)',
                            hintStyle: AppTypography.bodyMedium.copyWith(
                              color: AppColors.muted,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    GestureDetector(
                      onTap: _isTracking ? _stopTracking : _startTracking,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: _isTracking
                              ? AppColors.error
                              : AppColors.primary,
                          borderRadius: AppRadius.mdBr,
                        ),
                        child: Icon(
                          _isTracking ? Icons.stop : Icons.play_arrow,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isTracking) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _isDriverOnline
                              ? AppColors.success
                              : AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        _isDriverOnline
                            ? '$_driverName is online'
                            : '$_driverName is offline',
                        style: AppTypography.bodySmall.copyWith(
                          color: _isDriverOnline
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                      if (_lastUpdate != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '• Updated ${_getTimeAgo(_lastUpdate!)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Map
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  mapType: MapType.normal,
                  initialCameraPosition: CameraPosition(
                    target: _currentPosition,
                    zoom: 14,
                  ),
                  markers: _markers,
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  onMapCreated: (controller) {
                    debugPrint('✅ Map created successfully');
                    _mapController = controller;
                    try {
                      _setMapStyle(controller);
                    } catch (e) {
                      debugPrint('⚠️ Map style error (non-critical): $e');
                    }
                  },
                  onCameraMove: (_) {},
                ),
                // Map loading/error overlay
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dark.withValues(alpha: 0.9),
                      borderRadius: AppRadius.mdBr,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              PhosphorIcons.mapTrifold(),
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Map loading... Check console for errors',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'API Key: AIzaSyAC...KRiMo',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Stats Panel
          if (_isTracking)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              color: AppColors.dark,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatItem(
                    icon: PhosphorIcons.compass(),
                    label: 'Bearing',
                    value: '${_currentBearing.toStringAsFixed(1)}°',
                  ),
                  _StatItem(
                    icon: PhosphorIcons.mapPin(),
                    label: 'Position',
                    value:
                        '${_currentPosition.latitude.toStringAsFixed(4)}, ${_currentPosition.longitude.toStringAsFixed(4)}',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 10) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    return '${diff.inMinutes}m ago';
  }

  void _setMapStyle(GoogleMapController controller) async {
    // Simple dark style - you can customize this
    const darkStyle = '''
    [
      {"elementType": "geometry", "stylers": [{"color": "#242f3e"}]},
      {"elementType": "labels.text.fill", "stylers": [{"color": "#746855"}]},
      {"elementType": "labels.text.stroke", "stylers": [{"color": "#242f3e"}]},
      {"featureType": "administrative.locality", "elementType": "labels.text.fill", "stylers": [{"color": "#d59563"}]},
      {"featureType": "poi", "elementType": "labels.text.fill", "stylers": [{"color": "#d59563"}]},
      {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"color": "#263c3f"}]},
      {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#38414e"}]},
      {"featureType": "road", "elementType": "geometry.stroke", "stylers": [{"color": "#212a37"}]},
      {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#9ca5b3"}]},
      {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#17263c"}]}
    ]
    ''';
    controller.setMapStyle(darkStyle);
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.muted),
        ),
        Text(
          value,
          style: AppTypography.labelMedium.copyWith(color: AppColors.white),
        ),
      ],
    );
  }
}

// Custom Tween for LatLng animation
class LatLngTween extends Tween<LatLng> {
  LatLngTween({required LatLng begin, required LatLng end})
    : super(begin: begin, end: end);

  @override
  LatLng lerp(double t) => LatLng(
    begin!.latitude + (end!.latitude - begin!.latitude) * t,
    begin!.longitude + (end!.longitude - begin!.longitude) * t,
  );
}

// Custom Tween for bearing animation (shortest path)
class BearingTween extends Tween<double> {
  BearingTween({required double begin, required double end})
    : super(begin: begin, end: end);

  @override
  double lerp(double t) {
    double diff = end! - begin!;
    // Normalize to -180 to 180
    while (diff > 180) {
      diff -= 360;
    }
    while (diff < -180) {
      diff += 360;
    }
    return begin! + diff * t;
  }
}
