import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/phone_screen.dart';
import '../../features/auth/screens/role_screen.dart';
import '../../features/auth/screens/setup_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/consumer/browse/screens/browse_screen.dart';
import '../../features/consumer/cart/screens/cart_screen.dart';
import '../../features/consumer/home/data/mock_home_data.dart';
import '../../features/consumer/home/screens/home_screen.dart';
import '../../features/consumer/orders/screens/notifications_screen.dart';
import '../../features/consumer/orders/screens/order_tracking_screen.dart';
import '../../features/consumer/tracking/screens/tracking_playground_screen.dart';
import '../../features/consumer/orders/screens/orders_screen.dart';
import '../../features/consumer/product/screens/product_detail_screen.dart';
import '../../features/consumer/profile/screens/profile_screen.dart';
import '../../features/consumer/shell/consumer_shell.dart';
import '../../features/consumer/checkout/screens/checkout_screen.dart';
import '../../features/consumer/order_confirm/screens/order_confirm_screen.dart';
import '../../features/consumer/vendor_profile/screens/store_profile_screen.dart';
import '../../features/vendor/dashboard/screens/vendor_dashboard_screen.dart';
import '../../features/vendor/onboarding/screens/vendor_application_screen.dart';
import '../../features/vendor/onboarding/screens/vendor_pending_screen.dart';
import '../../features/vendor/earnings/screens/vendor_earnings_screen.dart';
import '../../features/vendor/orders/screens/vendor_orders_screen.dart';
import '../../features/vendor/products/models/product_model.dart';
import '../../features/vendor/products/screens/add_product_screen.dart';
import '../../features/vendor/products/screens/vendor_products_screen.dart';
import '../../features/vendor/profile/screens/vendor_profile_screen.dart';
import '../../features/vendor/shell/vendor_shell.dart';
import '../../features/admin/screens/driver_applications_screen.dart';
import '../../shared/screens/placeholder_screen.dart';
import '../constants/app_constants.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  debugLogDiagnostics: false,
  routes: [
    // --- Splash ---
    GoRoute(
      path: AppRoutes.splash,
      pageBuilder: (context, state) =>
          _noTransitionPage(state: state, child: const SplashScreen()),
    ),

    // --- Onboarding ---
    GoRoute(
      path: AppRoutes.onboarding,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const OnboardingScreen()),
    ),

    // --- Auth ---
    GoRoute(
      path: AppRoutes.authPhone,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const PhoneScreen()),
    ),
    GoRoute(
      path: AppRoutes.authOtp,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: OtpScreen(phone: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: AppRoutes.authSetup,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: SetupScreen(phone: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: AppRoutes.authRole,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const RoleScreen()),
    ),

    // --- Consumer Shell (5 tabs: Home, Browse, Cart, Orders, Profile) ---
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, navigationShell) => _noTransitionPage(
        state: state,
        child: ConsumerShell(navigationShell: navigationShell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              pageBuilder: (context, state) =>
                  _noTransitionPage(state: state, child: const HomeScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.browse,
              pageBuilder: (context, state) =>
                  _noTransitionPage(state: state, child: const BrowseScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.cart,
              pageBuilder: (context, state) =>
                  _noTransitionPage(state: state, child: const CartScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.orders,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const ConsumerOrdersScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              pageBuilder: (context, state) =>
                  _noTransitionPage(state: state, child: const ProfileScreen()),
            ),
          ],
        ),
      ],
    ),

    // --- Vendor Shell ---
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, navigationShell) => _noTransitionPage(
        state: state,
        child: VendorShell(navigationShell: navigationShell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.vendorDashboard,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const VendorDashboardScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.vendorProducts,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const VendorProductsScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.vendorOrders,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const VendorOrdersScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.vendorEarnings,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const VendorEarningsScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.vendorProfile,
              pageBuilder: (context, state) => _noTransitionPage(
                state: state,
                child: const VendorProfileScreen(),
              ),
            ),
          ],
        ),
      ],
    ),

    // --- Consumer Push Routes (no bottom nav) ---
    GoRoute(
      path: '/product/:id',
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: ProductDetailScreen(
          product: state.extra as MockProduct? ?? MockHomeData.products.first,
        ),
      ),
    ),
    GoRoute(
      path: '/store/:id',
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: StoreProfileScreen(
          store: state.extra as MockStore? ?? MockHomeData.stores.first,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.checkout,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const CheckoutScreen()),
    ),
    GoRoute(
      path: AppRoutes.orderConfirm,
      pageBuilder: (context, state) => _noTransitionPage(
        state: state,
        child: OrderConfirmScreen(orderId: state.extra as String?),
      ),
    ),
    GoRoute(
      path: '/order/:id',
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: OrderTrackingScreen(
          orderId: state.extra as String? ?? state.pathParameters['id'] ?? '',
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const NotificationsScreen()),
    ),
    GoRoute(
      path: AppRoutes.addresses,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: const PlaceholderScreen(
          title: 'Saved Addresses',
          subtitle: 'Coming in Phase 5',
        ),
      ),
    ),

    // --- Tracking Playground (Testing) ---
    GoRoute(
      path: '/tracking-playground',
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const TrackingPlaygroundScreen()),
    ),

    // --- Trader Routes ---
    GoRoute(
      path: AppRoutes.traderHome,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: const PlaceholderScreen(
          title: 'Trader Mode',
          subtitle: 'Coming in Phase 7',
        ),
      ),
    ),

    // --- Vendor Onboarding ---
    GoRoute(
      path: AppRoutes.vendorApply,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const VendorApplicationScreen()),
    ),
    GoRoute(
      path: AppRoutes.vendorPending,
      pageBuilder: (context, state) =>
          _noTransitionPage(state: state, child: const VendorPendingScreen()),
    ),

    // --- Vendor Push Routes ---
    GoRoute(
      path: AppRoutes.vendorProductAdd,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: AddProductScreen(
          editProduct: state.extra is Product ? state.extra as Product : null,
        ),
      ),
    ),
    GoRoute(
      path: '/vendor/order/:id',
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: const PlaceholderScreen(
          title: 'Order Detail',
          subtitle: 'Coming in Phase 8',
        ),
      ),
    ),

    // Admin Routes
    GoRoute(
      path: '/admin/drivers',
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const DriverApplicationsScreen()),
    ),
  ],
);

Page<void> _noTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return NoTransitionPage<void>(key: state.pageKey, child: child);
}

Page<void> _slidePage({required GoRouterState state, required Widget child}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 280),
  );
}
