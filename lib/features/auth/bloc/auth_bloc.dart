import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/repositories/auth_repository.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════════════════════

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {}

class SignOutRequested extends AuthEvent {}

// ── Sign In Events ──────────────────────────────────────────────────────────

class SignInRequested extends AuthEvent {
  final String email;
  final String password;
  const SignInRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

// ── Registration Events ─────────────────────────────────────────────────────

/// Step 1: User submits email for OTP
class RegisterEmailSubmitted extends AuthEvent {
  final String email;
  const RegisterEmailSubmitted({required this.email});

  @override
  List<Object?> get props => [email];
}

/// Step 2: User submits OTP
class RegisterOtpSubmitted extends AuthEvent {
  final String otp;
  const RegisterOtpSubmitted({required this.otp});

  @override
  List<Object?> get props => [otp];
}

/// Step 3: User submits password + confirm
class RegisterPasswordSubmitted extends AuthEvent {
  final String password;
  final String confirmPassword;
  const RegisterPasswordSubmitted({
    required this.password,
    required this.confirmPassword,
  });

  @override
  List<Object?> get props => [password, confirmPassword];
}

/// Resend OTP
class RegisterOtpResendRequested extends AuthEvent {}

// ═══════════════════════════════════════════════════════════════════════════════
// STATES
// ═══════════════════════════════════════════════════════════════════════════════

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class Authenticated extends AuthState {
  final User user;
  const Authenticated(this.user);

  @override
  List<Object?> get props => [user.uid];
}

class Unauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

// ── Registration States ─────────────────────────────────────────────────────

/// Waiting for user to enter email
class RegisterAwaitingEmail extends AuthState {}

/// OTP was sent, waiting for user to enter it
class RegisterOtpSent extends AuthState {
  final String email;
  /// Only populated in development (Cloud Function returns devOtp).
  /// Will be null when real email sending is configured.
  final String? devOtp;
  const RegisterOtpSent({required this.email, this.devOtp});

  @override
  List<Object?> get props => [email, devOtp];
}

/// OTP verified, waiting for user to set password
class RegisterOtpVerified extends AuthState {
  final String email;
  const RegisterOtpVerified({required this.email});

  @override
  List<Object?> get props => [email];
}

// ═══════════════════════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════════════════════

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  // Temporarily holds the email during the registration flow
  String? _pendingEmail;

  AuthBloc({required this.authRepository}) : super(AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<SignInRequested>(_onSignInRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<RegisterEmailSubmitted>(_onRegisterEmailSubmitted);
    on<RegisterOtpSubmitted>(_onRegisterOtpSubmitted);
    on<RegisterOtpResendRequested>(_onRegisterOtpResendRequested);
    on<RegisterPasswordSubmitted>(_onRegisterPasswordSubmitted);

    add(AuthCheckRequested());
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Check if Firebase already has a persisted session from a previous login.
    // Firebase Auth automatically persists the session on device — no need to
    // sign in again every time the app opens.
    final currentUser = authRepository.currentUser;
    if (currentUser != null) {
      // User was previously logged in — restore session
      emit(Authenticated(currentUser));
    } else {
      // No session — show sign in / register screen
      emit(Unauthenticated());
    }
  }

  // ── Sign In ─────────────────────────────────────────────────────────────────

  Future<void> _onSignInRequested(
    SignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.signIn(
        email: event.email,
        password: event.password,
      );
      emit(Authenticated(user));
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      emit(AuthError(msg));
      emit(Unauthenticated());
    }
  }

  // ── Registration: Step 1 — Email ─────────────────────────────────────────────

  Future<void> _onRegisterEmailSubmitted(
    RegisterEmailSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final devOtp = await authRepository.sendOtpForRegistration(event.email);
      _pendingEmail = event.email.trim();
      emit(RegisterOtpSent(email: _pendingEmail!, devOtp: devOtp));
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      emit(AuthError(msg));
      emit(RegisterAwaitingEmail());
    }
  }

  // ── Registration: Resend OTP ─────────────────────────────────────────────────

  Future<void> _onRegisterOtpResendRequested(
    RegisterOtpResendRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_pendingEmail == null) {
      emit(AuthError('Session expired. Please start again.'));
      emit(RegisterAwaitingEmail());
      return;
    }
    emit(AuthLoading());
    try {
      final devOtp = await authRepository.sendOtpForRegistration(_pendingEmail!);
      emit(RegisterOtpSent(email: _pendingEmail!, devOtp: devOtp));
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      emit(AuthError(msg));
      emit(RegisterOtpSent(email: _pendingEmail!));
    }
  }

  // ── Registration: Step 2 — OTP ───────────────────────────────────────────────

  Future<void> _onRegisterOtpSubmitted(
    RegisterOtpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (_pendingEmail == null) {
      emit(AuthError('Session expired. Please start again.'));
      emit(RegisterAwaitingEmail());
      return;
    }
    emit(AuthLoading());
    try {
      await authRepository.verifyOtp(
        email: _pendingEmail!,
        otp: event.otp,
      );
      emit(RegisterOtpVerified(email: _pendingEmail!));
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      emit(AuthError(msg));
      emit(RegisterOtpSent(email: _pendingEmail!));
    }
  }

  // ── Registration: Step 3 — Password ─────────────────────────────────────────

  Future<void> _onRegisterPasswordSubmitted(
    RegisterPasswordSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (_pendingEmail == null) {
      emit(AuthError('Session expired. Please start again.'));
      emit(RegisterAwaitingEmail());
      return;
    }

    if (event.password != event.confirmPassword) {
      emit(AuthError('Passwords do not match.'));
      emit(RegisterOtpVerified(email: _pendingEmail!));
      return;
    }

    emit(AuthLoading());
    try {
      final user = await authRepository.completeRegistration(
        email: _pendingEmail!,
        password: event.password,
      );
      _pendingEmail = null;
      emit(Authenticated(user));
    } catch (e) {
      final msg = e.toString().replaceAll('Exception: ', '');
      emit(AuthError(msg));
      emit(RegisterOtpVerified(email: _pendingEmail!));
    }
  }

  // ── Sign Out ────────────────────────────────────────────────────────────────

  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await authRepository.signOut();
    _pendingEmail = null;
    emit(Unauthenticated());
  }
}
