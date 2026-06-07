class AppConstants {
  AppConstants._();

  static const String appName = 'Tolta Driver';
  static const String appTagline = 'Deliver groceries, earn money';

  static const String currencySymbol = 'R';
  static const String country = 'ZA';
  static const String phonePrefix = '+27';

  static const int otpLength = 6;
  static const int splashDurationMs = 2000;
}

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String authPhone = '/auth/phone';
  static const String authOtp = '/auth/otp';
  static const String authSetup = '/auth/setup';
  static const String driverApplication = '/driver/application';
  static const String driverPending = '/driver/pending';
  static const String driverRejected = '/driver/rejected';
  static const String home = '/home';
}
