import '../data/availability_remote_data_source.dart';

class AvailabilityRepository {
  final AvailabilityRemoteDataSource remoteDataSource;

  AvailabilityRepository({required this.remoteDataSource});

  Future<void> setUserOnline(String userId, bool isOnline) async {
    await remoteDataSource.updateOnlineStatus(userId, isOnline);
  }

  Stream listenToFriend(String friendId) {
    return remoteDataSource.listenFriendStatus(friendId);
  }
}
