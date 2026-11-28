import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

/// The Drawer used to move between Home and Favourites, and to log out.
/// It navigates with context.go (Part C, Test 1).
class AppDrawer extends StatelessWidget {
  /// The path of the page that shows this drawer, e.g. "/home".
  final String currentPath;

  const AppDrawer({super.key, required this.currentPath});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);

    void goTo(String path) {
      Navigator.of(context).pop(); // close the drawer
      if (path != currentPath) router.go(path);
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.account_circle, size: 48),
                const SizedBox(height: 8),
                Text(
                  AuthService.currentUser ?? '',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            selected: currentPath == '/home',
            onTap: () => goTo('/home'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Favourites'),
            selected: currentPath == '/fav',
            onTap: () => goTo('/fav'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              Navigator.of(context).pop();
              await AuthService.logOut();
              router.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
