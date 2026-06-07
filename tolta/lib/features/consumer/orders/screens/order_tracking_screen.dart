import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_badge.dart';

const _mapsKey = 'AIzaSyACvTcggQR4fzsfRFtzIKyhfQVQVGKRiMo';

const _darkMapStyle = '''[
  {"elementType":"geometry","stylers":[{"color":"#242f3e"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#746855"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#242f3e"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#38414e"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#212a37"}]},
  {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#9ca5b3"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#746855"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#17263c"}]}
]''';

// ─── Status steps ─────────────────────────────────────────────────────────────

class _Step {
  final String status;
  final String title;
  final String subtitle;
  const _Step({required this.status, required this.title, required this.subtitle});
}

const _steps = [
  _Step(status: 'placed',    title: 'Order Placed',     subtitle: 'Payment confirmed, waiting for vendor'),
  _Step(status: 'confirmed', title: 'Accepted',          subtitle: 'Vendor accepted your order'),
  _Step(status: 'ready',     title: 'Ready for Pickup',  subtitle: 'Packed and waiting for driver'),
  _Step(status: 'on_the_way',title: 'On the Way',        subtitle: 'Driver is heading to you'),
  _Step(status: 'delivered', title: 'Delivered',         subtitle: 'Your order has arrived. Enjoy!'),
];

