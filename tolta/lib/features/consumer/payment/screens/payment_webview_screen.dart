import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class PaymentWebViewScreen extends StatefulWidget {
  final String authorizationUrl;
  final String reference;

  const PaymentWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.reference,
  });

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _finished = false;

  // URLs that mean payment succeeded
  static const _successPaths = ['tolta.app/payment/done', '/done', 'pay.tolta'];
  // URLs that mean payment was cancelled
  static const _cancelPaths  = ['/cancel', '/close', '/cancelled', 'payment/cancel'];

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted:       (_) => setState(() => _loading = true),
        onPageFinished:      (_) => setState(() => _loading = false),
        onNavigationRequest: _handleNavigation,
      ))
      ..loadRequest(Uri.parse(widget.authorizationUrl));
  }

  NavigationDecision _handleNavigation(NavigationRequest req) {
    final url = req.url.toLowerCase();

    final isSuccess = _successPaths.any((p) => url.contains(p));
    if (isSuccess && !_finished) {
      _finished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true); // payment succeeded
      });
      return NavigationDecision.prevent;
    }

    final isCancel = _cancelPaths.any((p) => url.contains(p));
    if (isCancel && !_finished) {
      _finished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(false); // payment cancelled
      });
      return NavigationDecision.prevent;
    }

    return NavigationDecision.navigate;
  }

  Future<bool> _onWillPop() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Cancel payment?', style: AppTypography.headingSmall),
        content: Text(
          'Your payment is not complete. Are you sure you want to go back?',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Leave', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    return confirm ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.dark,
          leading: IconButton(
            icon: Icon(PhosphorIcons.arrowLeft(), color: AppColors.white),
            onPressed: () async {
              final shouldLeave = await _onWillPop();
              if (shouldLeave && context.mounted) Navigator.of(context).pop(false);
            },
          ),
          title: Text('Secure Payment', style: AppTypography.labelLarge.copyWith(color: AppColors.white)),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(PhosphorIcons.lock(PhosphorIconsStyle.fill), size: 11, color: AppColors.success),
                  const SizedBox(width: 4),
                  Text('Paystack', style: AppTypography.caption.copyWith(color: AppColors.success, letterSpacing: 0)),
                ],
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
