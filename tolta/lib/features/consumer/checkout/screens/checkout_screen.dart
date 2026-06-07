import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../payment/screens/payment_webview_screen.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_button.dart';
import '../../../../shared/widgets/tolta_card.dart';
import '../../cart/providers/cart_provider.dart';

const _mapsKey = 'AIzaSyACvTcggQR4fzsfRFtzIKyhfQVQVGKRiMo';

enum _DeliveryType { asap, schedule }
enum _PaymentMethod { card, eft, ussd }

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  _DeliveryType _delivery = _DeliveryType.asap;
  _PaymentMethod _payment = _PaymentMethod.card;
  int? _selectedSlot;
  bool _loading = false;

  // Address + location
  String _deliveryAddress = '';
  double? _deliveryLat;
  double? _deliveryLng;

  // Fee
  double _deliveryFee = AppConstants.deliveryFeeDefault;
  double _deliveryDistanceKm = 0;
  bool _feeLoading = false;

  @override
  void initState() {
    super.initState();
    _detectAndCalculate();
  }

  // ── Location detection → fee calculation ───────────────────────────────────

  Future<void> _detectAndCalculate() async {
    if (!mounted) return;
    setState(() => _feeLoading = true);
    try {
      await _detectGPS();
      await _calculateFee();
    } catch (_) {}
    if (mounted) setState(() => _feeLoading = false);
  }

  Future<void> _detectGPS() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        await _loadSavedAddress();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() {
        _deliveryLat = position.latitude;
        _deliveryLng = position.longitude;
      });

      // Reverse-geocode to human-readable address
      final res = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${position.latitude},${position.longitude}',
          'key': _mapsKey,
        },
      );
      if (!mounted) return;
      if (res.data['status'] == 'OK') {
        final addr =
            res.data['results'][0]['formatted_address'] as String;
        await _saveAddress(addr,
            lat: position.latitude, lng: position.longitude);
      } else {
        await _loadSavedAddress();
      }
    } catch (_) {
      await _loadSavedAddress();
    }
  }

  /// Reads the admin pricing config and calculates the real delivery fee
  /// based on the Haversine distance between vendor and customer.
  Future<void> _calculateFee() async {
    if (_deliveryLat == null || _deliveryLng == null) return;

    final items = ref.read(cartProvider);
    final vendorId = items
        .map((i) => i.product.vendorId)
        .firstWhere((id) => id != null, orElse: () => null);
    if (vendorId == null) return; // demo products — skip

    try {
      // 1. Get vendor lat/lng (auto-geocode + cache if not yet stored)
      final vendorSnap = await FirebaseFirestore.instance
          .collection('vendors')
          .doc(vendorId)
          .get();
      final vendor = vendorSnap.data();
      if (vendor == null) return;

      double vendorLat;
      double vendorLng;

      if (vendor['lat'] != null && vendor['lng'] != null) {
        vendorLat = (vendor['lat'] as num).toDouble();
        vendorLng = (vendor['lng'] as num).toDouble();
      } else {
        // Vendor has no coordinates yet — geocode their address and cache it
        final vendorAddress = vendor['address'] as String? ?? '';
        if (vendorAddress.isEmpty) return;

        final geoRes = await Dio().get(
          'https://maps.googleapis.com/maps/api/geocode/json',
          queryParameters: {'address': vendorAddress, 'key': _mapsKey},
        );
        if (geoRes.data['status'] != 'OK') return;
        final loc = geoRes.data['results'][0]['geometry']['location'];
        vendorLat = (loc['lat'] as num).toDouble();
        vendorLng = (loc['lng'] as num).toDouble();

        // Save to vendor doc so we never geocode again
        await FirebaseFirestore.instance
            .collection('vendors')
            .doc(vendorId)
            .update({'lat': vendorLat, 'lng': vendorLng});
      }

      // 2. Load admin pricing config
      final pricingSnap = await FirebaseFirestore.instance
          .collection('settings')
          .doc('deliveryPricing')
          .get();
      final p = pricingSnap.data();
      final baseFee = (p?['baseFee']        as num?)?.toDouble() ?? 30.0;
      final baseKm  = (p?['baseDistanceKm'] as num?)?.toDouble() ?? 5.0;
      final perKm   = (p?['perKmRate']      as num?)?.toDouble() ?? 5.0;
      final minFee  = (p?['minFee']         as num?)?.toDouble() ?? 20.0;
      final maxFee  = (p?['maxFee']         as num?)?.toDouble() ?? 100.0;

      // 3. Straight-line distance × 1.3 road factor
      final straightKm = _haversineKm(
          _deliveryLat!, _deliveryLng!, vendorLat, vendorLng);
      final distKm = straightKm * 1.3;

      // 4. Apply admin formula
      double fee = distKm <= baseKm
          ? baseFee
          : baseFee + (distKm - baseKm) * perKm;
      fee = fee.clamp(minFee, maxFee);

      if (mounted) {
        setState(() {
          _deliveryFee = fee;
          _deliveryDistanceKm = distKm;
        });
      }
    } catch (_) {}
  }

  double _haversineKm(
      double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lng2 - lng1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  // ── Address helpers ────────────────────────────────────────────────────────

  Future<void> _loadSavedAddress() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (!mounted) return;
      final data = doc.data();
      final saved    = data?['address']    as String?;
      final savedLat = (data?['addressLat'] as num?)?.toDouble();
      final savedLng = (data?['addressLng'] as num?)?.toDouble();
      if (saved != null && saved.isNotEmpty) {
        setState(() {
          _deliveryAddress = saved;
          if (savedLat != null) _deliveryLat = savedLat;
          if (savedLng != null) _deliveryLng = savedLng;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveAddress(String address,
      {double? lat, double? lng}) async {
    if (!mounted) return;
    setState(() {
      _deliveryAddress = address;
      if (lat != null) _deliveryLat = lat;
      if (lng != null) _deliveryLng = lng;
    });
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
        'address': address,
        'addressLat': lat,
        'addressLng': lng,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Geocodes a manually-typed address, saves it, then recalculates fee.
  Future<void> _setManualAddress(String address) async {
    if (!mounted) return;
    setState(() {
      _deliveryAddress = address;
      _feeLoading = true;
    });
    try {
      final res = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'address': address, 'key': _mapsKey},
      );
      if (!mounted) return;
      if (res.data['status'] == 'OK') {
        final loc = res.data['results'][0]['geometry']['location'];
        final lat = (loc['lat'] as num).toDouble();
        final lng = (loc['lng'] as num).toDouble();
        await _saveAddress(address, lat: lat, lng: lng);
      } else {
        await _saveAddress(address);
      }
      await _calculateFee();
    } catch (_) {
      await _saveAddress(address);
    } finally {
      if (mounted) setState(() => _feeLoading = false);
    }
  }

  void _showAddressSheet() {
    final ctrl = TextEditingController(text: _deliveryAddress);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delivery address', style: AppTypography.headingSmall),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g. 12 Main Street, Sandton, 2196',
                hintStyle:
                    AppTypography.bodyMedium.copyWith(color: AppColors.muted),
                contentPadding: const EdgeInsets.all(AppSpacing.lg),
                border: OutlineInputBorder(
                  borderRadius: AppRadius.mdBr,
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.mdBr,
                  borderSide: const BorderSide(color: AppColors.dark, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ToltaButton(
              label: 'Save Address',
              variant: ToltaButtonVariant.dark,
              fullWidth: true,
              onTap: () {
                final text = ctrl.text.trim();
                if (text.isNotEmpty) {
                  Navigator.pop(ctx);
                  _setManualAddress(text);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  // ── Order placement ────────────────────────────────────────────────────────

  static const _timeSlots = [
    'Today  2:00 – 4:00 PM',
    'Today  4:00 – 6:00 PM',
    'Today  6:00 – 8:00 PM',
  ];

  void _placeOrder() async {
    if (_deliveryAddress.trim().isEmpty) {
      _showAddressSheet();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a delivery address first.')),
      );
      return;
    }
    setState(() => _loading = true);

    final user     = FirebaseAuth.instance.currentUser;
    final items    = ref.read(cartProvider);
    final subtotal = ref.read(cartSubtotalProvider);
    final total    = subtotal + _deliveryFee;

    final vendorId = items
        .map((i) => i.product.vendorId)
        .firstWhere((id) => id != null, orElse: () => null);

    if (vendorId == null) {
      // Demo mode — no real vendor
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Demo mode: payment skipped for mock products.')),
      );
      ref.read(cartProvider.notifier).clear();
      if (mounted) context.go(AppRoutes.orderConfirm);
      return;
    }

    try {
      final idToken = await user?.getIdToken(true) ?? '';

      final response = await Dio().post(
        'https://initializepayment-dmkec67isq-uc.a.run.app',
        data: {
          'vendorId':           vendorId,
          'amountRands':        total,
          'email':              '${user?.uid ?? 'guest'}@tolta.app',
          'items':              items.map((i) => {
            'name':     i.product.name,
            'quantity': i.quantity,
            'price':    i.product.price,
          }).toList(),
          'deliveryAddress':    _deliveryAddress.trim(),
          'deliveryFee':        _deliveryFee,
          'deliveryLat':        _deliveryLat,
          'deliveryLng':        _deliveryLng,
          'deliveryDistanceKm': _deliveryDistanceKm,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $idToken',
            'Content-Type':  'application/json',
          },
          sendTimeout:    const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (!mounted) return;

      final authUrl   = response.data['authorizationUrl'] as String?;
      final reference = response.data['reference']        as String? ?? '';
      final orderId   = response.data['orderId']          as String? ?? '';

      if (authUrl != null && mounted) {
        final paid = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PaymentWebViewScreen(
              authorizationUrl: authUrl,
              reference: reference,
            ),
          ),
        );

        if (!mounted) return;
        if (paid == true) {
          try {
            await FirebaseFunctions.instance
                .httpsCallable('verifyPayment')
                .call({'orderId': orderId, 'reference': reference});
          } catch (e) {
            debugPrint('verifyPayment warning: $e');
          }
          ref.read(cartProvider.notifier).clear();
          if (mounted) context.go(AppRoutes.orderConfirm, extra: orderId);
        } else {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment cancelled.')),
          );
        }
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not open payment page. Try again.')),
        );
      }
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      final msg = e.response?.data?['error'] ?? e.message ?? 'Unknown error';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Payment error: $msg')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final items    = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final total    = subtotal + _deliveryFee;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(title: 'Checkout', variant: ToltaAppBarVariant.light),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 140),
        child: Column(
          children: [
            const Divider(height: 1),

            // ── Delivery address ───────────────────────────────────────────
            _Section(
              title: 'Delivery address',
              child: _AddressCard(
                address:     _deliveryAddress,
                distanceKm:  _deliveryDistanceKm > 0 ? _deliveryDistanceKm : null,
                deliveryFee: _deliveryFee,
                feeLoading:  _feeLoading,
                onEdit:      _showAddressSheet,
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),

            const Divider(height: 1),

            // ── Delivery time ──────────────────────────────────────────────
            _Section(
              title: 'When do you need it?',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _DeliveryTypeCard(
                          icon: PhosphorIcons.clock(PhosphorIconsStyle.fill),
                          title: 'ASAP',
                          subtitle: '~25–35 min',
                          selected: _delivery == _DeliveryType.asap,
                          onTap: () =>
                              setState(() => _delivery = _DeliveryType.asap),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _DeliveryTypeCard(
                          icon: PhosphorIcons.calendarBlank(
                              PhosphorIconsStyle.fill),
                          title: 'Schedule',
                          subtitle: 'Choose a time',
                          selected: _delivery == _DeliveryType.schedule,
                          onTap: () => setState(
                              () => _delivery = _DeliveryType.schedule),
                        ),
                      ),
                    ],
                  ),
                  if (_delivery == _DeliveryType.schedule) ...[
                    const SizedBox(height: AppSpacing.md),
                    ..._timeSlots.asMap().entries.map((e) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _TimeSlotTile(
                            label: e.value,
                            selected: _selectedSlot == e.key,
                            onTap: () =>
                                setState(() => _selectedSlot = e.key),
                          ),
                        )),
                  ],
                ],
              ),
            )
                .animate(delay: 60.ms)
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.1, end: 0),

            const Divider(height: 1),

            // ── Order summary ──────────────────────────────────────────────
            _Section(
              title: 'Order summary',
              child: Column(
                children: [
                  ...items.map((item) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.smBr,
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: item.product.imageUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: item.product.imageUrl!,
                                        fit: BoxFit.cover,
                                        placeholder: (_, _) => _GradientBox(
                                            colors: item.product.gradient),
                                        errorWidget: (_, _, _) =>
                                            _GradientBox(
                                                colors:
                                                    item.product.gradient),
                                      )
                                    : _GradientBox(
                                        colors: item.product.gradient),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                '${item.product.name}  ×${item.quantity}',
                                style: AppTypography.bodyMedium,
                              ),
                            ),
                            Text(
                              'R${item.total.toStringAsFixed(2)}',
                              style: AppTypography.labelMedium,
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  _TotalRow(
                      label: 'Subtotal',
                      value: 'R${subtotal.toStringAsFixed(2)}'),
                  const SizedBox(height: AppSpacing.sm),
                  _TotalRow(
                    label: _deliveryDistanceKm > 0
                        ? 'Delivery  (${_deliveryDistanceKm.toStringAsFixed(1)} km)'
                        : 'Delivery fee',
                    value: _feeLoading
                        ? 'Calculating…'
                        : 'R${_deliveryFee.toStringAsFixed(2)}',
                    valueColor:
                        _feeLoading ? AppColors.muted : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  _TotalRow(
                    label: 'Total',
                    value: 'R${total.toStringAsFixed(2)}',
                    bold: true,
                  ),
                ],
              ),
            )
                .animate(delay: 120.ms)
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.1, end: 0),

            const Divider(height: 1),

            // ── Payment method ─────────────────────────────────────────────
            _Section(
              title: 'Payment method',
              child: Column(
                children: [
                  _PaymentOptionCard(
                    icon: PhosphorIcons.creditCard(PhosphorIconsStyle.fill),
                    title: 'Credit / Debit Card',
                    subtitle: 'Visa, Mastercard, Amex',
                    selected: _payment == _PaymentMethod.card,
                    onTap: () =>
                        setState(() => _payment = _PaymentMethod.card),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _PaymentOptionCard(
                    icon: PhosphorIcons.bank(PhosphorIconsStyle.fill),
                    title: 'Instant EFT',
                    subtitle: 'Pay directly from your bank',
                    selected: _payment == _PaymentMethod.eft,
                    onTap: () =>
                        setState(() => _payment = _PaymentMethod.eft),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _PaymentOptionCard(
                    icon: PhosphorIcons.deviceMobile(PhosphorIconsStyle.fill),
                    title: 'USSD',
                    subtitle: 'Dial *120*# from any phone',
                    selected: _payment == _PaymentMethod.ussd,
                    onTap: () =>
                        setState(() => _payment = _PaymentMethod.ussd),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIcons.lock(PhosphorIconsStyle.fill),
                          size: 12, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Text('Payments secured by Paystack',
                          style: AppTypography.caption),
                    ],
                  ),
                ],
              ),
            )
                .animate(delay: 180.ms)
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.1, end: 0),
          ],
        ),
      ),
      bottomNavigationBar: _CheckoutBar(
        total: total,
        loading: _loading,
        onConfirm: items.isNotEmpty ? _placeOrder : null,
      ),
    );
  }
}

