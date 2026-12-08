import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/features/emergency/domain/emergency_sos_model.dart';
import 'package:thae_nge_lay/features/emergency/presentation/controllers/emergency_controller.dart';
import 'package:thae_nge_lay/features/emergency/presentation/widgets/wd_emergency_actions_card.dart';
import 'package:thae_nge_lay/features/emergency/presentation/widgets/wd_emergency_location_badge.dart';
import 'package:thae_nge_lay/features/emergency/presentation/widgets/wd_emergency_pulsing_siren.dart';
import 'package:thae_nge_lay/features/home/controllers/couple_media_controller.dart';

class EmergencyAlarmScreen extends HookConsumerWidget {
  final EmergencySOSModel? alert;

  const EmergencyAlarmScreen({super.key, this.alert});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pulseController = useAnimationController(
      duration: const Duration(milliseconds: 900),
    );

    useEffect(() {
      pulseController.repeat(reverse: true);
      HapticFeedback.heavyImpact();
      return null;
    }, [pulseController]);

    void resolveAlert() {
      ref.read(emergencyControllerProvider.notifier).dismissAlert();
      if (context.canPop()) {
        context.pop();
      } else {
        context.goNamed(AppRouteNames.home);
      }
    }

    final emergencyState = ref.watch(emergencyControllerProvider);
    final activeAlert = alert ?? emergencyState.activeAlert;
    final coupleMedia = ref.watch(coupleMediaProvider);

    final isSender = activeAlert?.isSender ?? true;
    final partnerName = coupleMedia.partnerName.isNotEmpty
        ? coupleMedia.partnerName
        : 'Partner';
    final senderName = isSender
        ? 'You'
        : (activeAlert?.senderName ?? partnerName);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          HapticFeedback.mediumImpact();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF180305),
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: pulseController,
                builder: (context, _) {
                  final glowOpacity = 0.25 + (pulseController.value * 0.35);
                  return Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.2,
                        colors: [
                          Colors.red.withValues(alpha: glowOpacity),
                          const Color(0xFF280205).withValues(alpha: 0.9),
                          const Color(0xFF120002),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    RepaintBoundary(
                      child: WdEmergencyPulsingSiren(
                        pulseController: pulseController,
                        isSender: isSender,
                        senderName: senderName,
                        partnerName: partnerName,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    WdEmergencyLocationBadge(activeAlert: activeAlert),
                    SizedBox(height: 24.h),
                    WdEmergencyActionsCard(
                      isSender: isSender,
                      senderName: senderName,
                      onResolve: resolveAlert,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