int _stepIndex(String status) {
  final i = _steps.indexWhere((s) => s.status == status);
  return i >= 0 ? i : 0;
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with TickerProviderStateMixin {

  // Order
  StreamSubscription? _orderSub;
  Map<String, dynamic>? _orderData;
  String _status = 'placed';

  // Driver location
  StreamSubscription? _driverSub;
  String? _trackedDriverId;

  // Map
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  BitmapDescriptor? _carIcon;

  // Driver position + animation
  LatLng _driverPos = const LatLng(-26.2041, 28.0473);
  double _driverBearing = 0;
  bool _hasFirstPos = false;
  String? _driverName;
  AnimationController? _animCtrl;
  Animation<LatLng>? _posAnim;
  Animation<double>? _bearingAnim;

  // Destination
  LatLng? _destLatLng;
  bool _geocoding = false;

  // ETA + route
  int? _etaMinutes;
  DateTime? _lastRouteTime;
  LatLng? _lastRoutePos;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _loadCarIcon();
    _startOrderStream();
  }

  @override
  void dispose() {
    _orderSub?.cancel();
    _driverSub?.cancel();
    _animCtrl?.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // ── Car icon from asset ───────────────────────────────────────────────────

  Future<void> _loadCarIcon() async {
    try {
      _carIcon = await BitmapDescriptor.asset(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/icons/car_marker.png',
      );
      if (mounted) setState(() {});
    } catch (_) {
      _carIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
    }
  }

  // ── Order stream (drives everything) ──────────────────────────────────────

  void _startOrderStream() {
    _orderSub = FirebaseFirestore.instance
        .collection('orders')
        .doc(widget.orderId)
        .snapshots()
        .listen((snap) {
      if (!mounted || !snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final status = data['status'] as String? ?? 'placed';
      final driverId = data['driverId'] as String?;
      final address = data['deliveryAddress'] as String? ?? '';

      setState(() {
        _orderData = data;
        _status = status;
      });

      // Geocode delivery address once for destination pin
      if (!_geocoding && _destLatLng == null && address.isNotEmpty) {
        _geocodeAddress(address);
      }

      // Start driver tracking when order is on_the_way and driver assigned
      if (status == 'on_the_way' && driverId != null && driverId != _trackedDriverId) {
        _trackedDriverId = driverId;
        _subscribeToDriver(driverId);
      }
    });
  }

  // ── Geocode address → destination pin ─────────────────────────────────────

  Future<void> _geocodeAddress(String address) async {
    _geocoding = true;
    try {
      final res = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'address': address, 'key': _mapsKey},
      );
      if (!mounted) return;
      if (res.data['status'] == 'OK') {
        final loc = res.data['results'][0]['geometry']['location'];
        setState(() {
          _destLatLng = LatLng(
            (loc['lat'] as num).toDouble(),
            (loc['lng'] as num).toDouble(),
          );
        });
        _rebuildMarkers();
      }
    } catch (_) {}
    _geocoding = false;
  }

  // ── Driver location subscription ──────────────────────────────────────────

  void _subscribeToDriver(String driverId) {
    _driverSub?.cancel();
    _driverSub = FirebaseFirestore.instance
        .collection('tracking_sessions')
        .doc(driverId)
        .snapshots()
        .listen((snap) {
      if (!mounted || !snap.exists) return;
      final data = snap.data()!;
      final lat = (data['lat'] as num?)?.toDouble();
      final lng = (data['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return;

      final bearing = (data['bearing'] as num?)?.toDouble() ?? 0;
      setState(() => _driverName = data['driverName'] as String? ?? 'Driver');

      final newPos = LatLng(lat, lng);

      if (!_hasFirstPos) {
        // First position — skip animation, just place
        setState(() {
          _driverPos = newPos;
          _driverBearing = bearing;
          _hasFirstPos = true;
        });
        _rebuildMarkers();
        _fitCamera();
      } else {
        _animateTo(newPos, bearing);
      }

      _maybeUpdateRoute(newPos);
    });
  }

  // ── Smooth animated marker movement ───────────────────────────────────────

  void _animateTo(LatLng target, double bearing) {
    _animCtrl?.dispose();
    _animCtrl = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _posAnim = _LatLngTween(begin: _driverPos, end: target)
        .animate(CurvedAnimation(parent: _animCtrl!, curve: Curves.easeInOutCubic));
    _bearingAnim = _BearingTween(begin: _driverBearing, end: bearing)
        .animate(CurvedAnimation(parent: _animCtrl!, curve: Curves.easeInOutCubic));

    _posAnim!.addListener(() {
      setState(() {
        _driverPos = _posAnim!.value;
        _driverBearing = _bearingAnim!.value;
      });
      _rebuildMarkers();
    });

    _animCtrl!.forward();
  }

  // ── Marker set ────────────────────────────────────────────────────────────

  void _rebuildMarkers() {
    final ms = <Marker>{};

    // Driver car marker
    if (_hasFirstPos) {
      ms.add(Marker(
        markerId: const MarkerId('driver'),
        position: _driverPos,
        rotation: _driverBearing,
        anchor: const Offset(0.5, 0.5),
        flat: true,
        icon: _carIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
        infoWindow: InfoWindow(title: _driverName ?? 'Driver'),
      ));
    }

    // Destination pin
    if (_destLatLng != null) {
      ms.add(Marker(
        markerId: const MarkerId('destination'),
        position: _destLatLng!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Your location'),
      ));
    }

    setState(() => _markers = ms);
  }

  // ── Camera: fit both driver + destination ─────────────────────────────────

  void _fitCamera() {
    if (!_hasFirstPos) return;
    if (_destLatLng == null) {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_driverPos, 16));
      return;
    }
    final sw = LatLng(
      min(_driverPos.latitude, _destLatLng!.latitude) - 0.002,
      min(_driverPos.longitude, _destLatLng!.longitude) - 0.002,
    );
    final ne = LatLng(
      max(_driverPos.latitude, _destLatLng!.latitude) + 0.002,
      max(_driverPos.longitude, _destLatLng!.longitude) + 0.002,
    );
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(LatLngBounds(southwest: sw, northeast: ne), 64),
    );
  }

  // ── Route + ETA (Directions API, throttled) ───────────────────────────────

  void _maybeUpdateRoute(LatLng pos) {
    if (_destLatLng == null) return;
    final now = DateTime.now();
    final ageSec = _lastRouteTime == null ? 999 : now.difference(_lastRouteTime!).inSeconds;
    final movedKm = _lastRoutePos == null ? 999.0 : _haversineKm(_lastRoutePos!, pos);
    if (ageSec > 90 || movedKm > 0.3) {
      _lastRouteTime = now;
      _lastRoutePos = pos;
      _fetchRoute(pos, _destLatLng!);
    }
  }

  Future<void> _fetchRoute(LatLng from, LatLng to) async {
    try {
      final res = await Dio().get(
        'https://maps.googleapis.com/maps/api/directions/json',
        queryParameters: {
          'origin':      '${from.latitude},${from.longitude}',
          'destination': '${to.latitude},${to.longitude}',
          'mode':        'driving',
          'key':         _mapsKey,
        },
      );
      if (!mounted) return;
      if (res.data['status'] == 'OK') {
        final routes = res.data['routes'] as List;
        if (routes.isEmpty) return;
        final durationSec = (routes[0]['legs'][0]['duration']['value'] as num).toInt();
        final encoded    = routes[0]['overview_polyline']['points'] as String;
        setState(() {
          _etaMinutes = (durationSec / 60).ceil();
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: _decodePolyline(encoded),
              color: AppColors.primary,
              width: 4,
            ),
          };
        });
        _fitCamera();
      }
    } catch (_) {
      // Fallback: straight-line ETA at 25 km/h average
      if (_destLatLng != null && mounted) {
        final km = _haversineKm(from, _destLatLng!);
        setState(() => _etaMinutes = (km / 25 * 60).ceil().clamp(1, 999));
      }
    }
  }

  // ── Utilities ─────────────────────────────────────────────────────────────

  double _haversineKm(LatLng a, LatLng b) {
    const r = 6371.0;
    final dLat = (b.latitude - a.latitude) * pi / 180;
    final dLon = (b.longitude - a.longitude) * pi / 180;
    final h = sin(dLat / 2) * sin(dLat / 2) +
        cos(a.latitude * pi / 180) * cos(b.latitude * pi / 180) *
            sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(h), sqrt(1 - h));
  }

  List<LatLng> _decodePolyline(String encoded) {
    final pts = <LatLng>[];
    int i = 0, lat = 0, lng = 0;
    while (i < encoded.length) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      shift = 0; result = 0;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      pts.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return pts;
  }


  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_orderData == null) {
      return Scaffold(
        backgroundColor: AppColors.white,
        appBar: ToltaAppBar(title: 'Track Order', variant: ToltaAppBarVariant.light),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final data    = _orderData!;
    final total   = (data['total'] as num?)?.toDouble() ?? 0.0;
    final address = data['deliveryAddress'] as String? ?? '';
    final ref_    = data['paymentRef'] as String?;
    final items   = (data['items'] as List<dynamic>?) ?? [];
    final stepIdx = _stepIndex(_status);
    final isDone  = _status == 'delivered';

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(
        title: 'Track Order',
        variant: _status == 'on_the_way'
            ? ToltaAppBarVariant.dark
            : ToltaAppBarVariant.light,
      ),
      body: _status == 'on_the_way'
          ? _LiveView(
              driverPos:    _driverPos,
              driverBearing: _driverBearing,
              hasFirstPos:  _hasFirstPos,
              destLatLng:   _destLatLng,
              markers:      _markers,
              polylines:    _polylines,
              etaMinutes:   _etaMinutes,
              driverName:   _driverName,
              items:        items,
              total:        total,
              address:      address,
              onMapCreated: (ctrl) {
                _mapController = ctrl;
                if (_hasFirstPos) _fitCamera();
              },
              onRecenter: _fitCamera,
            )
          : _StatusView(
              steps:    _steps,
              stepIdx:  stepIdx,
              isDone:   isDone,
              orderId:  widget.orderId,
              ref_:     ref_,
              items:    items,
              total:    total,
              address:  address,
            ),
    );
  }
}

