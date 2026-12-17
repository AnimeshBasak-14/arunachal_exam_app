class AppConstants {
  AppConstants._();

  // App info
  static const String appName = 'Dawnlit';
  static const String appVersion = '2.1.0';

  /// Public support address, set at build time:
  ///   flutter build appbundle --dart-define=SUPPORT_EMAIL=help@example.org
  /// Contact rows stay hidden while it is empty.
  static const String supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

  // Streak keys (SharedPreferences)
  static const String streakCountKey = 'streak_count';
  static const String streakLastDateKey = 'streak_last_date';
  static const String streakLongestKey = 'streak_longest';
  static const String streakHistoryKey = 'streak_date_history';

  // Notification IDs
  static const int dailyStreakNotifId = 1001;
  static const int wordOfDayNotifId = 1002;
}
