import 'dart:io';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/router/route_names.dart';
import 'package:thae_nge_lay/core/services/media_picker_service.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/core/widgets/app_error_dialog.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_controller.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_auth_tab_switcher.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_email_otp_sheet.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_google_sign_in_button.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_login_header.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_login_sign_in_tab.dart';
import 'package:thae_nge_lay/features/auth/presentation/widgets/wd_login_sign_up_tab.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: BelieveColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTabIndex = useState(0);
    final loginEmailController = useTextEditingController();
    final loginPasswordController = useTextEditingController();
    final regNameController = useTextEditingController();
    final regEmailController = useTextEditingController();
    final regPasswordController = useTextEditingController();
    final selectedRole = useState('BOYFRIEND');
    final selectedBirthday = useState<DateTime?>(null);
    final pickedAvatarFile = useState<File?>(null);

    Future<void> pickAvatar() async {
      final file = await ref.read(mediaPickerServiceProvider).pickAndCropImage(
            context: context,
            cropType: CropType.circleAvatar,
            title: 'Choose Profile Photo',
          );
      if (file != null && context.mounted) {
        pickedAvatarFile.value = file;
      }
    }

    Future<void> pickBirthday() async {
      final now = DateTime.now();
      final initial = selectedBirthday.value ?? DateTime(now.year - 22, 1, 1);
      final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(1960),
        lastDate: now,
        helpText: 'Select Your Birthday',
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: BelieveColors.primary,
                onPrimary: Colors.white,
                onSurface: BelieveColors.textPrimary,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null && context.mounted) {
        selectedBirthday.value = picked;
      }
    }

    Future<void> onLogin() async {
      final email = loginEmailController.text.trim();
      final password = loginPasswordController.text;

      if (email.isEmpty || !email.contains('@')) {
        _showError(context, 'Please enter a valid email address.');
        return;
      }
      if (password.isEmpty) {
        _showError(context, 'Please enter your password.');
        return;
      }

      final success = await ref.read(authControllerProvider.notifier).login(
            email: email,
            password: password,
          );
      if (!success && context.mounted) {
        final err = ref.read(authControllerProvider).errorMessage;
        AppErrorDialog.show(
          context,
          err ?? 'Login failed. Please check your credentials.',
          onRetry: onLogin,
        );
      }
    }

    Future<void> onRegister() async {
      final name = regNameController.text.trim();
      final email = regEmailController.text.trim();
      final password = regPasswordController.text;

      if (name.isEmpty) {
        _showError(context, 'Please enter your romantic name or nickname.');
        return;
      }
      if (selectedBirthday.value == null) {
        _showError(context, 'Please select your birthday date.');
        return;
      }
      if (email.isEmpty || !email.contains('@')) {
        _showError(context, 'Please enter a valid email address.');
        return;
      }
      if (password.length < 6) {
        _showError(context, 'Password must be at least 6 characters.');
        return;
      }

      final success = await ref.read(authControllerProvider.notifier).register(
            email: email,
            password: password,
            displayName: name,
            role: selectedRole.value,
            birthday: selectedBirthday.value,
            avatarFile: pickedAvatarFile.value,
          );

      if (!success && context.mounted) {
        final err = ref.read(authControllerProvider).errorMessage;
        AppErrorDialog.show(
          context,
          err ?? 'Registration failed. Please try again.',
          onRetry: onRegister,
        );
      }
    }

    Future<void> onGoogleSignIn() async {
      final success = await ref.read(authControllerProvider.notifier).signInWithGoogle(
            role: selectedRole.value,
            birthday: selectedBirthday.value,
          );
      if (!success && context.mounted) {
        final err = ref.read(authControllerProvider).errorMessage;
        if (err != null) {
          AppErrorDialog.show(
            context,
            err,
            onRetry: onGoogleSignIn,
          );
        }
      }
    }

    void onEmailOtpSignIn() {
      final prefillEmail = (activeTabIndex.value == 0
              ? loginEmailController.text
              : regEmailController.text)
          .trim();
      WdEmailOtpSheet.show(
        context: context,
        initialEmail: prefillEmail,
        onOtpSent: (email) {
          if (!context.mounted) return;
          context.pushNamed(AppRouteNames.otpVerify, extra: email);
        },
      );
    }

    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: BelieveColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const WdLoginHeader(),
              WdAuthTabSwitcher(
                activeIndex: activeTabIndex.value,
                onTabSelected: (idx) => activeTabIndex.value = idx,
                tabs: const ['Sign In', 'Sign Up'],
              ),
              SizedBox(height: 18.h),
              if (activeTabIndex.value == 0)
                WdLoginSignInTab(
                  emailController: loginEmailController,
                  passwordController: loginPasswordController,
                  isLoading: authState.isLoading,
                  onLogin: onLogin,
                )
              else
                WdLoginSignUpTab(
                  nameController: regNameController,
                  emailController: regEmailController,
                  passwordController: regPasswordController,
                  selectedRole: selectedRole.value,
                  selectedBirthday: selectedBirthday.value,
                  pickedAvatarFile: pickedAvatarFile.value,
                  isLoading: authState.isLoading,
                  onRoleChanged: (role) => selectedRole.value = role,
                  onPickAvatar: pickAvatar,
                  onPickBirthday: pickBirthday,
                  onRegister: onRegister,
                ),
              SizedBox(height: 18.h),
              WdGoogleSignInButton(
                isLoading: authState.isLoading,
                onGoogleSignIn: onGoogleSignIn,
                onEmailOtpSignIn: onEmailOtpSignIn,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
