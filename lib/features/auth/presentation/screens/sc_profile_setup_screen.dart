import 'dart:io';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/services/media_picker_service.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/widgets/app_error_dialog.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_controller.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_state_notifier.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_profile_anniversary_picker.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_profile_avatar_selector.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_profile_birthday_card.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_profile_header.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_profile_save_button.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_signup_role_selector.dart';

class ProfileSetupScreen extends HookConsumerWidget {
  const ProfileSetupScreen({super.key});

  static const List<String> _avatarUrls = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200',
  ];

  void _showFeedback(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: BelieveColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialUser = useMemoized(() => ref.read(authStateProvider));
    final initialName = (initialUser != null &&
            initialUser.displayName != 'Couple Member' &&
            initialUser.displayName != 'My Love')
        ? initialUser.displayName
        : '';

    final nameController = useTextEditingController(text: initialName);
    final selectedRole = useState(initialUser?.role ?? 'BOYFRIEND');
    final selectedBirthday = useState<DateTime?>(initialUser?.birthday);
    final selectedAnniversary = useState<DateTime?>(initialUser?.anniversaryDate);
    final selectedAvatarIndex = useState(0);
    final customAvatarFile = useState<File?>(null);

    Future<void> pickBirthdayDate() async {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: selectedBirthday.value ?? DateTime(now.year - 22, 1, 1),
        firstDate: DateTime(1960),
        lastDate: now,
        helpText: 'Select Your Birthday',
      );
      if (picked != null && context.mounted) {
        selectedBirthday.value = picked;
      }
    }

    Future<void> pickAnniversaryDate() async {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: selectedAnniversary.value ?? now,
        firstDate: DateTime(2000),
        lastDate: now,
        helpText: 'Select Anniversary Date',
      );
      if (picked != null && context.mounted) {
        selectedAnniversary.value = picked;
      }
    }

    Future<void> pickCustomAvatar() async {
      final picker = ref.read(mediaPickerServiceProvider);
      final file = await picker.pickAndCropImage(
        context: context,
        cropType: CropType.circleAvatar,
        title: 'Choose Profile Photo',
      );
      if (file != null && context.mounted) {
        customAvatarFile.value = file;
      }
    }

    Future<void> onSaveProfile() async {
      final name = nameController.text.trim();
      if (name.isEmpty) {
        _showFeedback(context, 'Please enter your romantic name or nickname.');
        return;
      }
      if (selectedBirthday.value == null) {
        _showFeedback(context, 'Please select your birthday date.');
        return;
      }

      final avatarUrl = customAvatarFile.value != null
          ? customAvatarFile.value!.path
          : _avatarUrls[selectedAvatarIndex.value];

      final success =
          await ref.read(authControllerProvider.notifier).completeProfile(
                displayName: name,
                photoUrl: avatarUrl,
                role: selectedRole.value,
                birthday: selectedBirthday.value,
                anniversaryDate: selectedAnniversary.value ?? DateTime.now(),
              );

      if (context.mounted) {
        if (success) {
          final user = ref.read(authStateProvider);
          if (user != null &&
              user.partnerId != null &&
              user.coupleSpaceId != null) {
            context.goNamed(AppRouteNames.home);
          } else {
            context.goNamed(AppRouteNames.pairing);
          }
        } else {
          final error = ref.read(authControllerProvider).errorMessage;
          AppErrorDialog.show(
            context,
            error ?? 'Failed to complete profile.',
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
        title: Text(
          'Our Profile',
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.w700,
            fontSize: 20.sp,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const WdProfileHeader(),
              WdProfileAvatarSelector(
                customAvatarFile: customAvatarFile.value,
                selectedAvatarIndex: selectedAvatarIndex.value,
                avatarUrls: _avatarUrls,
                onPickCustomAvatar: pickCustomAvatar,
                onSelectPreset: (index) {
                  customAvatarFile.value = null;
                  selectedAvatarIndex.value = index;
                },
              ),
              SizedBox(height: 20.h),
              WdSignupRoleSelector(
                selectedRole: selectedRole.value,
                onRoleSelected: (role) => selectedRole.value = role,
              ),
              SizedBox(height: 20.h),
              Text(
                'Your Romantic Name',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: BelieveColors.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              TextField(
                controller: nameController,
                style: GoogleFonts.plusJakartaSans(fontSize: 15.sp),
                decoration: InputDecoration(
                  prefixIcon: const Icon(LucideIcons.user, size: 20),
                  hintText: 'e.g. Ko Ko or Thae Thae',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                ),
              ),
              SizedBox(height: 20.h),
              WdProfileBirthdayCard(
                selectedBirthday: selectedBirthday.value,
                onPickBirthday: pickBirthdayDate,
              ),
              SizedBox(height: 20.h),
              WdProfileAnniversaryPicker(
                selectedAnniversary: selectedAnniversary.value,
                onPickAnniversary: pickAnniversaryDate,
              ),
              SizedBox(height: 32.h),
              WdProfileSaveButton(
                isLoading: authState.isLoading,
                onSave: onSaveProfile,
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}
