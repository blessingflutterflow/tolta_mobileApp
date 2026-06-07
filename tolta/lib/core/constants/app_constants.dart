class AppConstants {
  AppConstants._();

  static const String appName = 'Tolta';
  static const String appTagline = 'Fresh groceries, delivered fast';

  static const String currencySymbol = 'R';
  static const String country = 'ZA';
  static const String phonePrefix = '+27';

  static const int otpLength = 6;
  static const int splashDurationMs = 2500;

  static const double deliveryFeeDefault = 25.0;
  static const double freeDeliveryThreshold = 350.0;

  static const int imageQuality = 85;
  static const int imageCacheMaxAge = 7;
}

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String authPhone = '/auth/phone';
  static const String authOtp = '/auth/otp';
  static const String authSetup = '/auth/setup';
  static const String authRole = '/auth/role';

  // Consumer shell tabs
  static const String home = '/home';
  static const String browse = '/browse';
  static const String orders = '/orders';
  static const String profile = '/profile';

  // Consumer push routes (no bottom nav)
  static const String productDetail = '/product/:id';
  static const String storeProfile = '/store/:id';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderConfirm = '/order-confirm';
  static const String orderDetail = '/order/:id';
  static const String notifications = '/notifications';
  static const String addresses = '/addresses';

  // Trader shell tabs
  static const String traderHome = '/trader/home';
  static const String traderBrowse = '/trader/browse';
  static const String traderCart = '/trader/cart';
  static const String traderCheckout = '/trader/checkout';

  // Vendor shell tabs
  static const String vendorDashboard = '/vendor/dashboard';
  static const String vendorApply = '/vendor/apply';
  static const String vendorPending = '/vendor/pending';
  static const String vendorProducts = '/vendor/products';
  static const String vendorOrders = '/vendor/orders';
  static const String vendorEarnings = '/vendor/earnings';
  static const String vendorProfile = '/vendor/profile';

  // Vendor push routes
  static const String vendorProductAdd = '/vendor/products/add';
  static const String vendorOrderDetail = '/vendor/order/:id';

  static String productDetailPath(String id) => '/product/$id';
  static String storeProfilePath(String id) => '/store/$id';
  static String orderDetailPath(String id) => '/order/$id';
  static String vendorOrderDetailPath(String id) => '/vendor/order/$id';
}
