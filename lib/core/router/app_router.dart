import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_forms.dart';
import '../../features/admin/admin_home.dart';
import '../../features/admin/admin_manage.dart';
import '../../features/admin/admin_messages.dart';
import '../../features/admin/admin_orders.dart';
import '../../features/auth/auth_screens.dart';
import '../../features/cart/cart_screens.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notification_screens.dart';
import '../../features/orders/order_screens.dart';
import '../../features/products/product_screens.dart';
import '../../features/settings/settings_screens.dart';
import '../../features/shell/shells.dart';
import '../../features/support/support_screen.dart';
import '../providers.dart';

/// Role-aware router: guests -> auth screens, customers -> user shell, admins -> admin shell.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final root = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: root,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;
      if (auth.initializing) return loc == '/splash' ? null : '/splash';

      final user = auth.user;
      final isAuthRoute = loc == '/login' || loc == '/signup' || loc == '/splash';
      if (user == null) return (loc == '/login' || loc == '/signup') ? null : '/login';

      if (user.isAdmin) {
        return (isAuthRoute || !loc.startsWith('/admin') && !loc.startsWith('/page') && loc != '/change-password') ? '/admin' : null;
      }
      if (isAuthRoute || loc.startsWith('/admin')) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignUpScreen()),

      // ── Customer shell ──
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => UserShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/orders', builder: (_, __) => const MyOrdersScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cart', builder: (_, __) => const CartScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/support', builder: (_, __) => const SupportScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const SettingsScreen())]),
        ],
      ),
      GoRoute(path: '/category/:id', parentNavigatorKey: root, builder: (_, s) => ProductsScreen(categoryId: int.parse(s.pathParameters['id']!), title: s.uri.queryParameters['name'] ?? '')),
      GoRoute(path: '/product/:id', parentNavigatorKey: root, builder: (_, s) => ProductDetailScreen(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/orders/:id', parentNavigatorKey: root, builder: (_, s) => OrderDetailScreen(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/checkout', parentNavigatorKey: root, builder: (_, __) => const CheckoutScreen()),
      GoRoute(path: '/checkout/success/:number', parentNavigatorKey: root, builder: (_, s) => OrderSuccessScreen(number: s.pathParameters['number']!)),
      GoRoute(path: '/edit-profile', parentNavigatorKey: root, builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: '/change-password', parentNavigatorKey: root, builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: '/page/:slug', parentNavigatorKey: root, builder: (_, s) => InfoPageScreen(slug: s.pathParameters['slug']!)),
      GoRoute(path: '/notifications', parentNavigatorKey: root, builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/admin/broadcast', parentNavigatorKey: root, builder: (_, __) => const AdminBroadcastScreen()),

      // ── Admin shell ──
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/admin', builder: (_, __) => const AdminHomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/orders', builder: (_, __) => const AdminOrdersScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/messages', builder: (_, __) => const AdminMessagesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/profile', builder: (_, __) => const SettingsScreen(admin: true))]),
        ],
      ),
      GoRoute(path: '/admin/orders/:id', parentNavigatorKey: root, builder: (_, s) => AdminOrderDetailScreen(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/admin/customers/:id', parentNavigatorKey: root, builder: (_, s) => AdminCustomerScreen(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/admin/messages/:id', parentNavigatorKey: root, builder: (_, s) => AdminThreadScreen(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/admin/manage/:type', parentNavigatorKey: root, builder: (_, s) => AdminManageScreen(type: s.pathParameters['type']!)),
      GoRoute(
        path: '/admin/form/:type',
        parentNavigatorKey: root,
        builder: (_, s) => AdminFormScreen(type: s.pathParameters['type']!, id: int.tryParse(s.uri.queryParameters['id'] ?? '')),
      ),
    ],
  );
});
