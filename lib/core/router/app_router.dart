import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../di/injection_container.dart';
import '../../features/splash/presentation/bloc/splash_bloc.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/welcome_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/bloc/wellness_bloc.dart';
import '../../features/analytics/presentation/bloc/analytics_bloc.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/bloc/onboarding_bloc.dart';
import '../../features/daily_log/presentation/pages/daily_log_page.dart';
import '../../features/recording/presentation/pages/audio_analysis_page.dart';
import '../../features/recording/presentation/pages/record_page.dart';
import '../../features/recording/presentation/bloc/audio_recording_bloc.dart';
import '../../features/history/presentation/pages/history_detail_page.dart';
import '../../features/history/presentation/bloc/history_bloc.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/change_password_page.dart';
import '../../features/profile/presentation/pages/contact_us_page.dart';
import '../../features/profile/presentation/pages/privacy_policy_page.dart';
import '../../features/profile/presentation/pages/terms_of_use_page.dart';
import '../../features/daily_checkin/presentation/pages/daily_checkin_page.dart';
import '../../features/daily_checkin/presentation/bloc/daily_checkin_bloc.dart';
import '../../features/doctor_links/domain/entities/doctor_link_entities.dart';
import '../../features/doctor_links/presentation/bloc/doctor_links_bloc.dart';
import '../../features/doctor_links/presentation/pages/connect_doctor_page.dart';
import '../../features/doctor_links/presentation/pages/doctor_connection_detail_page.dart';
import '../../features/doctor_links/presentation/pages/doctor_connections_page.dart';
import '../../features/doctor_links/presentation/pages/doctor_request_consent_page.dart';
import '../../features/doctor_links/presentation/pages/doctor_requests_page.dart';
import '../../features/doctor_links/presentation/pages/sharing_history_page.dart';

/// Central routing management using GoRouter.
abstract class AppRouter {
  /// Named route constants.
  static const String splashPath = '/';
  static const String splashName = 'splash';
  static const String welcomePath = '/welcome';
  static const String welcomeName = 'welcome';
  static const String loginPath = '/login';
  static const String loginName = 'login';
  static const String registerPath = '/register';
  static const String registerName = 'register';
  static const String forgotPasswordPath = '/forgot-password';
  static const String forgotPasswordName = 'forgot-password';
  static const String resetPasswordPath = '/reset-password';
  static const String resetPasswordName = 'reset-password';
  static const String emailVerificationPath = '/email-verification';
  static const String emailVerificationName = 'email-verification';
  static const String onboardingPath = '/onboarding';
  static const String onboardingName = 'onboarding';
  static const String dashboardPath = '/dashboard';
  static const String dashboardName = 'dashboard';
  static const String dailyCheckinPath = '/daily-checkin';
  static const String dailyCheckinName = 'daily-checkin';
  static const String dailyLogPath = '/daily-log';
  static const String dailyLogName = 'daily-log';
  static const String audioAnalysisPath = '/audio-analysis';
  static const String audioAnalysisName = 'audio-analysis';
  static const String recordPath = '/record';
  static const String recordName = 'record';
  static const String historyDetailsPath = '/history-details';
  static const String historyDetailsName = 'history-details';
  static const String editProfilePath = '/edit-profile';
  static const String editProfileName = 'edit-profile';
  static const String changePasswordPath = '/change-password';
  static const String changePasswordName = 'change-password';
  static const String contactUsPath = '/contact-us';
  static const String contactUsName = 'contact-us';
  static const String privacyPolicyPath = '/privacy-policy';
  static const String privacyPolicyName = 'privacy-policy';
  static const String termsOfUsePath = '/terms-of-use';
  static const String termsOfUseName = 'terms-of-use';
  static const String doctorConnectionsPath = '/doctor-connections';
  static const String doctorConnectionsName = 'doctor-connections';
  static const String connectDoctorPath = '/doctor-connections/connect';
  static const String connectDoctorName = 'connect-doctor';
  static const String doctorRequestsPath = '/doctor-connections/requests';
  static const String doctorRequestsName = 'doctor-requests';
  static const String doctorRequestConsentPath = '/doctor-connections/requests/review';
  static const String doctorRequestConsentName = 'doctor-request-consent';
  static const String doctorConnectionDetailsPath = '/doctor-connections/details';
  static const String doctorConnectionDetailsName = 'doctor-connection-details';
  static const String sharingHistoryPath = '/doctor-connections/history';
  static const String sharingHistoryName = 'sharing-history';

