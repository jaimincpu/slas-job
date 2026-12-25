import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/admin_export_screen.dart';
import '../../features/admin/presentation/admin_shell.dart';
import '../../features/admin/presentation/candidate_detail_screen.dart';
import '../../features/admin/presentation/create_edit_post_screen.dart';
import '../../features/admin/presentation/post_applicants_screen.dart';
import '../../features/auth/presentation/developer_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/seeker_shell.dart';
import '../../features/profile/presentation/onboarding_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const signup = '/signup';
  static const forgotPassword = '/forgot-password';
  static const developer = '/developer';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const admin = '/admin';
  static const adminExport = '/admin/export';
  static const adminPostNew = '/admin/posts/new';
}

final splashCompletedProvider = StateProvider<bool>((ref) => false);

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(currentUserProfileProvider, (_, __) => notifyListeners());
    ref.listen(splashCompletedProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final splashDone = ref.read(splashCompletedProvider);
      final location = state.matchedLocation;

      if (!splashDone) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final authAsync = ref.read(authStateProvider);
      if (authAsync.isLoading) return null;

      final firebaseUser = authAsync.valueOrNull;
      const publicRoutes = {
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.forgotPassword,
        AppRoutes.developer,
      };

      if (firebaseUser == null) {
        return publicRoutes.contains(location) ? null : AppRoutes.login;
      }

      final profileAsync = ref.read(currentUserProfileProvider);
      if (profileAsync.isLoading) return null;

      final profile = profileAsync.valueOrNull;
      if (profile == null) {
        return publicRoutes.contains(location) ? null : AppRoutes.login;
      }

      // Compute destination based on role & registration completion.
      final targetHome = profile.isAdmin
          ? AppRoutes.admin
          : (profile.isRegistered ? AppRoutes.home : AppRoutes.onboarding);

      if (location == AppRoutes.splash ||
          location == AppRoutes.login ||
          location == AppRoutes.signup ||
          location == AppRoutes.forgotPassword) {
        return targetHome;
      }

      if (!profile.isAdmin && location.startsWith('/admin')) {
        return targetHome;
      }

      if (profile.isEmployee &&
          !profile.isRegistered &&
          location != AppRoutes.onboarding &&
          location != AppRoutes.developer) {
        return AppRoutes.onboarding;
      }

      if (profile.isEmployee &&
          profile.isRegistered &&
          location == AppRoutes.onboarding) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.developer,
        builder: (context, state) => const DeveloperScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const SeekerShell(),
      ),
      GoRoute(
        path: '/jobs/:postId',
        builder: (context, state) {
          final postId = state.pathParameters['postId']!;
          return JobDetailScreen(postId: postId);
        },
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminShell(),
      ),
      GoRoute(
        path: AppRoutes.adminExport,
        builder: (context, state) => const AdminExportScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminPostNew,
        builder: (context, state) => const CreateEditPostScreen(),
      ),
      GoRoute(
        path: '/admin/posts/:postId/edit',
        builder: (context, state) {
          final postId = state.pathParameters['postId']!;
          return CreateEditPostScreen(postId: postId);
        },
      ),
      GoRoute(
        path: '/admin/posts/:postId/applicants',
        builder: (context, state) {
          final postId = state.pathParameters['postId']!;
          final companyName =
              state.uri.queryParameters['company'] ?? 'Applicants';
          return PostApplicantsScreen(
            postId: postId,
            companyName: companyName,
          );
        },
      ),
      GoRoute(
        path: '/admin/candidates/:uid',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          final postId = state.uri.queryParameters['postId'];
          final companyName = state.uri.queryParameters['company'];
          return CandidateDetailScreen(
            uid: uid,
            applicationPostId: postId,
            applicationCompanyName: companyName,
          );
        },
      ),
    ],
  );
});