// ─── Section wrapper ──────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

// ─── Address card ─────────────────────────────────────────────────────────────

class _AddressCard extends StatelessWidget {
  final String address;
  final double? distanceKm;
  final double deliveryFee;
  final bool feeLoading;
  final VoidCallback onEdit;

  const _AddressCard({
    required this.address,
    required this.deliveryFee,
    required this.feeLoading,
    required this.onEdit,
    this.distanceKm,
  });

  @override
  Widget build(BuildContext context) {
    final hasAddress = address.trim().isNotEmpty;

    return GestureDetector(
      onTap: onEdit,
      child: ToltaCard(
        hasBorder: true,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: hasAddress
                    ? AppColors.primaryLight
                    : AppColors.surface,
                borderRadius: AppRadius.smBr,
              ),
              child: Icon(
                PhosphorIcons.mapPinLine(PhosphorIconsStyle.fill),
                size: 20,
                color: hasAddress
                    ? const Color(0xFF92700A)
                    : AppColors.muted,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: hasAddress
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Deliver to',
                            style: AppTypography.labelMedium),
                        Text(
                          address,
                          style: AppTypography.bodySmall
                              .copyWith(letterSpacing: 0),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (feeLoading)
                          Row(children: [
                            const SizedBox(
                              width: 10,
                              height: 10,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                valueColor: AlwaysStoppedAnimation(
                                    AppColors.muted),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text('Calculating fee…',
                                style: AppTypography.caption
                                    .copyWith(letterSpacing: 0)),
                          ])
                        else if (distanceKm != null && distanceKm! > 0)
                          Text(
                            '${distanceKm!.toStringAsFixed(1)} km  ·  R${deliveryFee.toStringAsFixed(0)} delivery',
                            style: AppTypography.caption.copyWith(
                                color: AppColors.success, letterSpacing: 0),
                          ),
                      ],
                    )
                  : Text(
                      feeLoading
                          ? 'Detecting your location…'
                          : 'Tap to add delivery address',
                      style: AppTypography.bodyMedium
                          .copyWith(color: AppColors.muted),
                    ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              hasAddress ? 'Change' : 'Add',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.muted,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Delivery type card ───────────────────────────────────────────────────────

class _DeliveryTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _DeliveryTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? AppColors.dark : AppColors.white,
          borderRadius: AppRadius.mdBr,
          border: Border.all(
            color: selected ? AppColors.dark : AppColors.divider,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                size: 20,
                color: selected ? AppColors.primary : AppColors.muted),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              style: AppTypography.labelMedium.copyWith(
                  color: selected ? AppColors.white : AppColors.dark),
            ),
            Text(
              subtitle,
              style: AppTypography.caption.copyWith(
                color: selected
                    ? AppColors.white.withValues(alpha: 0.55)
                    : AppColors.muted,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Time slot tile ───────────────────────────────────────────────────────────

class _TimeSlotTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimeSlotTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 150.ms,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color:
              selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: AppRadius.mdBr,
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(PhosphorIcons.clock(PhosphorIconsStyle.fill),
                size: 16,
                color: selected
                    ? const Color(0xFF92700A)
                    : AppColors.muted),
            const SizedBox(width: AppSpacing.md),
            Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                  color: selected
                      ? const Color(0xFF92700A)
                      : AppColors.dark),
            ),
            const Spacer(),
            if (selected)
              Icon(PhosphorIcons.checkCircle(PhosphorIconsStyle.fill),
                  size: 18, color: const Color(0xFF92700A)),
          ],
        ),
      ),
    );
  }
}

