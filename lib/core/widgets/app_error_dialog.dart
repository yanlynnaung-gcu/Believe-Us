import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thae_nge_lay/core/errors/app_exception.dart';
import 'package:thae_nge_lay/core/errors/global_exception_handler.dart';

class _ErrorDialogVisuals {
  final IconData icon;
  final Color accentColor;
  final String defaultTitle;

  const _ErrorDialogVisuals({
    required this.icon,
    required this.accentColor,
    required this.defaultTitle,
  });
}

class AppErrorDialog extends StatelessWidget {
  final AppErrorType errorType;
  final String message;
  final String? title;
  final VoidCallback? onRetry;
  final String? dismissLabel;
  final String? retryLabel;

  const AppErrorDialog({
    super.key,
    required this.errorType,
    required this.message,
    this.title,
    this.onRetry,
    this.dismissLabel,
    this.retryLabel,
  });

  static bool _isShowing = false;

  static Future<void> show(
    BuildContext context,
    Object error, {
    String? title,
    VoidCallback? onRetry,
    String? dismissLabel,
    String? retryLabel,
    bool barrierDismissible = true,
  }) async {
    if (!context.mounted || _isShowing) return;

    final appException = GlobalExceptionHandler.toAppException(error);
    _isShowing = true;
    HapticFeedback.lightImpact();

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: barrierDismissible,
        builder: (dialogContext) => AppErrorDialog(
          errorType: appException.type,
          message: appException.message,
          title: title,
          onRetry: onRetry,
          dismissLabel: dismissLabel,
          retryLabel: retryLabel,
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  static _ErrorDialogVisuals _visualsFor(AppErrorType type) {
    switch (type) {
      case AppErrorType.noInternet:
        return const _ErrorDialogVisuals(
          icon: Icons.wifi_off_rounded,
          accentColor: Color(0xFFE65100),
          defaultTitle: 'No Internet Connection',
        );
      case AppErrorType.timeout:
        return const _ErrorDialogVisuals(
          icon: Icons.timer_off_rounded,
          accentColor: Color(0xFFF59E0B),
          defaultTitle: 'Connection Timed Out',
        );
      case AppErrorType.unauthorized:
        return const _ErrorDialogVisuals(
          icon: Icons.lock_outline_rounded,
          accentColor: Color(0xFFDC2626),
          defaultTitle: 'Incorrect Password',
        );
      case AppErrorType.forbidden:
        return const _ErrorDialogVisuals(
          icon: Icons.gpp_bad_outlined,
          accentColor: Color(0xFFB91C1C),
          defaultTitle: 'Access Denied',
        );
      case AppErrorType.notFound:
        return const _ErrorDialogVisuals(
          icon: Icons.search_off_rounded,
          accentColor: Color(0xFF607D8B),
          defaultTitle: 'Not Found',
        );
      case AppErrorType.serverError:
        return const _ErrorDialogVisuals(
          icon: Icons.cloud_off_rounded,
          accentColor: Color(0xFF991B1B),
          defaultTitle: 'Server Error',
        );
      case AppErrorType.badRequest:
      case AppErrorType.formatError:
        return const _ErrorDialogVisuals(
          icon: Icons.warning_amber_rounded,
          accentColor: Color(0xFFEA580C),
          defaultTitle: 'Invalid Request',
        );
      case AppErrorType.cancelled:
        return const _ErrorDialogVisuals(
          icon: Icons.cancel_outlined,
          accentColor: Color(0xFF64748B),
          defaultTitle: 'Request Cancelled',
        );
      case AppErrorType.unknown:
        return const _ErrorDialogVisuals(
          icon: Icons.error_outline_rounded,
          accentColor: Color(0xFFE11D48),
          defaultTitle: 'Something Went Wrong',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final visuals = _visualsFor(errorType);
    final accent = visuals.accentColor;
    final resolvedTitle = (title != null && title!.trim().isNotEmpty)
        ? title!.trim()
        : visuals.defaultTitle;
    final hasRetry = onRetry != null;
    final resolvedDismissLabel = dismissLabel ?? (hasRetry ? 'Dismiss' : 'OK');
    final resolvedRetryLabel = retryLabel ?? 'Retry';

    final surfaceColor = isDark ? const Color(0xFF1E1B24) : colorScheme.surface;
    final titleColor = colorScheme.onSurface;
    final bodyColor = colorScheme.onSurface.withValues(
      alpha: isDark ? 0.78 : 0.72,
    );

    final badgeSize = 72.r;
    final halfBadge = badgeSize / 2;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      clipBehavior: Clip.none,
      insetPadding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 24.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 360.w),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Dialog card pushed down by half the icon badge height
            Container(
              margin: EdgeInsets.only(top: halfBadge),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(28.r),
                border: Border.all(
                  color: accent.withValues(alpha: isDark ? 0.25 : 0.14),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Padding(
                // Top padding clears the bottom half of the floating icon
                padding: EdgeInsets.fromLTRB(
                  24.w,
                  halfBadge + 18.h,
                  24.w,
                  24.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      resolvedTitle,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w400,
                        color: bodyColor,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    if (hasRetry)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size(0, 48.h),
                                foregroundColor: colorScheme.onSurface
                                    .withValues(alpha: 0.8),
                                backgroundColor: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.03),
                                side: BorderSide(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: isDark ? 0.2 : 0.12,
                                  ),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16.r),
                                ),
                              ),
                              child: Text(
                                resolvedDismissLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                onRetry?.call();
                              },
                              icon: Icon(Icons.refresh_rounded, size: 18.r),
                              label: Text(
                                resolvedRetryLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size(0, 48.h),
                                elevation: 0,
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16.r),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(double.infinity, 48.h),
                            elevation: 0,
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                          ),
                          child: Text(
                            resolvedDismissLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Floating icon badge: half outside, half inside
            Positioned(
              top: 0,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surfaceColor,
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.5 : 0.3),
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: isDark ? 0.32 : 0.22),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Container(
                  margin: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                  ),
                  child: Icon(visuals.icon, size: 34.r, color: accent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension AppErrorDialogContextX on BuildContext {
  Future<void> showErrorDialog(
    Object error, {
    String? title,
    VoidCallback? onRetry,
    String? dismissLabel,
    String? retryLabel,
    bool barrierDismissible = true,
  }) {
    return AppErrorDialog.show(
      this,
      error,
      title: title,
      onRetry: onRetry,
      dismissLabel: dismissLabel,
      retryLabel: retryLabel,
      barrierDismissible: barrierDismissible,
    );
  }
}
