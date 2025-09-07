import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../constants/firestore_paths.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  FirebaseFirestore get firestore => _firestore;
  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  String _toEmail(String username) => "$username@meon.app";
  String _extractUsername(String email) => email.split('@').first;

  Future<UserCredential> signIn(String username, String password) async {
    if (username.isEmpty || password.isEmpty) {
      throw Exception("Username and password are required");
    }

    if (!_isValidUsername(username)) {
      throw Exception("Invalid username format");
    }

    final email = _toEmail(username);
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    await _ensureUserDoc(cred.user!, username: username);
    return cred;
  }

  Future<UserCredential> signUp(String username, String password) async {
    if (username.isEmpty || password.isEmpty) {
      throw Exception("Username and password are required");
    }

    if (!_isValidUsername(username)) {
      throw Exception("Username can only contain letters, numbers, and underscores");
    }

    if (password.length < 6) {
      throw Exception("Password must be at least 6 characters long");
    }

    // Check if username already exists
    final usernameExists = await _checkUsernameExists(username);
    if (usernameExists) {
      throw Exception("Username already taken");
    }

    final email = _toEmail(username);
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    await _ensureUserDoc(cred.user!, username: username);
    return cred;
  }

  Future<void> signOut() => _auth.signOut();

  Future<bool> _checkUsernameExists(String username) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('username_lower', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();
      
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  bool _isValidUsername(String username) {
    // Allow letters, numbers, underscores, 3-20 characters
    final regex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
    return regex.hasMatch(username);
  }

  Future<void> _ensureUserDoc(User user, {String? username}) async {
    final doc = FirestorePaths.userDoc(user.uid);
    final snapshot = await doc.get();
    
    final userData = {
      'username': username ?? _extractUsername(user.email!),
      'username_lower': (username ?? _extractUsername(user.email!)).toLowerCase(),
      'email': user.email,
      'email_lower': user.email?.toLowerCase(),
      'displayName': username ?? _extractUsername(user.email!),
      'displayName_lower': (username ?? _extractUsername(user.email!)).toLowerCase(),
      'status': false,
      'lastSeen': FieldValue.serverTimestamp(),
      'fcmToken': null,
      'visible': true,
      'friends': [],
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (!snapshot.exists) {
      await doc.set(userData);
    } else {
      // Update existing document with missing fields
      final existingData = snapshot.data() as Map<String, dynamic>? ?? {};
      final updateData = <String, dynamic>{
        'lastSeen': FieldValue.serverTimestamp(),
      };
      
      // Only update these fields if they don't exist
      if (!existingData.containsKey('username_lower')) {
        updateData['username_lower'] = userData['username_lower'];
      }
      if (!existingData.containsKey('email_lower')) {
        updateData['email_lower'] = userData['email_lower'];
      }
      if (!existingData.containsKey('displayName_lower')) {
        updateData['displayName_lower'] = userData['displayName_lower'];
      }
      
      await doc.update(updateData);
    }

    // Save/update FCM token
    await _updateFcmToken(user.uid);
  }

  Future<void> _updateFcmToken(String uid) async {
    try {
      final token = await _fcm.getToken();
      if (token != null) {
        await FirestorePaths.userDoc(uid).update({'fcmToken': token});
      }
    } catch (e) {
      // Silent fail for FCM token updates
    }
  }

  Future<void> updateFcmTokenForCurrentUser() async {
    final user = currentUser;
    if (user == null) return;
    await _updateFcmToken(user.uid);
  }

  // Get user data by username (for search functionality)
  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('username_lower', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return {...snapshot.docs.first.data(), 'uid': snapshot.docs.first.id};
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Update user profile
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in');
    
    try {
      await FirestorePaths.userDoc(user.uid).update(updates);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Get user data
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await FirestorePaths.userDoc(uid).get();
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  // Check if user exists
  Future<bool> userExists(String uid) async {
    try {
      final doc = await FirestorePaths.userDoc(uid).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }
}