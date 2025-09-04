import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AvailabilityRepository {
  final FirebaseFirestore _firestore;

  AvailabilityRepository(this._firestore);

  // Firestore operations
  Future<void> updateUserStatus(String userId, bool isOnline) async {
    await _firestore.collection('users').doc(userId).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  // Local storage operations
  Future<void> saveLocalStatus(bool isMeOn) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isMeOn', isMeOn);
  }

  Future<bool> loadLocalStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isMeOn') ?? false;
  }
}