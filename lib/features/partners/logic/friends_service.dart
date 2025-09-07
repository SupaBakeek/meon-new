// lib/features/partners/logic/friends_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';
import '../../../constants/firestore_paths.dart';

class FriendService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  final BehaviorSubject<QuerySnapshot?> _searchResults = BehaviorSubject<QuerySnapshot?>();
  Stream<QuerySnapshot?> get searchResultsStream => _searchResults.stream;

  void clearSearchResults() {
    _searchResults.add(null);
  }

  Future<void> sendFriendRequest(String fromUid, String toUid, String fromName) async {
    if (fromUid == toUid) {
      throw Exception("You cannot send a friend request to yourself");
    }

    final toUserExists = await userExists(toUid);
    if (!toUserExists) {
      throw Exception("User not found");
    }

    final areAlreadyFriends = await checkIfFriends(fromUid, toUid);
    if (areAlreadyFriends) {
      throw Exception("You are already friends");
    }

    final requestExists = await checkIfRequestExists(fromUid, toUid);
    if (requestExists) {
      throw Exception("Friend request already sent");
    }

    final batch = _db.batch();
    
    // Add to recipient's incoming requests
    final toUserRequestDoc = FirestorePaths.userDoc(toUid)
        .collection("friendRequests")
        .doc(fromUid);
    
    batch.set(toUserRequestDoc, {
      'fromUid': fromUid,
      'displayName': fromName,
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Add to sender's outgoing requests
    final fromUserRequestDoc = FirestorePaths.userDoc(fromUid)
        .collection("sentRequests")
        .doc(toUid);
    
    final toUserDoc = await FirestorePaths.userDoc(toUid).get();
    final toUserData = toUserDoc.data() as Map<String, dynamic>?;
    
    batch.set(fromUserRequestDoc, {
      'toUid': toUid,
      'displayName': toUserData?['displayName'] ?? 'Unknown',
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> acceptFriendRequest(String currentUid, String fromUid) async {
    final batch = _db.batch();
    
    final currentUserDoc = FirestorePaths.userDoc(currentUid);
    final fromUserDoc = FirestorePaths.userDoc(fromUid);
    
    // Add each other to friends array
    batch.update(currentUserDoc, {
      'friends': FieldValue.arrayUnion([fromUid])
    });
    
    batch.update(fromUserDoc, {
      'friends': FieldValue.arrayUnion([currentUid])
    });
    
    // Remove the incoming request
    final incomingRequestDoc = currentUserDoc.collection("friendRequests").doc(fromUid);
    batch.delete(incomingRequestDoc);
    
    // Remove the outgoing request from sender
    final outgoingRequestDoc = fromUserDoc.collection("sentRequests").doc(currentUid);
    batch.delete(outgoingRequestDoc);
    
    await batch.commit();
  }

  Future<void> rejectFriendRequest(String currentUid, String fromUid) async {
    final batch = _db.batch();
    
    // Remove the incoming request
    final incomingRequestDoc = FirestorePaths.userDoc(currentUid)
        .collection("friendRequests")
        .doc(fromUid);
    batch.delete(incomingRequestDoc);
    
    // Remove the outgoing request from sender
    final outgoingRequestDoc = FirestorePaths.userDoc(fromUid)
        .collection("sentRequests")
        .doc(currentUid);
    batch.delete(outgoingRequestDoc);
    
    await batch.commit();
  }

  Future<void> cancelFriendRequest(String fromUid, String toUid) async {
    final batch = _db.batch();
    
    // Remove from recipient's incoming requests
    final incomingRequestDoc = FirestorePaths.userDoc(toUid)
        .collection("friendRequests")
        .doc(fromUid);
    batch.delete(incomingRequestDoc);
    
    // Remove from sender's outgoing requests
    final outgoingRequestDoc = FirestorePaths.userDoc(fromUid)
        .collection("sentRequests")
        .doc(toUid);
    batch.delete(outgoingRequestDoc);
    
    await batch.commit();
  }

  Future<void> removeFriend(String currentUid, String friendUid) async {
    final batch = _db.batch();
    
    final currentUserDoc = FirestorePaths.userDoc(currentUid);
    final friendUserDoc = FirestorePaths.userDoc(friendUid);
    
    batch.update(currentUserDoc, {
      'friends': FieldValue.arrayRemove([friendUid])
    });
    
    batch.update(friendUserDoc, {
      'friends': FieldValue.arrayRemove([currentUid])
    });
    
    await batch.commit();
  }

  Future<void> searchUsers(String query) async {
    try {
      final normalizedQuery = query.toLowerCase().trim();
      
      if (normalizedQuery.isEmpty) {
        _searchResults.add(null);
        return;
      }

      // Search by display name
      final displayNameQuery = await _db
          .collection('users')
          .where('displayName_lower', isGreaterThanOrEqualTo: normalizedQuery)
          .where('displayName_lower', isLessThan: '${normalizedQuery}z')
          .limit(10)
          .get();
      
      // Search by email
      final emailQuery = await _db
          .collection('users')
          .where('email_lower', isGreaterThanOrEqualTo: normalizedQuery)
          .where('email_lower', isLessThan: '${normalizedQuery}z')
          .limit(10)
          .get();
      
      // Combine and remove duplicates
      final allDocs = <String, QueryDocumentSnapshot>{};
      
      for (final doc in displayNameQuery.docs) {
        allDocs[doc.id] = doc;
      }
      
      for (final doc in emailQuery.docs) {
        allDocs[doc.id] = doc;
      }
      
      final combinedDocs = allDocs.values.toList();
      final mockSnapshot = _MockQuerySnapshot(combinedDocs);
      _searchResults.add(mockSnapshot);
    } catch (e) {
      _searchResults.addError(e);
    }
  }

  // Get sent friend requests
  Stream<QuerySnapshot> getSentRequests(String uid) {
    return FirestorePaths.userDoc(uid)
        .collection("sentRequests")
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get friends data
  Future<List<DocumentSnapshot>> getFriendsData(List<String> friendUids) async {
    if (friendUids.isEmpty) return [];
    
    final List<DocumentSnapshot> friendsData = [];
    
    // Firestore 'in' queries are limited to 10 items, so we batch them
    for (int i = 0; i < friendUids.length; i += 10) {
      final batch = friendUids.skip(i).take(10).toList();
      final querySnapshot = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      
      friendsData.addAll(querySnapshot.docs);
    }
    
    return friendsData;
  }

  // Get incoming friend requests count for badge indicator
  Stream<int> getIncomingRequestsCount(String uid) {
    return FirestorePaths.userDoc(uid)
        .collection("friendRequests")
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Check if a user has a pending friend request from another user
  Future<bool> hasPendingRequest(String fromUid, String toUid) async {
    try {
      final doc = await FirestorePaths.userDoc(toUid)
          .collection("friendRequests")
          .doc(fromUid)
          .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Get mutual friends count between two users
  Future<int> getMutualFriendsCount(String uid1, String uid2) async {
    try {
      final user1Doc = await FirestorePaths.userDoc(uid1).get();
      final user2Doc = await FirestorePaths.userDoc(uid2).get();
      
      final user1Data = user1Doc.data() as Map<String, dynamic>?;
      final user2Data = user2Doc.data() as Map<String, dynamic>?;
      
      final friends1 = Set<String>.from(user1Data?['friends'] ?? []);
      final friends2 = Set<String>.from(user2Data?['friends'] ?? []);
      
      return friends1.intersection(friends2).length;
    } catch (e) {
      return 0;
    }
  }

  // Helper methods
  Future<bool> userExists(String uid) async {
    try {
      final doc = await FirestorePaths.userDoc(uid).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  Future<bool> checkIfFriends(String uid1, String uid2) async {
    try {
      final userDoc = await FirestorePaths.userDoc(uid1).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final friends = List<String>.from(userData?['friends'] ?? []);
      return friends.contains(uid2);
    } catch (e) {
      return false;
    }
  }

  Future<bool> checkIfRequestExists(String fromUid, String toUid) async {
    try {
      final requestDoc = await FirestorePaths.userDoc(toUid)
          .collection("friendRequests")
          .doc(fromUid)
          .get();
      return requestDoc.exists;
    } catch (e) {
      return false;
    }
  }

  // Get user data by UID
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await FirestorePaths.userDoc(uid).get();
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  // Get multiple users data by UIDs
  Future<List<Map<String, dynamic>>> getUsersData(List<String> uids) async {
    if (uids.isEmpty) return [];
    
    final List<Map<String, dynamic>> usersData = [];
    
    for (int i = 0; i < uids.length; i += 10) {
      final batch = uids.skip(i).take(10).toList();
      final querySnapshot = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      
      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        usersData.add({...data, 'uid': doc.id});
      }
    }
    
    return usersData;
  }

  void dispose() {
    _searchResults.close();
  }
}

// Simple mock QuerySnapshot for search results
class _MockQuerySnapshot implements QuerySnapshot<Map<String, dynamic>> {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs;
  
  _MockQuerySnapshot(List<QueryDocumentSnapshot> docs) 
      : _docs = docs.cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
  
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => _docs;
  
  @override
  List<DocumentChange<Map<String, dynamic>>> get docChanges => [];
  
  @override
  SnapshotMetadata get metadata => const _MockSnapshotMetadata();
  
  @override
  int get size => _docs.length;
}

class _MockSnapshotMetadata implements SnapshotMetadata {
  const _MockSnapshotMetadata();
  
  @override
  bool get hasPendingWrites => false;
  
  @override
  bool get isFromCache => false;
}