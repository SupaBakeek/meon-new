import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Features/auth/auth_service.dart';
import '../Features/availability/availability_service.dart';

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Watch for changes in AvailabilityService (formerly AppState)
    final availability = context.watch<AvailabilityService>();
    // Watch for changes in AuthService
    final auth = context.watch<AuthService>();
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Meon'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () => auth.logout(),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              availability.isMeOn ? 'MEON' : 'MEOFF',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Pass the user ID to toggleStatus
                if (auth.userId != null) {
                  availability.toggleStatus(auth.userId!);
                }
              },
              child: Text('Toggle Status'),
            ),
          ],
        ),
      ),
    );
  }
}