import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/combos/combo_list_screen.dart';
import 'features/combos/combo_form_screen.dart';
import 'features/combos/combo_detail_screen.dart';
import 'features/launch/launch_screen.dart';
import 'features/matches/match_list_screen.dart';
import 'features/matches/match_form_screen.dart';
import 'features/meta/meta_screen.dart';
import 'features/profile/profile_screen.dart';
import 'widgets/bottom_nav.dart';
import 'models/combo.dart';

final _router = GoRouter(
  initialLocation: '/launch',
  redirect: (context, state) {
    final isLoggedIn = Supabase.instance.client.auth.currentUser != null;
    final isAuthRoute = state.matchedLocation.startsWith('/login') ||
        state.matchedLocation.startsWith('/register');
    if (!isLoggedIn && !isAuthRoute) return '/login';
    if (isLoggedIn && isAuthRoute) return '/launch';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
    ShellRoute(
      builder: (context, state, child) => BottomNavShell(child: child),
      routes: [
        GoRoute(
          path: '/launch',
          builder: (_, __) => const LaunchScreen(),
        ),
        GoRoute(
          path: '/combos',
          builder: (_, __) => const ComboListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const ComboFormScreen(),
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final combo = state.extra as Combo;
                return ComboDetailScreen(combo: combo);
              },
            ),
            GoRoute(
              path: ':id/edit',
              builder: (context, state) {
                final combo = state.extra as Combo;
                return ComboFormScreen(combo: combo);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/matches',
          builder: (_, __) => const MatchListScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, __) => const MatchFormScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/meta',
          builder: (_, __) => const MetaScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, __) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);

class BeybladeApp extends ConsumerWidget {
  const BeybladeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Beyblade X Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00B4D8),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        cardColor: const Color(0xFF161B22),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D1117),
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      routerConfig: _router,
    );
  }
}
