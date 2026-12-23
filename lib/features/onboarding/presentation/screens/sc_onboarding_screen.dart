import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/onboarding/domain/onboarding_item.dart';
import 'package:thae_nge_lay/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:thae_nge_lay/features/onboarding/presentation/widgets/wd_onboarding_controls.dart';
import 'package:thae_nge_lay/features/onboarding/presentation/widgets/wd_onboarding_header.dart';
import 'package:thae_nge_lay/features/onboarding/presentation/widgets/wd_onboarding_page_card.dart';

class OnboardingScreen extends HookConsumerWidget {
  const OnboardingScreen({super.key});

  static const List<OnboardingItem> _pages = [
    OnboardingItem(
      title: 'Two Hearts, One Sacred Space',
      subtitle:
          'Created exclusively for couples in long distance relationships. A private 1-to-1 dreamy sanctuary for your love.',
      highlightWord: 'Sacred Space',
      imagePath: 'assets/images/onboarding/onboarding_sacred_space.svg',
      icon: LucideIcons.heart,
      gradientColors: [Color(0xFFFF5E7E), Color(0xFFFF9A9E)],
    ),
    OnboardingItem(
      title: 'Real-Time Closeness Across Miles',
      subtitle:
          'Mandatory live location sharing, distance gauge, and real-time battery status keep you feeling next to each other always.',
      highlightWord: 'Real-Time Closeness',
      imagePath: 'assets/images/onboarding/onboarding_live_closeness.svg',
      icon: LucideIcons.mapPin,
      gradientColors: [Color(0xFFFF5E7E), Color(0xFFB892FF)],
    ),
    OnboardingItem(
      title: 'Gift Surprises with KBZPay & WavePay',
      subtitle:
          'Send voice memos, celebrate anniversaries, and gift monetary blessings instantly through Myanmar mobile payments.',
      highlightWord: 'Gift Surprises',
      imagePath: 'assets/images/onboarding/onboarding_gift_surprises.svg',
      icon: LucideIcons.gift,
      gradientColors: [Color(0xFFD4AF37), Color(0xFFF39C12)],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageController = usePageController();
    final currentIndex = ref.watch(onboardingControllerProvider);
    final isLastPage = currentIndex == _pages.length - 1;

    Future<void> onNext() async {
      final index = ref.read(onboardingControllerProvider);
      if (index < _pages.length - 1) {
        pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
        );
      } else {
        await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
        if (context.mounted) {
          context.goNamed(AppRouteNames.login);
        }
      }
    }

    Future<void> onSkip() async {
      await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
      if (context.mounted) {
        context.goNamed(AppRouteNames.login);
      }
    }

    return Scaffold(
      backgroundColor: BelieveColors.background,
      body: SafeArea(
        child: Column(
          children: [
            WdOnboardingHeader(isLastPage: isLastPage, onSkip: onSkip),
            Expanded(
              child: PageView.builder(
                controller: pageController,
                itemCount: _pages.length,
                onPageChanged: (index) {
                  ref
                      .read(onboardingControllerProvider.notifier)
                      .onPageChanged(index);
                },
                itemBuilder: (context, index) {
                  return WdOnboardingPageCard(item: _pages[index]);
                },
              ),
            ),
            WdOnboardingControls(
              currentIndex: currentIndex,
              pageCount: _pages.length,
              isLastPage: isLastPage,
              onNext: onNext,
            ),
          ],
        ),
      ),
    );
  }
}
