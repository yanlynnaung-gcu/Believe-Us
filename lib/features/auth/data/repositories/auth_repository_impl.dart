import 'dart:io';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';
import 'package:thae_nge_lay/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:thae_nge_lay/features/auth/domain/models/user_profile.dart';
import 'package:thae_nge_lay/features/auth/domain/repositories/auth_repository.dart';

part 'auth_repository_impl.g.dart';

class AuthRepositoryImpl with ExceptionHandlerMixin implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl({required AuthRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, Map<String, dynamic>>> sendEmailOtp(String email) {
    return handleEither(
      () => _remoteDataSource.sendEmailOtp(email),
      failureFactory: Failure.auth,
      context: 'AuthRepo.sendEmailOtp',
      fallbackMessage: 'Failed to send verification code. Please try again.',
    );
  }

  @override
  Future<Either<Failure, ({UserProfile user, bool isNewUser})>> verifyEmailOtp({
    required String email,
    required String otp,
  }) {
    return handleEither(
      () => _remoteDataSource.verifyEmailOtp(email: email, otp: otp),
      failureFactory: Failure.auth,
      context: 'AuthRepo.verifyEmailOtp',
      fallbackMessage: 'Verification failed. Please try again.',
    );
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> sendForgotPasswordOtp(
    String email,
  ) {
    return handleEither(
      () => _remoteDataSource.sendForgotPasswordOtp(email),
      failureFactory: Failure.auth,
      context: 'AuthRepo.sendForgotPasswordOtp',
      fallbackMessage: 'Failed to send verification code. Please try again.',
    );
  }

  @override
  Future<Either<Failure, void>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    return handleEither(
      () => _remoteDataSource.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      ),
      failureFactory: Failure.auth,
      context: 'AuthRepo.resetPassword',
      fallbackMessage: 'Failed to reset password. Please try again.',
    );
  }

  @override
  Future<Either<Failure, UserProfile>> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
    DateTime? birthday,
    File? avatarFile,
  }) {
    return handleEither(
      () => _remoteDataSource.register(
        email: email,
        password: password,
        displayName: displayName,
        role: role,
        birthday: birthday,
        avatarFile: avatarFile,
      ),
      failureFactory: Failure.auth,
      context: 'AuthRepo.register',
      fallbackMessage: 'Registration failed. Please check inputs.',
    );
  }

  @override
  Future<Either<Failure, UserProfile>> login({
    required String email,
    required String password,
    String? deviceId,
    String? deviceName,
  }) {
    return handleEither(
      () => _remoteDataSource.login(
        email: email,
        password: password,
        deviceId: deviceId,
        deviceName: deviceName,
      ),
      failureFactory: Failure.auth,
      context: 'AuthRepo.login',
      fallbackMessage: 'Invalid email or password.',
    );
  }

  @override
  Future<Either<Failure, UserProfile>> signInWithGoogle({
    String? role,
    DateTime? birthday,
  }) {
    return handleEither(
      () => _remoteDataSource.signInWithGoogle(
        role: role,
        birthday: birthday,
      ),
      failureFactory: Failure.auth,
      context: 'AuthRepo.signInWithGoogle',
      fallbackMessage: 'Google Sign-In failed.',
    );
  }

  @override
  Future<Either<Failure, String>> uploadAvatar({
    required String userId,
    required File avatarFile,
  }) {
    return handleEither(
      () => _remoteDataSource.uploadAvatar(
        userId: userId,
        avatarFile: avatarFile,
      ),
      failureFactory: Failure.server,
      context: 'AuthRepo.uploadAvatar',
      fallbackMessage: 'Failed to upload profile photo. Please try again.',
    );
  }

  @override
  Future<Either<Failure, String>> uploadCoverPhoto({
    required String coupleSpaceId,
    required File coverFile,
  }) {
    return handleEither(
      () => _remoteDataSource.uploadCoverPhoto(
        coupleSpaceId: coupleSpaceId,
        coverFile: coverFile,
      ),
      failureFactory: Failure.server,
      context: 'AuthRepo.uploadCoverPhoto',
      fallbackMessage: 'Failed to upload cover photo. Please try again.',
    );
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile({
    required String userId,
    required String displayName,
    String? role,
    DateTime? birthday,
    String? avatarUrl,
    DateTime? anniversaryDate,
  }) {
    return handleEither(
      () => _remoteDataSource.updateProfile(
        userId: userId,
        displayName: displayName,
        role: role,
        birthday: birthday,
        avatarUrl: avatarUrl,
        anniversaryDate: anniversaryDate,
      ),
      failureFactory: Failure.server,
      context: 'AuthRepo.updateProfile',
      fallbackMessage: 'Failed to update profile. Please try again.',
    );
  }

  @override
  Future<Either<Failure, void>> signOut() {
    return handleEither(
      () => _remoteDataSource.signOut(),
      failureFactory: Failure.unexpected,
      context: 'AuthRepo.signOut',
    );
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  final dio = ref.watch(dioClientProvider);
  final storage = ref.watch(localStorageServiceProvider);
  return AuthRepositoryImpl(
    remoteDataSource: AuthRemoteDataSourceImpl(
      dio: dio,
      storage: storage,
    ),
  );
}
