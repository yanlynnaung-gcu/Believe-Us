import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';
import 'package:thae_nge_lay/features/anniversary/presentation/screens/sc_anniversary_screen.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_state_notifier.dart';
import 'package:thae_nge_lay/features/auth/presentation/screens/sc_forgot_password_screen.dart';
import 'package:thae_nge_lay/features/auth/presentation/screens/sc_login_screen.dart';
import 'package:thae_nge_lay/features/auth/presentation/screens/sc_otp_verify_screen.dart';
import 'package:thae_nge_lay/features/auth/presentation/screens/sc_profile_setup_screen.dart';
import 'package:thae_nge_lay/features/chat/presentation/screens/sc_chat_screen.dart';
import 'package:thae_nge_lay/features/emergency/domain/emergency_sos_model.dart';
import 'package:thae_nge_lay/features/emergency/presentation/screens/sc_emergency_alarm_screen.dart';
import 'package:thae_nge_lay/features/gifting/presentation/screens/sc_payment_callback_handler_screen.dart';
import 'package:thae_nge_lay/features/home/screens/sc_home_dashboard_screen.dart';
import 'package:thae_nge_lay/features/location/presentation/controllers/location_permission_controller.dart';
import 'package:thae_nge_lay/features/location/presentation/screens/sc_location_permission_required_screen.dart';
import 'package:thae_nge_lay/features/location/presentation/screens/sc_partner_map_screen.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/screens/sc_partner_location_detail_screen.dart';
import 'package:thae_nge_lay/features/onboarding/presentation/screens/sc_onboarding_screen.dart';
import 'package:thae_nge_lay/features/pairing/presentation/screens/sc_pairing_screen.dart';
import 'package:thae_nge_lay/features/settings/screens/sc_contact_us_screen.dart';
import 'package:thae_nge_lay/features/settings/screens/sc_settings_screen.dart';

part 'app_router.g.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'rootNav',
);

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final user = ref.watch(authStateProvider);
  final isLocationGranted = ref.watch(locationPermissionControllerProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: storage.isOnboardingCompleted
        ? AppRoutes.login
        : AppRoutes.onboarding,
    debugLogDiagnostics: true,
    redirect: (BuildContext context, GoRouterState state) {
      final isOnboardingCompleted = storage.isOnboardingCompleted;
      final currentPath = state.matchedLocation;

      // 1. Onboarding Guard
      if (!isOnboardingCompleted) {
        if (currentPath != AppRoutes.onboarding) {
          return AppRoutes.onboarding;
        }
        return null;
      }

      if (currentPath == AppRoutes.onboarding && isOnboardingCompleted) {
        return AppRoutes.login;
      }

      // 2. Authentication Guard
      final isAuthRoute =
          currentPath == AppRoutes.login ||
          currentPath == AppRoutes.otpVerify ||
          currentPath == AppRoutes.forgotPassword;

      if (user == null) {
        if (!isAuthRoute) {
          return AppRoutes.login;
        }
        return null;
      }

      // 3. User Profile Completion Guard
      if (!user.isProfileComplete) {
        if (currentPath != AppRoutes.profileSetup) {
          return AppRoutes.profileSetup;
        }
        return null;
      }

      // 4. Strict 1-to-1 Couple Pairing Guard
      final isPaired = user.partnerId != null && user.coupleSpaceId != null;
      if (!isPaired) {
        if (currentPath != AppRoutes.pairing) {
          return AppRoutes.pairing;
        }
        return null;
      }

      // 5. Mandatory Location Guard (Specification #3)
      if (!isLocationGranted) {
        if (currentPath != AppRoutes.locationGuard) {
          return AppRoutes.locationGuard;
        }
        return null;
      }

      // 6. Redirect authenticated & paired users away from entry screens
      if (isAuthRoute ||
          currentPath == AppRoutes.onboarding ||
          currentPath == AppRoutes.pairing ||
          currentPath == AppRoutes.profileSetup ||
          currentPath == AppRoutes.locationGuard) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        name: AppRouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: AppRouteNames.forgotPassword,
        builder: (context, state) {
          final email =
              state.extra as String? ??
              (state.uri.queryParameters['email'] ?? '');
          return ForgotPasswordScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: AppRoutes.otpVerify,
        name: AppRouteNames.otpVerify,
        builder: (context, state) {
          final email =
              state.extra as String? ??
              (state.uri.queryParameters['email'] ?? '');
          return OtpVerifyScreen(email: email);
        },
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        name: AppRouteNames.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.pairing,
        name: AppRouteNames.pairing,
        builder: (context, state) => const PairingScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationGuard,
        name: AppRouteNames.locationGuard,
        builder: (context, state) => const LocationPermissionRequiredScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: AppRouteNames.home,
        builder: (context, state) => const HomeDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.chat,
        name: AppRouteNames.chat,
        builder: (context, state) => const ChatScreen(hasBottomNavBar: false),
      ),
      GoRoute(
        path: AppRoutes.map,
        name: AppRouteNames.map,
        builder: (context, state) => const PartnerMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationDetails,
        name: AppRouteNames.locationDetails,
        builder: (context, state) => const PartnerLocationDetailScreen(),
      ),
      GoRoute(
        path: AppRoutes.anniversary,
        name: AppRouteNames.anniversary,
        builder: (context, state) => const AnniversaryScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: AppRouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.contactUs,
        name: AppRouteNames.contactUs,
        builder: (context, state) => const ContactUsScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyAlarm,
        name: AppRouteNames.emergencyAlarm,
        builder: (context, state) {
          final alert = state.extra as EmergencySOSModel?;
          return EmergencyAlarmScreen(alert: alert);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentCallback,
        name: AppRouteNames.paymentCallback,
        builder: (context, state) {
          final queryParams = state.uri.queryParameters;
          return PaymentCallbackHandlerScreen(
            status: queryParams['status'] ?? 'success',
            orderId: queryParams['orderId'],
            transactionRef:
                queryParams['txnRef'] ?? queryParams['transactionRef'],
            provider: queryParams['provider'],
          );
        },
      ),
    ],
  );
}
