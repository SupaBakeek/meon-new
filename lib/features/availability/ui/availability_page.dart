import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../constants/firestore_paths.dart';

class AvailabilityPage extends StatefulWidget {
  final String currentUserId;
  final List<String> friendIds;

  const AvailabilityPage({
    super.key,
    required this.currentUserId,
    required this.friendIds,
  });

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _isAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    try {
      final doc = await FirestorePaths.availabilityDoc(widget.currentUserId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        setState(() {
          _isAvailable = data?['available'] ?? false;
        });
      }
    } catch (e) {
      // Log error instead of print
      debugPrint('Error loading availability: $e');
    }
  }

  Future<void> _toggleAvailability(bool available) async {
    try {
      await FirestorePaths.availabilityDoc(widget.currentUserId).set({
        'available': available,
        'lastUpdated': FieldValue.serverTimestamp(),
        'userId': widget.currentUserId,
      }, SetOptions(merge: true));

      setState(() {
        _isAvailable = available;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(available ? 'You are now available!' : 'You are now unavailable')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating availability: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Availability'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Current user availability
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Your Availability',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: Text(_isAvailable ? 'Available' : 'Unavailable'),
                      value: _isAvailable,
                      onChanged: _toggleAvailability,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Friends availability
            const Text(
              'Friends Availability',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _buildFriendsAvailability(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendsAvailability() {
    if (widget.friendIds.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No friends yet'),
            SizedBox(height: 8),
            Text('Add friends to see their availability', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirestorePaths.availabilityCollection
          .where('userId', whereIn: widget.friendIds)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No friends are currently available'));
        }

        final availabilityDocs = snapshot.data!.docs;

        return FutureBuilder<List<DocumentSnapshot>>(
          future: _getFriendsData(availabilityDocs),
          builder: (context, friendsSnapshot) {
            if (friendsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (friendsSnapshot.hasError) {
              return Center(child: Text('Error: ${friendsSnapshot.error}'));
            }

            final friendsData = friendsSnapshot.data ?? [];

            return ListView.builder(
              itemCount: friendsData.length,
              itemBuilder: (context, index) {
                final friendDoc = friendsData[index];
                final friendData = friendDoc.data() as Map<String, dynamic>?;
                
                // Find availability for this friend
                QueryDocumentSnapshot? availability;
                for (final doc in availabilityDocs) {
                  final data = doc.data() as Map<String, dynamic>?;
                  if (data?['userId'] == friendDoc.id) {
                    availability = doc;
                    break;
                  }
                }

                final isAvailable = availability != null ? (availability.data() as Map<String, dynamic>)['available'] ?? false : false;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isAvailable ? Colors.green.shade100 : Colors.grey.shade300,
                      child: Text(
                        (friendData?['displayName'] ?? 'U')[0].toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isAvailable ? Colors.green : Colors.grey,
                        ),
                      ),
                    ),
                    title: Text(friendData?['displayName'] ?? 'Unknown'),
                    subtitle: Text(isAvailable ? 'Available' : 'Unavailable'),
                    trailing: Icon(
                      isAvailable ? Icons.circle : Icons.circle_outlined,
                      color: isAvailable ? Colors.green : Colors.grey,
                      size: 16,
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

  Future<List<DocumentSnapshot>> _getFriendsData(List<QueryDocumentSnapshot> availabilityDocs) async {
    final friendIds = availabilityDocs.map((doc) {
      final data = doc.data() as Map<String, dynamic>?;
      return data?['userId'] as String?;
    }).where((id) => id != null).cast<String>().toList();
    
    if (friendIds.isEmpty) return [];

    final List<DocumentSnapshot> friendsData = [];
    
    for (int i = 0; i < friendIds.length; i += 10) {
      final batch = friendIds.skip(i).take(10).toList();
      final querySnapshot = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      
      friendsData.addAll(querySnapshot.docs);
    }
    
    return friendsData;
  }
}