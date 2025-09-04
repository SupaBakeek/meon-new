class FirestorePaths {
  // Users
  static String user(String userId) => 'users/$userId';
  static String userFriends(String userId) => 'users/$userId/friends';
  
  // Presence
  static String presence(String userId) => 'presence/$userId';
  static String statusChanges(String userId) => 'status_changes/$userId';
  
  // Morse
  static String morseSignals(String userId) => 'users/$userId/morse_signals';
}