  /// GoRouter configuration.
  static final GoRouter router = GoRouter(
    initialLocation: splashPath,
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: splashPath,
        name: splashName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<SplashBloc>(),
          child: const SplashPage(),
        ),
      ),
      GoRoute(
        path: welcomePath,
        name: welcomeName,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: loginPath,
        name: loginName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<AuthBloc>(),
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: registerPath,
        name: registerName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<AuthBloc>(),
          child: const RegisterPage(),
        ),
      ),
      GoRoute(
        path: forgotPasswordPath,
        name: forgotPasswordName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<AuthBloc>(),
          child: const ForgotPasswordPage(),
        ),
      ),
      GoRoute(
        path: resetPasswordPath,
        name: resetPasswordName,
        builder: (context, state) {
          final email = state.uri.queryParameters['email'];
          return BlocProvider(
            create: (context) => sl<AuthBloc>(),
            child: ResetPasswordPage(initialEmail: email),
          );
        },
      ),
      GoRoute(
        path: emailVerificationPath,
        name: emailVerificationName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<AuthBloc>(),
          child: const EmailVerificationPage(),
        ),
      ),
      GoRoute(
        path: onboardingPath,
        name: onboardingName,
        builder: (context, state) => BlocProvider(
          create: (context) => sl<OnboardingBloc>(),
          child: const OnboardingPage(),
        ),
      ),
      GoRoute(
        path: dashboardPath,
        name: dashboardName,
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final initialTab = int.tryParse(tabStr ?? '') ?? 0;
          return MultiBlocProvider(
            providers: [
              BlocProvider.value(value: sl<WellnessBloc>()),
              BlocProvider(create: (context) => sl<AuthBloc>()),
              BlocProvider.value(value: sl<AnalyticsBloc>()),
              BlocProvider.value(value: sl<HistoryBloc>()),
            ],
            child: DashboardPage(initialTab: initialTab),
          );
        },
      ),
      GoRoute(
        path: dailyCheckinPath,
        name: dailyCheckinName,
        builder: (context, state) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (context) => sl<DailyCheckinBloc>()),
            BlocProvider(create: (context) => sl<AudioRecordingBloc>()),
            BlocProvider.value(value: sl<WellnessBloc>()),
            BlocProvider.value(value: sl<AnalyticsBloc>()),
          ],
          child: const DailyCheckinPage(),
        ),
      ),
      GoRoute(
        path: dailyLogPath,
        name: dailyLogName,
        builder: (context, state) => BlocProvider.value(
          value: sl<WellnessBloc>(),
          child: const DailyLogPage(),
        ),
      ),
      GoRoute(
        path: audioAnalysisPath,
        name: audioAnalysisName,
        builder: (context, state) => BlocProvider.value(
          value: sl<WellnessBloc>(),
          child: const AudioAnalysisPage(),
        ),
      ),
      GoRoute(
        path: recordPath,
        name: recordName,
        builder: (context, state) {
          final tabParam = state.uri.queryParameters['tab'];
          final typeParam = state.uri.queryParameters['type'];
          int initialTab = 0;
          if (tabParam != null) {
            initialTab = int.tryParse(tabParam) ?? 0;
          } else if (typeParam != null) {
            initialTab = typeParam.toLowerCase() == 'breathing' ? 1 : 0;
          } else if (state.extra is Map) {
            final extra = state.extra as Map;
            if (extra['tab'] != null) {
              initialTab = (extra['tab'] as int?) ?? 0;
            } else if (extra['type'] != null) {
              initialTab = extra['type'] == 'breathing' ? 1 : 0;
            }
          } else if (state.extra is int) {
            initialTab = state.extra as int;
          }

          return MultiBlocProvider(
            providers: [
              BlocProvider(create: (context) => sl<AudioRecordingBloc>()),
              BlocProvider.value(value: sl<WellnessBloc>()),
            ],
            child: RecordPage(initialTab: initialTab),
          );
        },
      ),
      GoRoute(
        path: historyDetailsPath,
        name: historyDetailsName,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map) {
            return HistoryDetailPage(
              logType: extra['logType'] as String? ?? 'checkin',
              itemData: extra['itemData'],
            );
          }
          final logType = state.uri.queryParameters['type'] ?? 'checkin';
          return HistoryDetailPage(
            logType: logType,
            itemData: extra,
          );
        },
      ),
      GoRoute(
        path: editProfilePath,
        name: editProfileName,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: changePasswordPath,
        name: changePasswordName,
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: contactUsPath,
        name: contactUsName,
        builder: (context, state) => const ContactUsPage(),
      ),
      GoRoute(
        path: privacyPolicyPath,
        name: privacyPolicyName,
        builder: (context, state) => const PrivacyPolicyPage(),
      ),
      GoRoute(
        path: termsOfUsePath,
        name: termsOfUseName,
        builder: (context, state) => const TermsOfUsePage(),
      ),
      GoRoute(
        path: doctorConnectionsPath,
        name: doctorConnectionsName,
        builder: (context, state) => BlocProvider.value(
          value: sl<DoctorLinksBloc>(),
          child: const DoctorConnectionsPage(),
        ),
      ),
      GoRoute(
        path: connectDoctorPath,
        name: connectDoctorName,
        builder: (context, state) => BlocProvider.value(
          value: sl<DoctorLinksBloc>(),
          child: ConnectDoctorPage(
            initialDoctorEmail: state.extra as String?,
          ),
        ),
      ),
      GoRoute(
        path: doctorRequestsPath,
        name: doctorRequestsName,
        builder: (context, state) => BlocProvider.value(
          value: sl<DoctorLinksBloc>(),
          child: DoctorRequestsPage(
            initialTab: (state.extra as int?) ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: doctorRequestConsentPath,
        name: doctorRequestConsentName,
        builder: (context, state) {
          final request = state.extra as DoctorRequestEntity;
          return BlocProvider.value(
            value: sl<DoctorLinksBloc>(),
            child: DoctorRequestConsentPage(request: request),
          );
        },
      ),
      GoRoute(
        path: doctorConnectionDetailsPath,
        name: doctorConnectionDetailsName,
        builder: (context, state) {
          final connection = state.extra as DoctorConnectionEntity;
          return BlocProvider.value(
            value: sl<DoctorLinksBloc>(),
            child: DoctorConnectionDetailPage(connection: connection),
          );
        },
      ),
      GoRoute(
        path: sharingHistoryPath,
        name: sharingHistoryName,
        builder: (context, state) => BlocProvider.value(
          value: sl<DoctorLinksBloc>(),
          child: const SharingHistoryPage(),
        ),
      ),
    ],
  );
}
