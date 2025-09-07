import 'package:http/http.dart' as http;
import 'dart:convert';

class NotificationHelper {
  static const String vercelFunctionUrl =
      'https://meon-serverless-e8xap7pmn-supabakeeks-projects.vercel.app/api/sendnotification';

  static Future<void> sendNotification({
    required List<String> friendUids,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    final payload = {
      'friendUids': friendUids,
      'title': title,
      'body': body,
      'data': data,
    };

    try {
      final response = await http.post(
        Uri.parse(vercelFunctionUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        print('Notification error: ${response.body}');
      }
    } catch (e) {
      print('Notification exception: $e');
    }
  }
}
