import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/onboarding/domain/onboarding_item.dart';

class WdOnboardingPageCard extends StatelessWidget {
  final OnboardingItem item;

  const WdOnboardingPageCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final primaryColor = item.gradientColors.first;
    final secondaryColor = item.gradientColors.length > 1
        ? item.gradientColors[1]
        : primaryColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 460;
        final heroWidth = (isCompact ? 200.w : 256.w).clamp(180.0, 290.0);
        final heroHeight = (isCompact ? 180.h : 236.h).clamp(160.0, 260.0);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: 28.w,
            vertical: isCompact ? 8.h : 16.h,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - (isCompact ? 16.h : 32.h))
                  .clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Ambient radial glow framing the hero illustration
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: heroWidth + 40.w,
                      height: heroHeight + 24.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            primaryColor.withValues(alpha: 0.22),
                            secondaryColor.withValues(alpha: 0.12),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26.r),
                      child: Container(
                        width: heroWidth,
                        height: heroHeight,
                        color: BelieveColors.background,
                        child: item.imagePath.toLowerCase().endsWith('.svg')
                            ? SvgPicture.asset(
                                item.imagePath,
                                width: heroWidth,
                                height: heroHeight,
                                fit: BoxFit.contain,
                                placeholderBuilder: (_) => _FallbackIconBadge(
                                  gradientColors: item.gradientColors,
                                  icon: item.icon ?? LucideIcons.sparkles,
                                ),
                              )
                            : Image.asset(
                                item.imagePath,
                                width: heroWidth,
                                height: heroHeight,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return _FallbackIconBadge(
                                    gradientColors: item.gradientColors,
                                    icon: item.icon ?? LucideIcons.sparkles,
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 22.h : 34.h),

                // Title
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: isCompact ? 22.sp : 25.sp,
                    fontWeight: FontWeight.w800,
                    color: BelieveColors.textPrimary,
                    height: 1.25,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: isCompact ? 10.h : 14.h),

                // Subtitle
                Text(
                  item.subtitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: isCompact ? 13.sp : 14.sp,
                    fontWeight: FontWeight.w400,
                    color: BelieveColors.textSecondary,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FallbackIconBadge extends StatelessWidget {
  final List<Color> gradientColors;
  final IconData icon;

  const _FallbackIconBadge({required this.gradientColors, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 132.w,
        height: 132.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(icon, size: 58.r, color: Colors.white),
      ),
    );
  }
}
