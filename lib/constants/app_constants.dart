class AppConstants {
  // App
  static const String appName = 'Meon';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String friendsCollection = 'friends';

  // Storage Keys
  static const String isMeOnKey = 'isMeOn';
  static const String morseReceiverIdKey = 'morseReceiverId';
  static const String themeModeKey = 'themeMode';

  // Morse Code Settings
  static const Duration morseDotThreshold = Duration(milliseconds: 1000);
  static const Duration morseDashThreshold = Duration(milliseconds: 3000);
  static const Duration morseResetDelay = Duration(seconds: 3);

  static const String login = '/login';
  static const String home = '/home';
  static const String friends = '/friends';
  static const String availability = '/availability';
  static const String mecode = '/mecode';
}
