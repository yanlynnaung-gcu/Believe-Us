import 'dart:async';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_controller.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_state_notifier.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_otp_resend_section.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_otp_verify_card.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_otp_verify_header.dart';

class OtpVerifyScreen extends HookConsumerWidget {
  final String email;

  const OtpVerifyScreen({
    super.key,
    required this.email,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllers = useMemoized(
      () => List.generate(6, (_) => TextEditingController()),
    );
    final focusNodes = useMemoized(
      () => List.generate(6, (_) => FocusNode()),
    );

    useEffect(() {
      if (email.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (focusNodes[0].canRequestFocus) {
            focusNodes[0].requestFocus();
          }
        });
      }
      return () {
        for (final c in controllers) {
          c.dispose();
        }
        for (final f in focusNodes) {
          f.dispose();
        }
      };
    }, const []);

    final resendCountdown = useState(60);
    final countdownKey = useState(0);

    useEffect(() {
      final timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (resendCountdown.value > 0) {
          resendCountdown.value--;
        } else {
          timer.cancel();
        }
      });
      return timer.cancel;
    }, [countdownKey.value]);

    String currentOtp() => controllers.map((c) => c.text.trim()).join();

    Future<void> onVerify() async {
      final normalizedEmail = email.trim().toLowerCase();
      if (normalizedEmail.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Missing email address. Please go back and enter your email.'),
            backgroundColor: BelieveColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final otp = currentOtp();
      if (otp.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter all 6 digits of your verification code.'),
            backgroundColor: BelieveColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final result = await ref
          .read(authControllerProvider.notifier)
          .verifyEmailOtp(email: normalizedEmail, otp: otp);

      if (context.mounted) {
        if (result.success) {
          final user = ref.read(authStateProvider);
          if (result.isNewUser || user == null || !user.isProfileComplete) {
            context.goNamed(AppRouteNames.profileSetup);
          } else if (user.partnerId != null && user.coupleSpaceId != null) {
            context.goNamed(AppRouteNames.home);
          } else {
            context.goNamed(AppRouteNames.pairing);
          }
        } else {
          final err = ref.read(authControllerProvider).errorMessage;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err ?? 'Verification failed. Please check the code.'),
              backgroundColor: BelieveColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }

    void onDigitChanged(int index, String value) {
      if (value.length > 1) {
        final digits = value.replaceAll(RegExp(r'\D'), '');
        for (int i = 0; i < 6 && i < digits.length; i++) {
          controllers[i].text = digits[i];
        }
        if (digits.length >= 6) {
          focusNodes[5].requestFocus();
          onVerify();
        } else {
          focusNodes[digits.length.clamp(0, 5)].requestFocus();
        }
        return;
      }

      if (value.isNotEmpty) {
        if (index < 5) {
          focusNodes[index + 1].requestFocus();
        } else {
          focusNodes[index].unfocus();
          if (currentOtp().length == 6) {
            onVerify();
          }
        }
      }
    }

    Future<void> onResendOtp() async {
      if (resendCountdown.value > 0) return;
      final normalizedEmail = email.trim().toLowerCase();
      if (normalizedEmail.isEmpty) return;

      final success = await ref
          .read(authControllerProvider.notifier)
          .sendEmailOtp(normalizedEmail);

      if (context.mounted) {
        if (success) {
          resendCountdown.value = 60;
          countdownKey.value++;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('A fresh 6-digit code has been sent to $email'),
              backgroundColor: BelieveColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          final err = ref.read(authControllerProvider).errorMessage;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err ?? 'Failed to resend code. Please try again.'),
              backgroundColor: BelieveColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }

    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: BelieveColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: BelieveColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              WdOtpVerifyHeader(email: email),
              WdOtpVerifyCard(
                controllers: controllers,
                focusNodes: focusNodes,
                isLoading: authState.isLoading,
                onDigitChanged: onDigitChanged,
                onVerify: onVerify,
              ),
              SizedBox(height: 24.h),
              WdOtpResendSection(
                resendCountdown: resendCountdown.value,
                isLoading: authState.isLoading,
                onResend: onResendOtp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
