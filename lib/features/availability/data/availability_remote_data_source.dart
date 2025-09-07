import 'package:cloud_firestore/cloud_firestore.dart';

class AvailabilityRemoteDataSource {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  /// Update user's online status in Firestore
  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    await firestore.collection('users').doc(userId).update({'isOnline': isOnline});
  }

  /// Listen to a friend's online status
  Stream<DocumentSnapshot<Map<String, dynamic>>> listenFriendStatus(String friendId) {
    return firestore.collection('users').doc(friendId).snapshots();
  }
}
