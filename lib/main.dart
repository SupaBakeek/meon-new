// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:meon/features/authentication/logic/auth_service.dart';
import 'package:meon/features/authentication/ui/login_page.dart';
import 'package:meon/features/partners/ui/friends_page.dart';
import 'package:meon/features/availability/ui/availability_page.dart';
import 'package:meon/features/mecode/ui/mecode_page.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Handling a background message: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp();
    debugPrint('Firebase initialized successfully');
    
    // Setup Firebase Messaging
    await _setupFirebaseMessaging();
    
    runApp(const MyApp());
  } catch (e) {
    debugPrint('Failed to initialize Firebase: $e');
    runApp(const ErrorApp());
  }
}

Future<void> _setupFirebaseMessaging() async {
  try {
    final messaging = FirebaseMessaging.instance;
    
    // Request notification permissions
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    
    debugPrint('Notification permissions: ${settings.authorizationStatus}');
    
    // Get FCM token
    final token = await messaging.getToken();
    debugPrint('FCM Token: $token');
    
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Received foreground message: ${message.messageId}');
    });
  } catch (e) {
    debugPrint('Error setting up FCM: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meon App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class ErrorApp extends StatelessWidget {
  const ErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Initialization Error',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Failed to initialize the app. Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Use runApp instead of calling main() directly
                  runApp(const MyApp());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// AuthGate shows LoginPage if not logged in, or HomePage if logged in
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        
        if (snapshot.hasError) {
          return const AuthErrorScreen();
        }
        
        if (snapshot.hasData && snapshot.data != null) {
          return const HomePage();
        }
        
        return const LoginPage();
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FlutterLogo(size: 64),
              SizedBox(height: 24),
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading...'),
            ],
          ),
      ),
    );
  }
}

class AuthErrorScreen extends StatelessWidget {
  const AuthErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warning_amber, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text(
              'Authentication Error',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'There was an issue with authentication. Please try logging in again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              },
              child: const Text('Go to Login'),
            ),
          ],
        ),
      ),
    );
  }
}

/// HomePage after login
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AuthService _authService = AuthService();
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeContent(),
    const FriendsPage(),
    const AvailabilityPageWrapper(),
    const MeCodePageWrapper(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Meon"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Friends',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.schedule),
            label: 'Availability',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.code),
            label: 'MeCode',
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      // The AuthGate stream will automatically handle navigation
    } catch (e) {
      // Use a safe way to show snackbar without context
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error signing out: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    // Clean up any controllers or listeners here
    super.dispose();
  }
}

class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 64, color: Colors.green),
          const SizedBox(height: 24),
          Text(
            'Welcome, ${user?.displayName ?? user?.email?.split('@').first ?? 'User'}!',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'You are successfully logged in.',
            style: TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FriendsPage()),
              );
            },
            child: const Text('Go to Friends'),
          ),
        ],
      ),
    );
  }
}

// Wrapper widgets to handle the required parameters
class AvailabilityPageWrapper extends StatefulWidget {
  const AvailabilityPageWrapper({super.key});

  @override
  State<AvailabilityPageWrapper> createState() => _AvailabilityPageWrapperState();
}

class _AvailabilityPageWrapperState extends State<AvailabilityPageWrapper> {
  late Future<List<String>> _friendIdsFuture;

  @override
  void initState() {
    super.initState();
    _friendIdsFuture = _fetchFriendIds();
  }

  Future<List<String>> _fetchFriendIds() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (currentUserId.isEmpty) return [];
    
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    
    // In a real app, you would fetch from Firestore
    // For now, return empty list
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    
    return FutureBuilder<List<String>>(
      future: _friendIdsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final friendIds = snapshot.data ?? [];
        
        return AvailabilityPage(
          currentUserId: currentUserId,
          friendIds: friendIds,
        );
      },
    );
  }
}

class MeCodePageWrapper extends StatefulWidget {
  const MeCodePageWrapper({super.key});

  @override
  State<MeCodePageWrapper> createState() => _MeCodePageWrapperState();
}

class _MeCodePageWrapperState extends State<MeCodePageWrapper> {
  late Future<Map<String, dynamic>> _chatDataFuture;

  @override
  void initState() {
    super.initState();
    _chatDataFuture = _fetchChatData();
  }

  Future<Map<String, dynamic>> _fetchChatData() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (currentUserId.isEmpty) return {};
    
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    
    // In a real app, you would fetch from Firestore
    return {
      'chatId': 'chat_${DateTime.now().millisecondsSinceEpoch}',
      'friendUids': [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    
    return FutureBuilder<Map<String, dynamic>>(
      future: _chatDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final data = snapshot.data ?? {};
        
        return MeCodePage(
          chatId: data['chatId']?.toString() ?? 'default_chat',
          currentUserId: currentUserId,
          friendUids: List<String>.from(data['friendUids'] ?? []),
        );
      },
    );
  }
}