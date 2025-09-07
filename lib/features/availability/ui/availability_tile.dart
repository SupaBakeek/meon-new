import 'package:flutter/material.dart';
import 'package:meon/features/mecode/ui/mecode_message_widget.dart';

class AvailabilityTile extends StatelessWidget {
  final String friendName;
  final bool isOnline;

  const AvailabilityTile({super.key, required this.friendName, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return MeCodeMessageWidget(
      senderId: friendName,
      message: isOnline ? 'Online' : 'Offline',
      isMine: false,
    );
  }
}
