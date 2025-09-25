import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'screen/login_screen.dart';
import 'screen/welcome_screen.dart';
import 'screen/attendance_page.dart';

// 🔔 Background handler
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔵 [Background Handler] Message: ${message.notification?.title}');
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 🔔 Local notification setup
  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');
  final InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
    iOS: DarwinInitializationSettings(),
  );
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  runApp(MaterialApp(home: StartupPage()));
}

class StartupPage extends StatefulWidget {
  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  @override
  void initState() {
    super.initState();
    setupFCM();
    checkLoginAndAttendance();
  }

  void setupFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Request permission (for iOS)
    await messaging.requestPermission();

    // 🔴 Foreground message
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('🔴 [Foreground] ${message.notification?.title}');
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'default_channel_id', // Make sure it matches with AndroidManifest
              'Default Channel',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
        );
      }
    });

    // 🟠 App opened from background via notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('🟠 [Background Tap] ${message.notification?.title}');
      // Optionally navigate based on data
    });

    // 🟢 App opened from terminated state via notification
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print('🟢 [Terminated Launch] ${message.notification?.title}');
        // Optionally navigate based on data
      }
    });
  }

  void checkLoginAndAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
      );
    } else {
      // 🔐 Save FCM token
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await http.post(
          Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/save_fcm_token.php?subject=fcm&action=token"),
          body: {
            "user_id": userId,
            "fcm_token": token,
          },
        );
      }

      // ✅ Attendance check
      final response = await http.post(
        Uri.parse("https://krishnatechslg.co.in/citystyle/native_app/attendance.php?subject=att&action=chk"),
        body: {'user_id': userId},
      );
      final result = jsonDecode(response.body);
      if (result['status'] == true && result['att_show'] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => AttendancePage()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => WelcomeScreen(justMarkedAttendance: true)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
