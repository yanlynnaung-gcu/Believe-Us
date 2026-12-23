import 'dart:async';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/widgets/app_error_dialog.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_controller.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_forgot_password_email_step.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_forgot_password_footer.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_forgot_password_header.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_forgot_password_reset_step.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_otp_digit_input_row.dart';

class ForgotPasswordScreen extends HookConsumerWidget {
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  void _showFeedback(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? BelieveColors.error : BelieveColors.success,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentStep = useState(0);
    final emailController = useTextEditingController(text: initialEmail);
    final otpControllers = useMemoized(
      () => List.generate(6, (_) => TextEditingController()),
    );
    final focusNodes = useMemoized(
      () => List.generate(6, (_) => FocusNode()),
    );
    final newPasswordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();
    final resendCountdown = useState(60);
    final countdownKey = useState(0);

    useEffect(() {
      return () {
        for (final c in otpControllers) {
          c.dispose();
        }
        for (final f in focusNodes) {
          f.dispose();
        }
      };
    }, const []);

    useEffect(() {
      if (countdownKey.value == 0) return null;
      final timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (resendCountdown.value > 0) {
          resendCountdown.value--;
        } else {
          timer.cancel();
        }
      });
      return timer.cancel;
    }, [countdownKey.value]);

    void startCountdown() {
      resendCountdown.value = 60;
      countdownKey.value++;
    }

    String currentOtp() => otpControllers.map((c) => c.text.trim()).join();

    Future<void> onRequestOtp() async {
      final email = emailController.text.trim().toLowerCase();
      if (email.isEmpty || !email.contains('@')) {
        _showFeedback(
          context,
          'Please enter a valid email address.',
          isError: true,
        );
        return;
      }
      final success = await ref
          .read(authControllerProvider.notifier)
          .sendForgotPasswordOtp(email);
      if (context.mounted) {
        if (success) {
          currentStep.value = 1;
          startCountdown();
          _showFeedback(context, 'A 6-digit code has been sent to $email');
        } else {
          final err = ref.read(authControllerProvider).errorMessage;
          AppErrorDialog.show(
            context,
            err ?? 'Failed to send OTP code. Please try again.',
            onRetry: onRequestOtp,
          );
        }
      }
    }

    Future<void> onResendOtp() async {
      if (resendCountdown.value > 0) return;
      final email = emailController.text.trim().toLowerCase();
      final success = await ref
          .read(authControllerProvider.notifier)
          .sendForgotPasswordOtp(email);
      if (context.mounted) {
        if (success) {
          startCountdown();
          _showFeedback(context, 'A fresh 6-digit code has been sent to $email');
        } else {
          final err = ref.read(authControllerProvider).errorMessage;
          AppErrorDialog.show(
            context,
            err ?? 'Failed to resend code. Please try again.',
            onRetry: onResendOtp,
          );
        }
      }
    }

    Future<void> onResetPassword() async {
      final email = emailController.text.trim().toLowerCase();
      final otp = currentOtp();
      final newPassword = newPasswordController.text;
      final confirmPassword = confirmPasswordController.text;

      if (otp.length < 6) {
        _showFeedback(
          context,
          'Please enter all 6 digits of your verification code.',
          isError: true,
        );
        return;
      }
      if (newPassword.isEmpty || newPassword.length < 6) {
        _showFeedback(
          context,
          'Password must be at least 6 characters long.',
          isError: true,
        );
        return;
      }
      if (newPassword != confirmPassword) {
        _showFeedback(
          context,
          'Passwords do not match. Please re-enter.',
          isError: true,
        );
        return;
      }

      final success =
          await ref.read(authControllerProvider.notifier).resetPassword(
                email: email,
                otp: otp,
                newPassword: newPassword,
              );

      if (context.mounted) {
        if (success) {
          _showFeedback(
            context,
            'Password reset successfully! Please sign in with your new password.',
          );
          context.goNamed(AppRouteNames.login);
        } else {
          final err = ref.read(authControllerProvider).errorMessage;
          AppErrorDialog.show(
            context,
            err ?? 'Failed to reset password. Please check your code.',
            onRetry: onResetPassword,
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
          icon:
              const Icon(LucideIcons.arrowLeft, color: BelieveColors.textPrimary),
          onPressed: () {
            if (currentStep.value == 1) {
              currentStep.value = 0;
            } else {
              context.pop();
            }
          },
        ),
        title: Text(
          'Forgot Password',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: BelieveColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              WdForgotPasswordHeader(currentStep: currentStep.value),
              if (currentStep.value == 0)
                WdForgotPasswordEmailStep(
                  emailController: emailController,
                  isLoading: authState.isLoading,
                  onRequestOtp: onRequestOtp,
                )
              else
                WdForgotPasswordResetStep(
                  email: emailController.text.trim().toLowerCase(),
                  otpControllers: otpControllers,
                  focusNodes: focusNodes,
                  newPasswordController: newPasswordController,
                  confirmPasswordController: confirmPasswordController,
                  resendCountdown: resendCountdown.value,
                  isLoading: authState.isLoading,
                  onDigitChanged: (index, val) =>
                      WdOtpDigitInputRow.handleDigitChanged(
                    index: index,
                    value: val,
                    controllers: otpControllers,
                    focusNodes: focusNodes,
                  ),
                  onResendOtp: onResendOtp,
                  onEditEmail: () => currentStep.value = 0,
                  onResetPassword: onResetPassword,
                ),
              const WdForgotPasswordFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
