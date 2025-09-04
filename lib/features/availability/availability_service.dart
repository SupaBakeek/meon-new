import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AvailabilityService with ChangeNotifier {
  bool _isMeOn = false;
  bool get isMeOn => _isMeOn;
  
  String? _morseReceiverId;
  String? get morseReceiverId => _morseReceiverId;

  // Load saved state when app starts
  Future<void> loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    _isMeOn = prefs.getBool('isMeOn') ?? false;
    _morseReceiverId = prefs.getString('morseReceiverId');
    notifyListeners();
  }

  // Toggle MEON/MEOFF status
  Future<void> toggleStatus(String userId) async {
    _isMeOn = !_isMeOn;
    
    // Save to local storage
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isMeOn', _isMeOn);
    
    // Update Firestore
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({
          'isOnline': _isMeOn,
          'lastSeen': FieldValue.serverTimestamp(),
        });
    
    notifyListeners();
  }

  // Set Morse receiver
  Future<void> setMorseReceiver(String friendId) async {
    _morseReceiverId = friendId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('morseReceiverId', friendId);
    notifyListeners();
  }

  // Clear Morse receiver
  Future<void> clearMorseReceiver() async {
    _morseReceiverId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('morseReceiverId');
    notifyListeners();
  }
}