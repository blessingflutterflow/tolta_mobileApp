import 'dart:convert';
import 'package:dio/dio.dart';

class TwilioService {
  // Inject at build time:
  //   flutter run --dart-define=TWILIO_ACCOUNT_SID=... \
  //               --dart-define=TWILIO_AUTH_TOKEN=... \
  //               --dart-define=TWILIO_SERVICE_SID=...
  static const _accountSid  = String.fromEnvironment('TWILIO_ACCOUNT_SID');
  static const _authToken   = String.fromEnvironment('TWILIO_AUTH_TOKEN');
  static const _serviceSid  = String.fromEnvironment('TWILIO_SERVICE_SID');

  static String get _baseUrl =>
      'https://verify.twilio.com/v2/Services/$_serviceSid';

  static String get _basicAuth =>
      'Basic ${base64.encode(utf8.encode('$_accountSid:$_authToken'))}';

  static final _dio = Dio(BaseOptions(
    headers: {
      'Authorization': _basicAuth,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    sendTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  /// Returns null on success, or an error message string on failure.
  static Future<String?> sendOTP(String phoneE164) async {
    try {
      final res = await _dio.post(
        '$_baseUrl/Verifications',
        data: 'To=${Uri.encodeComponent(phoneE164)}&Channel=sms',
      );
      if (res.statusCode == 201) return null; // success
      return 'Twilio error ${res.statusCode}: ${res.data}';
    } on DioException catch (e) {
      final body = e.response?.data;
      final msg  = body is Map ? body['message'] ?? body.toString() : e.message;
      return 'Twilio: $msg';
    }
  }

  /// Returns null on success, or an error message string on failure.
  static Future<String?> verifyOTP(String phoneE164, String code) async {
    try {
      final res = await _dio.post(
        '$_baseUrl/VerificationCheck',
        data: 'To=${Uri.encodeComponent(phoneE164)}&Code=$code',
      );
      if (res.statusCode == 200 && res.data['status'] == 'approved') {
        return null; // success
      }
      return 'Code not approved — status: ${res.data['status']}';
    } on DioException catch (e) {
      final body = e.response?.data;
      final msg  = body is Map ? body['message'] ?? body.toString() : e.message;
      return 'Twilio: $msg';
    }
  }
}
