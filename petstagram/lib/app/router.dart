import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_config.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/pets/screens/pet_profile_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/discover/screens/discover_screen.dart';
import '../features/feed/screens/feed_screen.dart';
import '../features/pets/screens/add_pet_screen.dart';
import '../features/posts/screens/create_post_screen.dart';
import '../features/posts/screens/post_detail_screen.dart';
import '../features/profile/screens/lost_found_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../shared/widgets/main_scaffold.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  redirect: (context, state) {
    final isAuth = SupabaseConfig.isAuthenticated;
    final isAuthRoute = state.matchedLocation == '/login' || state.matchedLocation == '/register';

    if (!isAuth && !isAuthRoute) return '/login';
    if (isAuth && isAuthRoute) return '/home';
    return null;
  },
  refreshListenable: GoRouterRefreshStream(
    SupabaseConfig.authStateChanges.map((state) => state.session),
  ),
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/add-pet',
      builder: (context, state) {
        final isOnboarding = state.uri.queryParameters['onboarding'] == 'true';
        return AddPetScreen(isOnboarding: isOnboarding);
      },
    ),
    GoRoute(
      path: '/new-post',
      builder: (context, state) => const CreatePostScreen(),
    ),
    GoRoute(
      path: '/post/:id',
      builder: (context, state) => PostDetailScreen(postId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/profile/:userId',
      builder: (context, state) => ProfileScreen(userId: state.pathParameters['userId']),
    ),
    GoRoute(
      path: '/pet/:id',
      builder: (context, state) => PetProfileScreen(petId: state.pathParameters['id']!),
    ),
    ShellRoute(
      builder: (context, state, child) => MainScaffold(child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const FeedScreen(),
        ),
        GoRoute(
          path: '/discover',
          builder: (context, state) => const DiscoverScreen(),
        ),
        GoRoute(
          path: '/lost-found',
          builder: (context, state) => const LostFoundScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('😿', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const Text('Sayfa bulunamadı', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => context.go('/home'),
            child: const Text('Ana sayfaya dön'),
          ),
        ],
      ),
    ),
  ),
);

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
