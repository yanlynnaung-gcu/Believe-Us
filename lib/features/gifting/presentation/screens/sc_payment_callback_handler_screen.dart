import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/theme/glassmorphic_card.dart';
import 'package:thae_nge_lay/features/gifting/presentation/controllers/gifting_controller.dart';

class PaymentCallbackHandlerScreen extends HookConsumerWidget {
  final String status;
  final String? orderId;
  final String? transactionRef;
  final String? provider;

  const PaymentCallbackHandlerScreen({
    super.key,
    required this.status,
    this.orderId,
    this.transactionRef,
    this.provider,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isVerifying = useState(true);
    final resultError = useState<String?>(null);
    final successRef = useState<String?>(null);

    useEffect(() {
      var cancelled = false;
      Future<void> verify() async {
        final controller = ref.read(giftingControllerProvider.notifier);
        final tx = await controller.verifyPaymentReturn(
          status: status,
          orderId: orderId,
          transactionRef: transactionRef,
        );

        if (cancelled || !context.mounted) return;

        if (tx != null) {
          isVerifying.value = false;
          successRef.value = tx.transactionRef;
          await Future.delayed(const Duration(milliseconds: 1400));
          if (!cancelled && context.mounted) {
            context.goNamed(AppRouteNames.chat);
          }
        } else {
          final err = ref.read(giftingControllerProvider).errorMessage;
          isVerifying.value = false;
          resultError.value = err ??
              (status.toLowerCase() == 'cancel'
                  ? 'Payment cancelled in external wallet app.'
                  : 'Payment verification failed.');
        }
      }

      WidgetsBinding.instance.addPostFrameCallback((_) => verify());
      return () {
        cancelled = true;
      };
    }, const []);

    final isKBZ = (provider ?? '').toUpperCase().contains('KBZ') ||
        (provider ?? '').toUpperCase().contains('KPAY');

    return Scaffold(
      backgroundColor: BelieveColors.background,
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: GlassmorphicCard(
            padding: EdgeInsets.all(28.r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isVerifying.value) ...[
                  SizedBox(
                    width: 56.r,
                    height: 56.r,
                    child: CircularProgressIndicator(
                      strokeWidth: 3.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isKBZ ? BelieveColors.kbzPay : BelieveColors.wavePayDark,
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    'Verifying Payment...',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: BelieveColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Confirming your transaction with Myanmar mobile wallet.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.sp,
                      color: BelieveColors.textSecondary,
                    ),
                  ),
                ] else if (resultError.value != null) ...[
                  Container(
                    width: 56.r,
                    height: 56.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: BelieveColors.error.withValues(alpha: 0.1),
                    ),
                    child: const Icon(
                      LucideIcons.alertCircle,
                      color: BelieveColors.error,
                      size: 30,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Payment Status',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: BelieveColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    resultError.value!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.sp,
                      color: BelieveColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  ElevatedButton(
                    onPressed: () => context.goNamed(AppRouteNames.chat),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BelieveColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 12.h,
                      ),
                    ),
                    child: Text(
                      'Back to Chat',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: 60.r,
                    height: 60.r,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: BelieveColors.primaryGradient,
                    ),
                    child: const Icon(
                      LucideIcons.check,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Gift Delivered! ❤️',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 19.sp,
                      fontWeight: FontWeight.w700,
                      color: BelieveColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'Reference: ${successRef.value ?? transactionRef ?? ""}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: BelieveColors.primaryDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