// ─── Live tracking view (on_the_way) ─────────────────────────────────────────

class _LiveView extends StatelessWidget {
  final LatLng driverPos;
  final double driverBearing;
  final bool hasFirstPos;
  final LatLng? destLatLng;
  final Set<Marker> markers;
  final Set<Polyline> polylines;
  final int? etaMinutes;
  final String? driverName;
  final List items;
  final double total;
  final String address;
  final void Function(GoogleMapController) onMapCreated;
  final VoidCallback onRecenter;

  const _LiveView({
    required this.driverPos,
    required this.driverBearing,
    required this.hasFirstPos,
    required this.destLatLng,
    required this.markers,
    required this.polylines,
    required this.etaMinutes,
    required this.driverName,
    required this.items,
    required this.total,
    required this.address,
    required this.onMapCreated,
    required this.onRecenter,
  });

  @override
  Widget build(BuildContext context) {
    final mapH = (MediaQuery.of(context).size.height * 0.48).clamp(260.0, 380.0);

    return Column(
      children: [
        // ── Map ────────────────────────────────────────────────────────────
        SizedBox(
          height: mapH,
          child: Stack(
            children: [
              GoogleMap(
                mapType: MapType.normal,
                initialCameraPosition: CameraPosition(target: driverPos, zoom: 15),
                markers: markers,
                polylines: polylines,
                style: _darkMapStyle,
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                onMapCreated: onMapCreated,
              ),

              // ETA pill — bottom-centre of map
              Positioned(
                bottom: AppSpacing.xl,
                left: 0, right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.dark.withValues(alpha: 0.90),
                      borderRadius: AppRadius.pillBr,
                      boxShadow: AppShadows.lg,
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill),
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        etaMinutes != null
                            ? 'Arrives in  $etaMinutes min'
                            : 'Driver on the way…',
                        style: AppTypography.labelMedium.copyWith(
                            color: AppColors.white, letterSpacing: 0),
                      ),
                    ]),
                  ),
                ),
              ).animate().slideY(begin: 0.4, end: 0, delay: 400.ms, duration: 400.ms)
               .fadeIn(delay: 400.ms, duration: 400.ms),