// ─── Payment option card ──────────────────────────────────────────────────────

class _PaymentOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.white,
          borderRadius: AppRadius.mdBr,
          border: Border.all(
            color:
                selected ? AppColors.primary : AppColors.divider,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : AppColors.surface,
                borderRadius: AppRadius.smBr,
              ),
              child: Icon(icon,
                  size: 20,
                  color:
                      selected ? AppColors.dark : AppColors.muted),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.labelMedium),
                  Text(subtitle,
                      style: AppTypography.caption
                          .copyWith(letterSpacing: 0)),
                ],
              ),
            ),
            AnimatedContainer(
              duration: 200.ms,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? AppColors.dark
                    : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? AppColors.dark
                      : AppColors.divider,
                  width: 2,
                ),
              ),
              child: selected
                  ? Icon(PhosphorIcons.check(PhosphorIconsStyle.bold),
                      size: 10, color: AppColors.primary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Summary row ──────────────────────────────────────────────────────────────

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                bold ? AppTypography.labelLarge : AppTypography.bodyMedium),
        Text(
          value,
          style: bold
              ? AppTypography.priceText.copyWith(fontSize: 16)
              : AppTypography.bodyMedium
                  .copyWith(color: valueColor ?? AppColors.dark),
        ),
      ],
    );
  }
}

// ─── Bottom bar ───────────────────────────────────────────────────────────────

class _CheckoutBar extends StatelessWidget {
  final double total;
  final bool loading;
  final VoidCallback? onConfirm;

  const _CheckoutBar({
    required this.total,
    required this.loading,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: const Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: AppShadows.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(PhosphorIcons.lock(PhosphorIconsStyle.fill),
                  size: 11, color: AppColors.muted),
              const SizedBox(width: 4),
              Text('Payments secured by Paystack',
                  style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ToltaButton(
            label: 'Confirm & Pay  ·  R${total.toStringAsFixed(2)}',
            variant: ToltaButtonVariant.dark,
            fullWidth: true,
            size: ToltaButtonSize.large,
            loading: loading,
            onTap: onConfirm,
          ),
        ],
      ),
    );
  }
}

class _GradientBox extends StatelessWidget {
  final List<Color> colors;
  const _GradientBox({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
    );
  }
}
