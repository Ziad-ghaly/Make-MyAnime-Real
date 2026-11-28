import 'package:go_router/go_router.dart';

import 'pages/fav_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';

/// Home and Favourites are normal GoRoute pages (no ShellRoute) for Part C.
final router = GoRouter(
  initialLocation: '/home',
  // Runs before every navigation: the app remembers who is logged in.
  redirect: (context, state) {
    final loggedIn = AuthService.isLoggedIn;
    final atLogin = state.matchedLocation == '/login';
    if (!loggedIn && !atLogin) return '/login';
    if (loggedIn && atLogin) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(path: '/home', builder: (context, state) => const HomePage()),
    GoRoute(path: '/fav', builder: (context, state) => const FavPage()),
  ],
);
