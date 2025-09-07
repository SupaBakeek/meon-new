import 'package:meon/features/availability/logic/availability_repository.dart';
import 'package:meon/utils/notification_helper.dart';

class AvailabilityService {
  final AvailabilityRepository repository;

  AvailabilityService({required this.repository});

  /// Set your availability status and notify friends
  Future<void> setAvailability(String userId, bool isOnline, List<String> friendUids) async {
    await repository.setUserOnline(userId, isOnline);

    // Send serverless notification
    await NotificationHelper.sendNotification(
      friendUids: friendUids,
      title: isOnline ? 'I am online!' : 'I am offline!',
      body: isOnline ? 'Tap to see me online' : 'I went offline',
      data: {'type': 'availability', 'status': isOnline.toString()},
    );
  }

  /// Send “I see you” notification back
  Future<void> sendISeeYou(String currentUserId, List<String> friendUids) async {
    await NotificationHelper.sendNotification(
      friendUids: friendUids,
      title: 'I see you!',
      body: '$currentUserId saw your status',
      data: {'type': 'isee', 'senderId': currentUserId},
    );
  }

  /// Listen to friends' online status
  void startListeningToFriends(String currentUserId, List<String> friendIds) {
    for (var friendId in friendIds) {
      repository.listenToFriend(friendId).listen((snapshot) {
        final isOnline = snapshot.data()?['isOnline'] ?? false;
        if (isOnline) {
          sendISeeYou(currentUserId, [friendId]);
        }
      });
    }
  }
}
