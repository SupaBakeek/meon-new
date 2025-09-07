import 'package:meon/utils/notification_helper.dart';
import 'mecode_repository.dart';

class MeCodeService {
  final MeCodeRepository repository;

  MeCodeService({required this.repository});

  Future<void> sendMeCodeMessage({
    required String chatId,
    required String senderId,
    required List<String> friendUids,
    required String message,
  }) async {
    // Save to Firestore
    await repository.sendMessage(chatId, {
      'senderId': senderId,
      'message': message,
      'timestamp': DateTime.now(),
    });

    // Notify friends
    await NotificationHelper.sendNotification(
      friendUids: friendUids,
      title: 'MeCode message from $senderId',
      body: message,
      data: {'type': 'mecode', 'senderId': senderId, 'message': message},
    );
  }
}
