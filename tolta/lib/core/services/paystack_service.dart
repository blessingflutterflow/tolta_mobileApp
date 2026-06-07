import 'package:url_launcher/url_launcher.dart';

class PaystackService {
  static const publicKey = 'pk_test_8e19bfe13b8c47f869e04051bd341227b063da77';

  /// Open Paystack hosted payment page in external browser
  static Future<bool> openPaymentPage(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  /// Unique payment reference
  static String generateReference() {
    return 'TB-${DateTime.now().millisecondsSinceEpoch}';
  }
}