              // Recenter button
              Positioned(
                top: AppSpacing.md, right: AppSpacing.md,
                child: GestureDetector(
                  onTap: onRecenter,
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: AppRadius.smBr,
                      boxShadow: AppShadows.card,
                    ),
                    child: Icon(PhosphorIcons.navigationArrow(),
                        size: 16, color: AppColors.dark),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Info panel ─────────────────────────────────────────────────────
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Driver card
              Container(
                color: AppColors.dark,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(PhosphorIcons.user(), color: AppColors.dark),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(driverName ?? 'Your Driver',
                          style: AppTypography.labelLarge.copyWith(color: AppColors.white)),
                      Text('Heading to your location',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.muted)),
                    ]),
                  ),
                  // Live indicator
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      borderRadius: AppRadius.pillBr,
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 6, height: 6,
                        decoration: const BoxDecoration(
                            color: AppColors.success, shape: BoxShape.circle),
                      ).animate(onPlay: (c) => c.repeat(reverse: true))
                       .scaleXY(begin: 0.8, end: 1.2, duration: 800.ms),
                      const SizedBox(width: 4),
                      Text('Live', style: AppTypography.caption.copyWith(
                          color: AppColors.success, letterSpacing: 0)),
                    ]),
                  ),
                ]),
              ),

              const Divider(height: 1),
              _OrderItemsSection(items: items, total: total),
              if (address.isNotEmpty) ...[
                const Divider(height: 1),
                _AddressSection(address: address),
              ],
              const SizedBox(height: AppSpacing.xxxl),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Status view (all non-on_the_way states) ──────────────────────────────────

class _StatusView extends StatelessWidget {
  final List<_Step> steps;
  final int stepIdx;
  final bool isDone;
  final String orderId;
  final String? ref_;
  final List items;
  final double total;
  final String address;

  const _StatusView({
    required this.steps,
    required this.stepIdx,
    required this.isDone,
    required this.orderId,
    required this.ref_,
    required this.items,
    required this.total,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Status banner
        SliverToBoxAdapter(
          child: Container(
            color: AppColors.dark,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ToltaStatusBadge(
                  label: steps[stepIdx].title,
                  variant: isDone ? ToltaBadgeVariant.success : ToltaBadgeVariant.primary,
                ),
                const Spacer(),
                Text(
                  ref_ != null && ref_!.isNotEmpty
                      ? ref_!
                      : orderId.substring(0, 8).toUpperCase(),
                  style: AppTypography.caption
                      .copyWith(color: AppColors.muted, letterSpacing: 0),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              Text(steps[stepIdx].subtitle,
                  style: AppTypography.headingSmall.copyWith(color: AppColors.white)),
              if (!isDone) ...[
                const SizedBox(height: AppSpacing.md),
                Row(children: [
                  Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill),
                      size: 14, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('Est. 25–35 min',
                      style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
                ]),
              ],
            ]),
          ).animate().fadeIn(duration: 300.ms),
        ),

        // Stepper
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: _Stepper(steps: steps, currentIndex: stepIdx),
          ).animate(delay: 80.ms).fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
        ),

        const SliverToBoxAdapter(child: Divider(height: 1)),
        SliverToBoxAdapter(child: _OrderItemsSection(items: items, total: total)),
        if (address.isNotEmpty) ...[
          const SliverToBoxAdapter(child: Divider(height: 1)),
          SliverToBoxAdapter(child: _AddressSection(address: address)),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
      ],
    );
  }
}

