import 'package:cloud_firestore/cloud_firestore.dart';

class MeCodeRemoteDataSource {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<void> sendMessage(String chatId, Map<String, dynamic> messageData) async {
    await firestore.collection('mecode_chats').doc(chatId).collection('messages').add(messageData);
  }

  Stream<QuerySnapshot> listenMessages(String chatId) {
    return firestore.collection('mecode_chats').doc(chatId).collection('messages').orderBy('timestamp').snapshots();
  }
}
