import 'package:cloud_firestore/cloud_firestore.dart';

class FirestorePaths {
  static FirebaseFirestore get instance => FirebaseFirestore.instance;

  // User paths
  static DocumentReference userDoc(String uid) {
    return instance.collection('users').doc(uid);
  }

  static CollectionReference get usersCollection {
    return instance.collection('users');
  }

  // Friend request paths
  static CollectionReference friendRequests(String uid) {
    return userDoc(uid).collection('friendRequests');
  }

  static CollectionReference sentRequests(String uid) {
    return userDoc(uid).collection('sentRequests');
  }

  // Chat paths
  static CollectionReference get chatsCollection {
    return instance.collection('chats');
  }

  static DocumentReference chatDoc(String chatId) {
    return chatsCollection.doc(chatId);
  }

  static CollectionReference chatMessages(String chatId) {
    return chatDoc(chatId).collection('messages');
  }

  // Availability paths
  static CollectionReference get availabilityCollection {
    return instance.collection('availability');
  }

  static DocumentReference availabilityDoc(String uid) {
    return availabilityCollection.doc(uid);
  }

  static CollectionReference userNotifications(String uid) {
    return userDoc(uid).collection('notifications');
  }
}
