/// App-wide constants for names, paths, cache keys, and values.
abstract class AppConstants {
  static const String appName = 'LungSense';
  
  // Backend API Configuration (overrideable at build time via --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://3.108.54.191',
  );
  static const String apiHost = '3.108.54.191';
  
  // Hive Box Names
  static const String userPreferencesBox = 'user_preferences_box';
  static const String wellnessScoreBox = 'wellness_score_box';
  static const String checkInBox = 'check_in_box';
  static const String recordingsBox = 'recordings_box';

  // Hive Keys
  static const String keyFirstTimeUser = 'is_first_time_user';
  static const String keyAuthToken = 'auth_token';
  static const String keyUserProfile = 'user_profile';
  static const String keyOnboardingDraft = 'onboarding_draft';
  
  // Timeout settings
  static const Duration apiTimeout = Duration(seconds: 30);
}
