import '../data/mecode_remote_data_source.dart';

class MeCodeRepository {
  final MeCodeRemoteDataSource remoteDataSource;

  MeCodeRepository({required this.remoteDataSource});

  Future<void> sendMessage(String chatId, Map<String, dynamic> messageData) async {
    await remoteDataSource.sendMessage(chatId, messageData);
  }

  Stream listenMessages(String chatId) {
    return remoteDataSource.listenMessages(chatId);
  }
}
