import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/confirm_reset_password_usecase.dart';
import '../../domain/usecases/google_sign_in_usecase.dart';
import '../../domain/usecases/observe_user_usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../dashboard/presentation/bloc/wellness_bloc.dart';
import '../../../dashboard/presentation/bloc/wellness_event.dart';
import '../../../history/presentation/bloc/history_bloc.dart';
import '../../../history/presentation/bloc/history_event.dart';
import '../../../doctor_links/presentation/bloc/doctor_links_bloc.dart';
import '../../../doctor_links/presentation/bloc/doctor_links_event.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Business Logic Component managing user session state transitions.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  final ConfirmResetPasswordUseCase _confirmResetPasswordUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final GoogleSignInUseCase _googleSignInUseCase;
  final ObserveUserUseCase _observeUserUseCase;

  StreamSubscription<UserEntity?>? _userSubscription;

  AuthBloc({
    required LoginUseCase loginUseCase,
    required RegisterUseCase registerUseCase,
    required ResetPasswordUseCase resetPasswordUseCase,
    required ForgotPasswordUseCase forgotPasswordUseCase,
    required ConfirmResetPasswordUseCase confirmResetPasswordUseCase,
    required LogoutUseCase logoutUseCase,
    required GetCurrentUserUseCase getCurrentUserUseCase,
    required GoogleSignInUseCase googleSignInUseCase,
    required ObserveUserUseCase observeUserUseCase,
  })  : _loginUseCase = loginUseCase,
        _registerUseCase = registerUseCase,
        _resetPasswordUseCase = resetPasswordUseCase,
        _forgotPasswordUseCase = forgotPasswordUseCase,
        _confirmResetPasswordUseCase = confirmResetPasswordUseCase,
        _logoutUseCase = logoutUseCase,
        _getCurrentUserUseCase = getCurrentUserUseCase,
        _googleSignInUseCase = googleSignInUseCase,
        _observeUserUseCase = observeUserUseCase,
        super(const AuthInitial()) {
    on<AuthLoginEvent>(_onLogin);
    on<AuthRegisterEvent>(_onRegister);
    on<AuthResetPasswordEvent>(_onResetPassword);
    on<AuthForgotPasswordEvent>(_onForgotPassword);
    on<AuthResetPasswordWithOtpEvent>(_onResetPasswordWithOtp);
    on<AuthLogoutEvent>(_onLogout);
    on<AuthCheckStatusEvent>(_onCheckStatus);
    on<AuthGoogleSignInEvent>(_onGoogleSignIn);
    on<AuthUserChangedEvent>(_onUserChanged);

    // Reactively listen to user authentication changes
    _userSubscription = _observeUserUseCase().listen((user) {
      add(AuthUserChangedEvent(user));
    });
  }

  Future<void> _onLogin(AuthLoginEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _loginUseCase(LoginParams(
      email: event.email,
      password: event.password,
    ));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) {
        if (sl.isRegistered<DoctorLinksBloc>()) {
          sl<DoctorLinksBloc>().add(const DoctorLinksLoadPendingCountsEvent());
        }
        emit(AuthAuthenticated(user));
      },
    );
  }

  Future<void> _onRegister(AuthRegisterEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _registerUseCase(RegisterParams(
      email: event.email,
      password: event.password,
      name: event.name,
    ));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) {
        if (sl.isRegistered<DoctorLinksBloc>()) {
          sl<DoctorLinksBloc>().add(const DoctorLinksLoadPendingCountsEvent());
        }
        emit(AuthAuthenticated(user));
      },
    );
  }

  Future<void> _onResetPassword(AuthResetPasswordEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _resetPasswordUseCase(ResetPasswordParams(email: event.email));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(AuthPasswordResetSent(event.email)),
    );
  }

  Future<void> _onForgotPassword(AuthForgotPasswordEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _forgotPasswordUseCase(ForgotPasswordParams(email: event.email));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(AuthPasswordResetSent(event.email)),
    );
  }

  Future<void> _onResetPasswordWithOtp(AuthResetPasswordWithOtpEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _confirmResetPasswordUseCase(ConfirmResetPasswordParams(
      email: event.email,
      otpCode: event.otpCode,
      newPassword: event.newPassword,
    ));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(const AuthPasswordResetSuccess()),
    );
  }

  Future<void> _onLogout(AuthLogoutEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    // Clear all account-specific cached data and in-memory state
    if (sl.isRegistered<WellnessBloc>()) {
      sl<WellnessBloc>().add(const WellnessClearDataEvent());
    }
    if (sl.isRegistered<HistoryBloc>()) {
      sl<HistoryBloc>().add(const HistoryClearEvent());
    }
    if (sl.isRegistered<DoctorLinksBloc>()) {
      sl<DoctorLinksBloc>().add(const DoctorLinksClearEvent());
    }
    if (sl.isRegistered<NotificationService>()) {
      await sl<NotificationService>().cancelAll();
    }
    final result = await _logoutUseCase(const NoParams());
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(const AuthUnauthenticated()),
    );
  }

  Future<void> _onCheckStatus(AuthCheckStatusEvent event, Emitter<AuthState> emit) async {
    final result = await _getCurrentUserUseCase(const NoParams());
    result.fold(
      (_) => emit(const AuthUnauthenticated()),
      (user) {
        if (user != null) {
          emit(AuthAuthenticated(user));
        } else {
          emit(const AuthUnauthenticated());
        }
      },
    );
  }

  Future<void> _onGoogleSignIn(AuthGoogleSignInEvent event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _googleSignInUseCase(const NoParams());
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => null,
    );
  }

  void _onUserChanged(AuthUserChangedEvent event, Emitter<AuthState> emit) {
    if (event.user != null) {
      if (sl.isRegistered<DoctorLinksBloc>()) {
        sl<DoctorLinksBloc>().add(const DoctorLinksLoadPendingCountsEvent());
      }
      emit(AuthAuthenticated(event.user!));
    } else {
      // Clear account-specific cache on unauthenticated session
      if (sl.isRegistered<WellnessBloc>()) {
        sl<WellnessBloc>().add(const WellnessClearDataEvent());
      }
      if (sl.isRegistered<HistoryBloc>()) {
        sl<HistoryBloc>().add(const HistoryClearEvent());
      }
      if (sl.isRegistered<DoctorLinksBloc>()) {
        sl<DoctorLinksBloc>().add(const DoctorLinksClearEvent());
      }
      if (sl.isRegistered<NotificationService>()) {
        unawaited(sl<NotificationService>().cancelAll());
      }
      emit(const AuthUnauthenticated());
    }
  }

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}
