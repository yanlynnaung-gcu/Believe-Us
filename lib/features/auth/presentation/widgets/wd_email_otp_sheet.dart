import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_controller.dart';

class WdEmailOtpSheet extends HookConsumerWidget {
  final String initialEmail;
  final void Function(String email) onOtpSent;

  const WdEmailOtpSheet({
    super.key,
    required this.initialEmail,
    required this.onOtpSent,
  });

  static Future<void> show({
    required BuildContext context,
    String initialEmail = '',
    required void Function(String email) onOtpSent,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: WdEmailOtpSheet(
          initialEmail: initialEmail,
          onOtpSent: onOtpSent,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emailController = useTextEditingController(text: initialEmail);
    final localError = useState<String?>(null);
    final authState = ref.watch(authControllerProvider);

    Future<void> onSendCode() async {
      final email = emailController.text.trim().toLowerCase();
      if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
        localError.value = 'Please enter a valid email address.';
        return;
      }
      localError.value = null;

      final success = await ref
          .read(authControllerProvider.notifier)
          .sendEmailOtp(email);

      if (!context.mounted) return;
      if (success) {
        Navigator.of(context).pop();
        onOtpSent(email);
      } else {
        localError.value =
            ref.read(authControllerProvider).errorMessage ??
            'Failed to send verification code. Please try again.';
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: BelieveColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        border: Border.all(color: BelieveColors.glassBorder),
      ),
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 28.h),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: BelieveColors.textMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 18.h),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: BelieveColors.primaryGradient,
                  ),
                  child: const Icon(
                    LucideIcons.mailCheck,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Email OTP Sign In 💌',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: BelieveColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Enter your email to receive a 6-digit code',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.sp,
                          color: BelieveColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18.h),
            Text(
              'Email Address',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: BelieveColors.textPrimary,
              ),
            ),
            SizedBox(height: 6.h),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (!authState.isLoading) onSendCode();
              },
              style: GoogleFonts.plusJakartaSans(fontSize: 14.sp),
              decoration: InputDecoration(
                prefixIcon: const Icon(LucideIcons.mail, size: 18),
                hintText: 'e.g. koko@gmail.com',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              ),
            ),
            if (localError.value != null) ...[
              SizedBox(height: 10.h),
              Text(
                localError.value!,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: BelieveColors.error,
                ),
              ),
            ],
            SizedBox(height: 20.h),
            GestureDetector(
              onTap: authState.isLoading ? null : onSendCode,
              child: Container(
                height: 52.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: BelieveColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18.r),
                  boxShadow: [
                    BoxShadow(
                      color: BelieveColors.primary.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              LucideIcons.send,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Text(
                                'Send 6-Digit Code 💌',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
