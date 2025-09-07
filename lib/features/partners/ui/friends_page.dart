import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../logic/friends_service.dart';
import '../../../constants/firestore_paths.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> with TickerProviderStateMixin {
  late TabController _tabController;
  final FriendService _service = FriendService();
  final User currentUser = FirebaseAuth.instance.currentUser!;
  final TextEditingController _searchController = TextEditingController();
  String _currentSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Friends"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_add), text: "Add Friends"),
            Tab(icon: Icon(Icons.notifications), text: "Requests"),
            Tab(icon: Icon(Icons.people), text: "Friends"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAddFriendsTab(),
          _buildRequestsTab(),
          _buildFriendsTab(),
        ],
      ),
    );
  }

  Widget _buildAddFriendsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Find Friends",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildUserSearch(),
          const SizedBox(height: 24),
          const Text(
            "Sent Requests",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildSentRequestsList()),
        ],
      ),
    );
  }

  Widget _buildUserSearch() {
  return Column(
    children: [
      TextField(
        controller: _searchController,
        decoration: InputDecoration(
          labelText: "Search by username, name, or email",
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          suffixIcon: _currentSearchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _currentSearchQuery = '';
                    _service.clearSearchResults();
                    setState(() {});
                  },
                )
              : null,
        ),
        onChanged: (query) {
          _currentSearchQuery = query.trim();
          if (_currentSearchQuery.length >= 2) {
            _searchUsers(_currentSearchQuery);
          } else if (_currentSearchQuery.isEmpty) {
            _service.clearSearchResults();
          }
        },
        onSubmitted: (query) => _searchUsers(query.trim()),
      ),
      const SizedBox(height: 16),
      _buildSearchResults(),
    ],
  );
}

  Widget _buildSearchResults() {
  return StreamBuilder<QuerySnapshot?>(
    stream: _service.searchResultsStream,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting &&
          _currentSearchQuery.isNotEmpty) {
        return const Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(child: CircularProgressIndicator()),
        );
      }

      if (snapshot.hasError) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Search error: ${snapshot.error}'),
        );
      }

      if (!snapshot.hasData || snapshot.data == null) {
        if (_currentSearchQuery.isNotEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text("No users found. Try a different search term."),
          );
        }
        return const SizedBox.shrink();
      }

      if (snapshot.data!.docs.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text("No users found. Try a different search term."),
        );
      }

      return Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            
            return _UserListItem(
              uid: doc.id,
              userData: data,
              currentUserUid: currentUser.uid,
              onAddFriend: () => _sendFriendRequest(
                doc.id,
                data['displayName'] ?? 'User',
              ),
            );
          },
        ),
      );
    },
  );
}

  Widget _buildSentRequestsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _service.getSentRequests(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No pending requests"));
        }

        final requests = snapshot.data!.docs;
        return ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final data = requests[index].data() as Map<String, dynamic>;
            return ListTile(
              leading: CircleAvatar(
                child: Text((data['displayName'] ?? 'U')[0].toUpperCase()),
              ),
              title: Text(data['displayName'] ?? 'Unknown'),
              subtitle: Text("Sent ${_formatTimestamp(data['timestamp'])}"),
              trailing: TextButton(
                onPressed: () => _cancelFriendRequest(data['toUid']),
                child: const Text("Cancel"),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirestorePaths.userDoc(currentUser.uid)
          .collection("friendRequests")
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No friend requests"));
        }

        final requests = snapshot.data!.docs;
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final doc = requests[index];
            final data = doc.data() as Map<String, dynamic>;
            
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text((data['displayName'] ?? 'U')[0].toUpperCase()),
                ),
                title: Text(data['displayName'] ?? 'Unknown'),
                subtitle: Text("Received ${_formatTimestamp(data['timestamp'])}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () => _acceptFriendRequest(data['fromUid']),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () => _rejectFriendRequest(data['fromUid']),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFriendsTab() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirestorePaths.userDoc(currentUser.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData) {
          return const Center(child: Text("Error loading friends"));
        }
        
        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        final friendUids = List<String>.from(userData?['friends'] ?? []);
        
        if (friendUids.isEmpty) {
          return const Center(child: Text("No friends yet"));
        }

        return FutureBuilder<List<DocumentSnapshot>>(
          future: _service.getFriendsData(friendUids),
          builder: (context, friendsSnapshot) {
            if (friendsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (!friendsSnapshot.hasData || friendsSnapshot.data!.isEmpty) {
              return const Center(child: Text("Error loading friends data"));
            }
            
            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: friendsSnapshot.data!.length,
              itemBuilder: (context, index) {
                final friendDoc = friendsSnapshot.data![index];
                final friendData = friendDoc.data() as Map<String, dynamic>?;
                
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (friendData?['displayName'] ?? 'U')[0].toUpperCase(),
                      ),
                    ),
                    title: Text(friendData?['displayName'] ?? 'Unknown'),
                    subtitle: Text(friendData?['email'] ?? ''),
                    trailing: IconButton(
                      icon: const Icon(Icons.person_remove, color: Colors.red),
                      onPressed: () => _showRemoveFriendDialog(friendDoc.id, friendData?['displayName']),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _searchUsers(String query) async {
    if (query.trim().isEmpty) return;
    try {
      await _service.searchUsers(query);
    } catch (e) {
      _showSnackBar("Search error: $e");
    }
  }

  void _sendFriendRequest(String toUid, String displayName) async {
    try {
      await _service.sendFriendRequest(
        currentUser.uid,
        toUid,
        currentUser.displayName ?? "User",
      );
      _showSnackBar("Friend request sent to $displayName!");
    } catch (e) {
      _showSnackBar("Error sending request: ${e.toString()}");
    }
  }

  void _cancelFriendRequest(String toUid) async {
    try {
      await _service.cancelFriendRequest(currentUser.uid, toUid);
      _showSnackBar("Request cancelled");
    } catch (e) {
      _showSnackBar("Error cancelling request: ${e.toString()}");
    }
  }

  void _acceptFriendRequest(String fromUid) async {
    try {
      await _service.acceptFriendRequest(currentUser.uid, fromUid);
      _showSnackBar("Friend request accepted!");
    } catch (e) {
      _showSnackBar("Error accepting request: ${e.toString()}");
    }
  }

  void _rejectFriendRequest(String fromUid) async {
    try {
      await _service.rejectFriendRequest(currentUser.uid, fromUid);
      _showSnackBar("Friend request rejected");
    } catch (e) {
      _showSnackBar("Error rejecting request: ${e.toString()}");
    }
  }

  void _showRemoveFriendDialog(String friendUid, String? friendName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Friend"),
        content: Text("Are you sure you want to remove $friendName from your friends?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeFriend(friendUid);
            },
            child: const Text("Remove", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _removeFriend(String friendUid) async {
    try {
      await _service.removeFriend(currentUser.uid, friendUid);
      _showSnackBar("Friend removed");
    } catch (e) {
      _showSnackBar("Error removing friend: ${e.toString()}");
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return "";
    if (timestamp is Timestamp) {
      final now = DateTime.now();
      final date = timestamp.toDate();
      final difference = now.difference(date);
      
      if (difference.inDays > 0) {
        return "${difference.inDays}d ago";
      } else if (difference.inHours > 0) {
        return "${difference.inHours}h ago";
      } else if (difference.inMinutes > 0) {
        return "${difference.inMinutes}m ago";
      } else {
        return "Just now";
      }
    }
    return "";
  }
}

class _UserListItem extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> userData;
  final String currentUserUid;
  final VoidCallback onAddFriend;

  const _UserListItem({
    required this.uid,
    required this.userData,
    required this.currentUserUid,
    required this.onAddFriend,
  });

  @override
  Widget build(BuildContext context) {
    if (uid == currentUserUid) {
      return ListTile(
        leading: CircleAvatar(
          child: Text(
            (userData['displayName'] ?? userData['email'] ?? 'U')[0].toUpperCase(),
          ),
        ),
        title: Text(userData['displayName'] ?? 'Unknown'),
        subtitle: Text(userData['email'] ?? ''),
        trailing: const Text("You", style: TextStyle(color: Colors.grey)),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirestorePaths.userDoc(currentUserUid).snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) {
          return const ListTile(
            leading: CircleAvatar(),
            title: Text("Loading..."),
            trailing: SizedBox(width: 24, height: 24, child: CircularProgressIndicator()),
          );
        }

        final currentUserData = userSnapshot.data!.data() as Map<String, dynamic>?;
        final friends = List<String>.from(currentUserData?['friends'] ?? []);
        
        // Check if already friends
        if (friends.contains(uid)) {
          return ListTile(
            leading: CircleAvatar(
              child: Text(
                (userData['displayName'] ?? userData['email'] ?? 'U')[0].toUpperCase(),
              ),
            ),
            title: Text(userData['displayName'] ?? 'Unknown'),
            subtitle: Text(userData['email'] ?? ''),
            trailing: const Text("Friends", style: TextStyle(color: Colors.green)),
          );
        }

        // Check if request already sent
        return StreamBuilder<DocumentSnapshot>(
          stream: FirestorePaths.userDoc(uid)
              .collection("friendRequests")
              .doc(currentUserUid)
              .snapshots(),
          builder: (context, requestSnapshot) {
            final requestExists = requestSnapshot.hasData && requestSnapshot.data!.exists;
            
            return ListTile(
              leading: CircleAvatar(
                child: Text(
                  (userData['displayName'] ?? userData['email'] ?? 'U')[0].toUpperCase(),
                ),
              ),
              title: Text(userData['displayName'] ?? 'Unknown'),
              subtitle: Text(userData['email'] ?? ''),
              trailing: requestExists
                  ? const Text("Sent", style: TextStyle(color: Colors.orange))
                  : ElevatedButton(
                      onPressed: onAddFriend,
                      child: const Text("Add"),
                    ),
            );
          },
        );
      },
    );
  }
}