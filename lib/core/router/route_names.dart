abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const otpVerify = '/otp-verify';
  static const profileSetup = '/profile-setup';
  static const pairing = '/pairing';
  static const locationGuard = '/location-guard';
  static const home = '/home';
  static const chat = '/chat';
  static const map = '/map';
  static const locationDetails = '/location-details';
  static const gifting = '/gifting';
  static const paymentCallback = '/payment/callback';
  static const anniversary = '/anniversary';
  static const settings = '/settings';
  static const contactUs = '/contact-us';
  static const emergencyAlarm = '/emergency-alarm';
}

abstract final class AppRouteNames {
  static const onboarding = 'onboarding';
  static const login = 'login';
  static const forgotPassword = 'forgotPassword';
  static const otpVerify = 'otpVerify';
  static const profileSetup = 'profileSetup';
  static const pairing = 'pairing';
  static const locationGuard = 'locationGuard';
  static const home = 'home';
  static const chat = 'chat';
  static const map = 'map';
  static const locationDetails = 'locationDetails';
  static const gifting = 'gifting';
  static const paymentCallback = 'paymentCallback';
  static const anniversary = 'anniversary';
  static const settings = 'settings';
  static const contactUs = 'contactUs';
  static const emergencyAlarm = 'emergencyAlarm';

  static const Map<String, String> _pathToName = {
    AppRoutes.onboarding: onboarding,
    AppRoutes.login: login,
    AppRoutes.forgotPassword: forgotPassword,
    AppRoutes.otpVerify: otpVerify,
    AppRoutes.profileSetup: profileSetup,
    AppRoutes.pairing: pairing,
    AppRoutes.locationGuard: locationGuard,
    AppRoutes.home: home,
    AppRoutes.chat: chat,
    AppRoutes.map: map,
    AppRoutes.locationDetails: locationDetails,
    AppRoutes.gifting: gifting,
    AppRoutes.paymentCallback: paymentCallback,
    AppRoutes.anniversary: anniversary,
    AppRoutes.settings: settings,
    AppRoutes.contactUs: contactUs,
    AppRoutes.emergencyAlarm: emergencyAlarm,
  };

  static String? fromPath(String path) => _pathToName[path];
}
