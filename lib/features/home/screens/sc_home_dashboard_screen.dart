import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/chat/presentation/controllers/unread_messages_controller.dart';
import 'package:thae_nge_lay/features/chat/presentation/screens/sc_chat_screen.dart';
import 'package:thae_nge_lay/features/emergency/presentation/controllers/emergency_controller.dart';
import 'package:thae_nge_lay/features/gifting/presentation/controllers/unseen_gifts_controller.dart';
import 'package:thae_nge_lay/features/gifting/presentation/widgets/wd_gift_selection_sheet.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_anniversary_milestone_glass_card.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_floating_glass_nav_bar.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_full_bleed_couple_hero.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_gift_shop_preview.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_interlocking_dual_avatars.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_live_partner_trust_pill.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_partner_birthday_glass_card.dart';
import 'package:thae_nge_lay/features/home/widgets/wd_quick_actions_row.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/screens/sc_partner_location_detail_screen.dart';

class HomeDashboardScreen extends HookConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTabIndex = useState(0);

    ref.listen<EmergencyState>(emergencyControllerProvider, (prev, next) {
      if (next.isAlarmActive && (prev == null || !prev.isAlarmActive)) {
        context.pushNamed(
          AppRouteNames.emergencyAlarm,
          extra: next.activeAlert,
        );
      }
    });

    final safeAreaBottom = MediaQuery.paddingOf(context).bottom;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    const bottomNavHeight = 76.0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: BelieveColors.background,
      body: Stack(
        children: [
          IndexedStack(
            index: currentTabIndex.value,
            children: [
              _buildUsSanctuaryView(
                context,
                bottomNavHeight: bottomNavHeight,
                safeAreaBottom: safeAreaBottom,
                onOpenChat: () => currentTabIndex.value = 1,
              ),
              const ChatScreen(
                hasBottomNavBar: true,
                bottomNavHeight: bottomNavHeight,
              ),
              const PartnerLocationDetailScreen(),
              WdGiftShopPreview(
                onOpenGiftingSheet: () => GiftSelectionSheet.show(context),
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              offset: isKeyboardOpen ? const Offset(0, 1.4) : Offset.zero,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: AnimatedOpacity(
                opacity: isKeyboardOpen ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: isKeyboardOpen,
                  child: FloatingGlassNavBar(
                    selectedIndex: currentTabIndex.value,
                    onTabSelected: (index) {
                      if (index == 1) {
                        ref.read(unreadMessagesProvider.notifier).markAsRead();
                        currentTabIndex.value = index;
                      } else if (index == 2) {
                        context.pushNamed(AppRouteNames.locationDetails);
                      } else if (index == 3) {
                        ref
                            .read(unseenGiftsProvider.notifier)
                            .markGiftsAsSeen();
                        GiftSelectionSheet.show(context);
                      } else {
                        currentTabIndex.value = index;
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsSanctuaryView(
    BuildContext context, {
    required double bottomNavHeight,
    required double safeAreaBottom,
    required VoidCallback onOpenChat,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: bottomNavHeight + safeAreaBottom + 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RepaintBoundary(child: FullBleedCoupleHero()),
          Transform.translate(
            offset: Offset(0, -32.h),
            child: const InterlockingDualAvatars(),
          ),
          RepaintBoundary(
            child: LivePartnerTrustPill(
              onTap: () => context.pushNamed(AppRouteNames.locationDetails),
            ),
          ),
          const PartnerBirthdayGlassCard(),
          AnniversaryMilestoneGlassCard(
            onTapAdd: () => context.pushNamed(AppRouteNames.anniversary),
          ),
          SizedBox(height: 12.h),
          WdQuickActionsRow(
            onOpenChat: onOpenChat,
            onOpenGifting: () => GiftSelectionSheet.show(context),
          ),
        ],
      ),
    );
  }
}
