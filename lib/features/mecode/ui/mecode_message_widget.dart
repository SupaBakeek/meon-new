import 'package:flutter/material.dart';

class MeCodeMessageWidget extends StatelessWidget {
  final String senderId;
  final String message;
  final bool isMine;

  const MeCodeMessageWidget({
    super.key,
    required this.senderId,
    required this.message,
    required this.isMine,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        decoration: BoxDecoration(
          color: isMine ? Colors.blueAccent : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(senderId, style: TextStyle(fontSize: 12, color: isMine ? Colors.white70 : Colors.black54)),
            const SizedBox(height: 4),
            Text(message, style: TextStyle(fontSize: 16, color: isMine ? Colors.white : Colors.black87)),
          ],
        ),
      ),
    );
  }
}