// ─── Stepper ──────────────────────────────────────────────────────────────────

class _Stepper extends StatelessWidget {
  final List<_Step> steps;
  final int currentIndex;
  const _Stepper({required this.steps, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(steps.length, (i) {
        final done    = i < currentIndex;
        final active  = i == currentIndex;
        final pending = i > currentIndex;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              child: Column(children: [
                _Dot(done: done, active: active),
                if (i < steps.length - 1)
                  Container(width: 2, height: 40,
                      color: done ? AppColors.dark : AppColors.divider),
              ]),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 8 : 0, top: 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(steps[i].title,
                      style: AppTypography.labelMedium.copyWith(
                          color: pending ? AppColors.muted : AppColors.dark)),
                  if (active || done)
                    Text(steps[i].subtitle,
                        style: AppTypography.bodySmall
                            .copyWith(color: AppColors.muted, letterSpacing: 0)),
                  const SizedBox(height: AppSpacing.xl),
                ]),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool done;
  final bool active;
  const _Dot({required this.done, required this.active});

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Container(
        width: 24, height: 24,
        decoration: const BoxDecoration(color: AppColors.dark, shape: BoxShape.circle),
        child: Icon(PhosphorIcons.check(PhosphorIconsStyle.bold),
            size: 12, color: AppColors.primary),
      );
    }
    if (active) {
      return Container(
        width: 24, height: 24,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill),
            size: 12, color: AppColors.dark),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 1.0, end: 1.15, duration: 900.ms, curve: Curves.easeInOut);
    }
    return Container(
      width: 24, height: 24,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.divider, width: 2),
      ),
    );
  }
}

// ─── Order items section ──────────────────────────────────────────────────────

class _OrderItemsSection extends StatelessWidget {
  final List items;
  final double total;
  const _OrderItemsSection({required this.items, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Items ordered',
            style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
        const SizedBox(height: AppSpacing.md),
        ...items.map((item) {
          final m = item as Map<String, dynamic>;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(children: [
              Text('${m['quantity']}×',
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.muted, letterSpacing: 0)),
              const SizedBox(width: 8),
              Expanded(child: Text(m['name'] as String? ?? '',
                  style: AppTypography.bodyMedium)),
              Text(
                'R${((m['price'] as num) * (m['quantity'] as num)).toStringAsFixed(2)}',
                style: AppTypography.labelMedium,
              ),
            ]),
          );
        }),
        const SizedBox(height: AppSpacing.md),
        const Divider(),
        const SizedBox(height: AppSpacing.md),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Total', style: AppTypography.labelLarge),
          Text('R${total.toStringAsFixed(2)}',
              style: AppTypography.priceText.copyWith(fontSize: 16)),
        ]),
      ]),
    );
  }
}

// ─── Delivery address section ─────────────────────────────────────────────────

class _AddressSection extends StatelessWidget {
  final String address;
  const _AddressSection({required this.address});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Delivery address',
            style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
        const SizedBox(height: AppSpacing.md),
        Row(children: [
          Icon(PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
              size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(address,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.muted)),
          ),
        ]),
      ]),
    );
  }
}

// ─── Animation tweens (ported from TrackingPlayground) ────────────────────────

class _LatLngTween extends Tween<LatLng> {
  _LatLngTween({required LatLng begin, required LatLng end})
      : super(begin: begin, end: end);

  @override
  LatLng lerp(double t) => LatLng(
    begin!.latitude + (end!.latitude - begin!.latitude) * t,
    begin!.longitude + (end!.longitude - begin!.longitude) * t,
  );
}

class _BearingTween extends Tween<double> {
  _BearingTween({required double begin, required double end})
      : super(begin: begin, end: end);

  @override
  double lerp(double t) {
    double diff = end! - begin!;
    while (diff > 180) { diff -= 360; }
    while (diff < -180) { diff += 360; }
    return begin! + diff * t;
  }
}
