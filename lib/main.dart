import 'dart:ui';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/errors/global_exception_handler.dart';
import 'package:thae_nge_lay/core/notifications/notification_manager.dart';
import 'package:thae_nge_lay/core/router/app_router.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';
import 'package:thae_nge_lay/core/theme/app_theme.dart';
import 'package:thae_nge_lay/features/auth/presentation/listeners/single_device_security_listener.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Route uncaught Flutter framework errors to the centralized exception handler
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    GlobalExceptionHandler.logError(
      details.exception,
      details.stack,
      context: 'FlutterError',
    );
  };

  // Route uncaught asynchronous platform errors to the centralized exception handler
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    GlobalExceptionHandler.logError(
      error,
      stack,
      context: 'PlatformDispatcher',
    );
    return true;
  };

  await ScreenUtil.ensureScreenSize();

  // Initialize Native Heads-Up Push Notifications & FCM Engine
  try {
    await NotificationManager.instance.init();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e, stackTrace) {
    GlobalExceptionHandler.logError(
      e,
      stackTrace,
      context: 'Main.initFCM',
    );
  }

  final localStorage = LocalStorageService();
  await localStorage.init();

  runApp(
    ProviderScope(
      overrides: [
        localStorageServiceProvider.overrideWithValue(localStorage),
      ],
      child: const ScreenUtilInit(
        designSize: Size(393, 852),
        minTextAdapt: true,
        splitScreenMode: true,
        child: ThaeThaeApp(),
      ),
    ),
  );
}

class ThaeThaeApp extends HookConsumerWidget {
  const ThaeThaeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(singleDeviceSecurityListenerProvider);
    final router = ref.watch(appRouterProvider);

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final pendingRoute = NotificationManager.instance.consumePendingRoute();
        if (pendingRoute != null) {
          NotificationManager.instance.navigateToRoute(pendingRoute);
        }
      });
      return null;
    }, const []);

    return MaterialApp.router(
      title: 'Thae Thae',
      debugShowCheckedModeBanner: false,
      theme: BelieveTheme.lightTheme,
      routerConfig: router,
    );
  }
}

typedef BelieveUsApp = ThaeThaeApp;
